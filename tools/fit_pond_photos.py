"""Fit the pond's outline to nadir drone photos (D-210).

Reads photos of the pond (default ~/Downloads/Pond), places each in scene metres
using control points on the white shed and its fenced pen (known from the
orthomosaic), picks out the water by colour, and turns the water's shape into
the spine of (x, z, half-width) points that docs/gis/water-features-*.json keeps.

Water is the only blue-biased surface in these photos (blue exceeds red; mud,
grass and trees are neutral or warm), so a colour rule finds it. Where trees
hide the water the outline follows the canopy edge.

Usage (needs opencv-python-headless, numpy, scikit-image, scipy):
    python3 tools/fit_pond_photos.py [photo_dir] [out_dir]
Prints the new spine and writes fit.png (the photos' water outline and the
fitted shape over the warped photo) to out_dir. Pass --write to put the spine
into the JSON (the old points west of BRIDGE are kept as they were).
"""
import json
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy import ndimage as ndi
from skimage.morphology import skeletonize

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "docs/gis/water-features-340732310005.json"

# World box (x0, z0, x1, z1) metres, and metres per pixel, the photos are warped into.
BOX = (30, -25, 150, 65)
RES = 0.1
# The photos stop showing the water west of here (it goes under trees); the old
# trace is kept to the west of X_JOIN.
X_JOIN = 36.0
# Where the new spine meets the old trace to its west: x, z, half-width. The
# photos stop short of here, so this is a guess that eases the narrow channel at
# X_JOIN into the old, wide west lobe.
BRIDGE = (29.0, 42.0, 3.5)

# Control points, photo pixel (x, y) -> world (x, z): the white shed's roof
# corners and the fenced pen's corners, read off the orthomosaic. Photos are
# taken facing south, so the world is turned about 180 degrees in them.
SHED = {"nw": (114.5, 26.75), "ne": (118.35, 27.15), "se": (117.5, 34.15), "sw": (113.25, 33.8)}
PEN = {"ne": (126.85, 23.4), "nw": (115.25, 22.0), "se": (125.35, 35.0)}
PHOTOS = {
    # file name -> (control points, blue-minus-red threshold, max blue)
    "dji_fly_20241211_102834_74_1733941733384_photo_optimized.jpg": (
        [((1448, 498), SHED["nw"]), ((1310, 420), SHED["ne"]), ((1452, 200), SHED["se"]), ((1587, 296), SHED["sw"]),
         ((985, 400), PEN["ne"]), ((1345, 650), PEN["nw"]), ((1225, 55), PEN["se"])], 10, 150),
    "dji_fly_20241118_074226_22_1731944731334_photo_optimized.jpg": (
        [((1005, 962), SHED["nw"]), ((895, 925), SHED["ne"]), ((950, 748), SHED["se"]), ((1065, 782), SHED["sw"]),
         ((665, 975), PEN["ne"]), ((960, 1068), PEN["nw"]), ((752, 698), PEN["se"])], 10, 120),
}


def warp(path, pts, thr, bmax):
    """The photo in scene metres (BGR image, validity mask), and its water mask."""
    im = cv2.imread(str(path))
    src = np.float32([p for p, _ in pts])
    dst = np.float32([w for _, w in pts])
    m, _ = cv2.estimateAffinePartial2D(src, dst, method=cv2.LMEDS)
    err = np.hypot(*((m[:, :2] @ src.T).T + m[:, 2] - dst).T)
    print(f"{path.name[:24]}: {np.hypot(*m[:, 0]):.4f} m/px, control point error max {err.max():.2f} m")
    x0, z0, x1, z1 = BOX
    t = np.array([[1 / RES, 0, -x0 / RES], [0, 1 / RES, -z0 / RES], [0, 0, 1]]) @ np.vstack([m, [0, 0, 1]])
    size = (int((x1 - x0) / RES), int((z1 - z0) / RES))
    w = cv2.warpPerspective(im, t, size)
    valid = cv2.warpPerspective(np.full(im.shape[:2], 255, np.uint8), t, size) > 0
    wb = cv2.GaussianBlur(w, (0, 0), 2)
    b, r = wb[..., 0].astype(int), wb[..., 2].astype(int)
    mask = (((b - r) > thr) & (b < bmax)).astype(np.uint8) * 255
    mask = cv2.morphologyEx(mask, cv2.MORPH_OPEN, np.ones((7, 7), np.uint8))
    mask = cv2.morphologyEx(mask, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
    mask[~valid] = 0
    n, lab, st, _ = cv2.connectedComponentsWithStats(mask)
    keep = np.zeros_like(mask)
    for i in range(1, n):
        if st[i, 4] > 3000:
            keep[lab == i] = 255
    return w, keep > 0


def capsule_sdf(spine, shape):
    """Signed distance (m, negative inside) of the tapered-circle union, as terrain_math.gd draws it."""
    xs = BOX[0] + (np.arange(shape[1]) + 0.5) * RES
    zs = BOX[1] + (np.arange(shape[0]) + 0.5) * RES
    gx, gz = np.meshgrid(xs, zs)
    best = np.full(gx.shape, np.inf)
    for a, b in zip(spine, spine[1:]):
        dx, dz = b[0] - a[0], b[1] - a[1]
        len2 = dx * dx + dz * dz
        t = np.clip(((gx - a[0]) * dx + (gz - a[1]) * dz) / len2, 0, 1) if len2 > 0 else 0.0
        best = np.minimum(best, np.hypot(gx - (a[0] + t * dx), gz - (a[1] + t * dz)) - (a[2] + (b[2] - a[2]) * t))
    return best


def skeleton_path(mask):
    """The longest path along the mask's skeleton, as pixel (row, col) pairs."""
    sk = skeletonize(mask)
    pts = {tuple(p) for p in np.argwhere(sk)}
    nbrs = lambda p: [(p[0] + i, p[1] + j) for i in (-1, 0, 1) for j in (-1, 0, 1) if (i or j) and (p[0] + i, p[1] + j) in pts]

    def bfs(s):
        prev, order, seen = {s: None}, [s], {s}
        for p in order:
            for q in nbrs(p):
                if q not in seen:
                    seen.add(q)
                    prev[q] = p
                    order.append(q)
        return order[-1], prev

    a, _ = bfs(next(iter(pts)))
    b, prev = bfs(a)
    path = []
    while b is not None:
        path.append(b)
        b = prev[b]
    return path


def fit_spine(mask, step_m=3.0, inflate=0.6, slack=0.05):
    """A spine of (x, z, half-width) points whose union of tapered circles follows the mask.

    Points sit on the mask's skeleton with the distance to the edge, plus `inflate`
    (the circles' union sits just inside the shape it was taken from), as the
    half-width; then points are dropped one at a time while the 95th percentile of
    the outline's distance from the mask's edge grows by no more than `slack` m."""
    dt = ndi.distance_transform_edt(mask) * RES
    path = skeleton_path(mask)
    every = max(int(step_m / RES), 1)
    pts = [path[i] for i in range(0, len(path), every)]
    if pts[-1] != path[-1]:
        pts.append(path[-1])
    spine = [[BOX[0] + (c + 0.5) * RES, BOX[1] + (r + 0.5) * RES, float(dt[r, c]) + inflate] for r, c in pts]
    truth = np.where(mask, -dt, ndi.distance_transform_edt(~mask) * RES)  # signed distance to the mask
    edge = np.abs(truth) < 0.6

    def err(sp):
        e = np.abs(capsule_sdf(sp, mask.shape)[edge] - truth[edge])
        return float(np.percentile(e, 95)), float(e.mean())

    first = err(spine)
    print(f"start: {len(spine)} points, error (p95, mean) {first[0]:.2f}, {first[1]:.2f} m")
    changed = True
    while changed and len(spine) > 4:
        changed = False
        for i in range(1, len(spine) - 1):
            trial = spine[:i] + spine[i + 1:]
            if err(trial)[0] <= first[0] + slack:
                spine = trial
                changed = True
                break
    last = err(spine)
    print(f"reduced: {len(spine)} points, error (p95, mean) {last[0]:.2f}, {last[1]:.2f} m")
    return spine


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    photo_dir = Path(args[0]) if args else Path.home() / "Downloads/Pond"
    out = Path(args[1]) if len(args) > 1 else Path(".")
    union = None
    base = None
    for name, (pts, thr, bmax) in PHOTOS.items():
        w, m = warp(photo_dir / name, pts, thr, bmax)
        base = w if base is None else base
        union = m if union is None else union | m
    x_px = int((X_JOIN - BOX[0]) / RES)
    union[:, :x_px] = False
    union = ndi.binary_fill_holes(union)
    spine = fit_spine(union)
    # Order from the north-east end to the west and write it out.
    if spine[0][0] < spine[-1][0]:
        spine.reverse()
    # Trim the needle-thin tips at both ends (where the water leaves the photo or
    # goes under trees), and end the west with a bridge into the old trace,
    # whose first point is at x < X_JOIN.
    while spine[0][2] < 1.5:
        spine.pop(0)
    while spine[-1][2] < 2.5:
        spine.pop()
    spine.append(list(BRIDGE))
    spine = [[round(float(v), 1) for v in p] for p in spine]
    print("spine:", spine)
    img = base.copy()
    cs, _ = cv2.findContours(union.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cv2.drawContours(img, cs, -1, (0, 255, 255), 2)
    fit = capsule_sdf(spine, union.shape)
    cs, _ = cv2.findContours((fit < 0).astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cv2.drawContours(img, cs, -1, (0, 0, 255), 2)
    out.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(out / "fit.png"), img)
    if "--write" in sys.argv:
        text = DATA.read_text()
        m = re.search(r'("spine_x_z_halfwidth_m": \[\n\s*)(.*?)(\n\s*\])', text, re.S)
        old = [p for p in json.loads("[" + m.group(2) + "]") if p[0] < BRIDGE[0]]
        row = ",".join("[%g, %g, %g]" % tuple(p) for p in spine + old)
        DATA.write_text(text[:m.start(2)] + row + text[m.end(2):])
        print("wrote", DATA)


if __name__ == "__main__":
    main()
