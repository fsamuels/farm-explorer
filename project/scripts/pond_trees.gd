extends Node3D
## The trees round the pond (D-203, D-204), placed from the drone
## orthomosaics: Pacific willows, a dozen big crowned ones (the biggest
## crowns, in the west lobe, the tall row across the pond's waist at x 0 and
## the east arm's bend) and hundreds of tall single-stalk ones crowded in a
## thin wall round most of the pond and in clumps on the rest of the
## willow-green crowns; Russian olives, the silvery grey-green crowns along the east arm's
## south bank, in the south belt and at the far east end; and the odd ones
## out in the west lobe and the far east clump: a dark conifer, a tree in
## orange fall colour (shown as a birch), a dead snag, a few bare shrubs and a
## dark-leaved willow.
##
## Where a crown in the imagery stands inside the game's pond outline (the
## real pond is low and wooded there), the spot is moved out to the nearest
## bank: no tree stands in more than 0.75 m of water when the pond is full
## (MAX_FLOOD), and none in the ditch.
##
## Spots are world (x, z) in metres with the crown's radius as seen from
## above, which sets the tree's height. Willows and olives each share a pool
## of grown shapes, scaled and turned, so the sixty-odd trees cost a couple of
## dozen meshes (the game also runs in a browser).

const Willow := preload("res://scripts/willow.gd")
const RussianOlive := preload("res://scripts/russian_olive.gd")
const RussianOlives := preload("res://scripts/russian_olives.gd")
const Birch := preload("res://scripts/birch.gd")
const Season := preload("res://scripts/season.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")

const SEED := 2030
## Deepest a trunk may stand below the rim: 0.75 m under a full pond.
const MAX_FLOOD := 1.0

## The big Pacific willows, a dozen with the dark one in OTHERS (D-204): the
## biggest crowns in the imagery, each x, z, crown radius.
const WILLOWS := [
	# West lobe.
	Vector3(-46, 6, 6), Vector3(-37, 6, 6), Vector3(-46, 25, 6), Vector3(-31, 33.5, 5),
	# The tall row from behind the Back Barn across the pond's waist.
	Vector3(4, -13.5, 6), Vector3(7, -8, 6), Vector3(4, 1, 6), Vector3(3, 9, 6),
	Vector3(1.5, 23.5, 6),
	# Where the east arm bends.
	Vector3(69, 41, 5), Vector3(84.5, 24.5, 5),
]

## The rest of the willow-green crowns in the imagery (D-203's smaller
## willows), each x, z, radius: now a crowded clump of single-stalk willows
## filling that radius (D-204).
const CLUMPS := [
	Vector3(-25, 9, 4), Vector3(-18, 10, 3), Vector3(-37, 31, 2.5), Vector3(-25, 35, 3),
	Vector3(-22, 36, 3), Vector3(-17, 38, 5), Vector3(-11, 38, 4),
	Vector3(12, -12, 4), Vector3(8, 1.5, 4), Vector3(12, 10, 3), Vector3(2, 17, 6),
	Vector3(-3, 38, 5), Vector3(1, 40, 5), Vector3(-5, 45, 4), Vector3(5, 47, 4),
	Vector3(11.5, 39.5, 3), Vector3(19.5, 40.5, 3), Vector3(30, 40.5, 2), Vector3(24, 45, 4),
	Vector3(15, 47, 4), Vector3(27, 55, 4), Vector3(20, 52, 3), Vector3(8, 53, 3),
	Vector3(57, 46, 4), Vector3(66, 47, 3), Vector3(76, 37, 4), Vector3(81, 32, 4),
	Vector3(127, -18, 4), Vector3(132.5, -16, 3),
]

## The single-stalk willows' wall round the pond (D-204): on the bank from
## where the ground is MAX_FLOOD below the rim outward, WALL_MIN to WALL_MAX
## metres deep (one to four trees), the depth wandering along the shore. It
## runs round the west lobe and the waist (x < WALL_WEST_X), along every bank
## that faces south (the outline's outward normal more than WALL_SOUTH south)
## and round the far east end (x > WALL_EAST_X); the open grassy north and
## west banks of the east lobe and arm are left open, as in the imagery.
const WALL_MIN := 1.2
const WALL_MAX := 5.0
const WALL_WEST_X := 5.0
const WALL_EAST_X := 118.0
const WALL_SOUTH := 0.3
## Where the ground is MAX_FLOOD below the rim, as a distance inside the outline.
const WALL_INNER_SDF := -2.3
## Where the pond is narrow, stalks stand only in this outer share of its half-width (D-210).
const WALL_NARROW_SHARE := 0.5
const STALK_SPACING := 1.15
const STALK_MIN_HEIGHT := 7.0
const STALK_MAX_HEIGHT := 12.0
const STALK_VARIANTS := 8
const STALK_POOL_HEIGHT := 10.0
## Kept clear of stalks, each x, z, radius: the two kayaks at the waist, the
## ditch's inlet pipe, and where the Front Pond transport point puts you down.
const KEEP_CLEAR := [Vector3(1.5, 19.7, 4.0), Vector3(59.4, 41.0, 3.0), Vector3(109.4, -18.6, 3.0)]
## Stretches of bank cleared of trees (D-207), each the two ends of a stretch
## (x, z) and how far either side of it, and past its ends, it is clear: the
## east arm's south bank on the line from the House to the Front Barn, so you
## can see the barn from the House. The olives that stood there and the one at
## (101.5, 16.5) in front of the barn's middle are gone too.
const CLEARINGS := [
	[Vector2(110.3, 14.3), Vector2(125.0, 5.9), 7.0],
	# Where the line from the House to the barn crosses the narrow channel (D-210).
	[Vector2(98.5, 3.7), Vector2(107.5, 12.2), 4.0],
]
## No stalk east of this (D-207): the east end's trunks stand a few feet back
## from the driveway along the farm's east side (its dirt edge at about x 138.5).
const EAST_EDGE_X := 137.5
## How close a stalk may grow to another tree's trunk, a fence or a building.
const TRUNK_CLEAR := 1.6
const FENCE_CLEAR := 0.6
## Margin round a building's unit box, in box units (about 0.6 m on a 10 m building).
const BOX_MARGIN := 0.06

## Russian olives: x, z, crown radius.
const OLIVES := [
	Vector3(-60, 13, 5), Vector3(-54.5, 7.5, 3), Vector3(-24, 54, 3),
	# The south belt, east half.
	Vector3(33, 47, 4), Vector3(38, 43, 4), Vector3(45, 46, 5), Vector3(42, 53, 4),
	Vector3(50, 43, 4), Vector3(48, 50, 4), Vector3(56, 55, 3), Vector3(62, 52, 4),
	Vector3(73, 47, 3),
	# The east arm's south bank.
	Vector3(86, 34, 3), Vector3(89, 27, 4), Vector3(91, 22, 4), Vector3(94, 19, 5),
	Vector3(96, 24, 3),
	# The far east end.
	Vector3(130, 0, 4), Vector3(134, 3, 3),
]

## The odd ones out, each kind, x, z, height in metres.
const OTHERS := [
	["Conifer", Vector2(-26.5, 11), 10.0],
	["FallTree", Vector2(-20, 13), 11.0],
	["Snag", Vector2(-14.5, 13), 9.0],
	["DeadShrub", Vector2(-17, 48), 3.5],
	["DeadShrub", Vector2(8, 59), 3.0],
	["DeadShrub", Vector2(52, 44.5), 3.0],
	["DarkWillow", Vector2(134, -6.5), 12.0],
]

## Pacific willows grow upright: limbs sag less and the strands are shorter
## than the back-yard willows (D-171).
const DROOP := 0.4
const WILLOW_VARIANTS := 8
const WILLOW_POOL_HEIGHT := 14.0
const OLIVE_VARIANTS := 6
const OLIVE_POOL_HEIGHT := 6.0

const CONIFER_GREEN := Color(0.14, 0.24, 0.13)
const FALL_ORANGE := Color(0.93, 0.6, 0.16)

## A willow's height from its crown's radius: the big row, about 12 m
## across, is about 18 m tall.
static func willow_height(r: float) -> float:
	return clampf(r * 3.0, 6.0, 18.0)

## An olive's height from its crown's radius, within D-194's 15 to 25 ft.
static func olive_height(r: float) -> float:
	return clampf(r * 1.5, RussianOlives.MIN_HEIGHT, RussianOlives.MAX_HEIGHT)

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var pool := {}
	for i in WILLOWS.size():
		var w: Vector3 = WILLOWS[i]
		var k := i % WILLOW_VARIANTS
		if not pool.has("w%d" % k):
			pool["w%d" % k] = Willow.build(SEED + 100 + k, WILLOW_POOL_HEIGHT, DROOP)
		_place(RussianOlives._scaled(pool["w%d" % k], willow_height(w.z) / WILLOW_POOL_HEIGHT), "Willow%d" % (i + 1), Vector2(w.x, w.y), rng)
	for i in OLIVES.size():
		var o: Vector3 = OLIVES[i]
		var k := i % OLIVE_VARIANTS
		if not pool.has("o%d" % k):
			pool["o%d" % k] = RussianOlive.build(SEED + 200 + k, OLIVE_POOL_HEIGHT)
		_place(RussianOlives._scaled(pool["o%d" % k], olive_height(o.z) / OLIVE_POOL_HEIGHT), "RussianOlive%d" % (i + 1), Vector2(o.x, o.y), rng)
	for i in OTHERS.size():
		var kind: String = OTHERS[i][0]
		_place(build_other(kind, SEED + 300 + i, OTHERS[i][2]), "%s%d" % [kind, i + 1], OTHERS[i][1], rng)
	for k in pool:
		(pool[k] as Node3D).free()
	_build_stalks(stalk_spots(_scene_fences(), _scene_boxes()))

## The fence lines in the scene, each [a, b] in world x, z.
func _scene_fences() -> Array:
	var segs := []
	var main := get_parent()
	for group_name in ["BackFences", "PastureFences", "TrackTeamFences"]:
		var group := main.get_node_or_null(group_name)
		if group == null:
			continue
		for path in group.get_children():
			if path is Path3D and path.curve != null:
				var xf: Transform3D = (path as Path3D).transform
				if group is Node3D:
					xf = (group as Node3D).transform * xf
				var prev := Vector2.INF
				for k in path.curve.point_count:
					var w: Vector3 = xf * path.curve.get_point_position(k)
					var p := Vector2(w.x, w.z)
					if prev != Vector2.INF:
						segs.append([prev, p])
					prev = p
	return segs

## The building boxes in the scene, as their world transforms (a unit box each).
func _scene_boxes() -> Array:
	var out := []
	var buildings := get_parent().get_node_or_null("Buildings")
	if buildings == null:
		return out
	for b in buildings.get_children():
		if b is Node3D and b.get_node_or_null("CollisionShape3D") != null:
			out.append((buildings as Node3D).transform * (b as Node3D).transform)
	return out

## Every single-stalk willow's spot, x, z: the wall and the clumps, crowded to
## STALK_SPACING apart, clear of the other trees, the ditch, KEEP_CLEAR, and
## the given fences ([a, b] each) and building boxes (transforms of a unit
## box). The same every run.
static func stalk_spots(fences: Array = [], boxes: Array = []) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 7
	var noise := FastNoiseLite.new()
	noise.seed = SEED
	noise.frequency = 0.07
	var trunks: Array[Vector2] = []
	for w in WILLOWS:
		trunks.append(Vector2(w.x, w.y))
	for o in OLIVES:
		trunks.append(Vector2(o.x, o.y))
	for o in OTHERS:
		trunks.append(o[1])
	var candidates: Array[Vector2] = []
	# Look in 2 m cells, skipping any too far from the bank to hold a wall
	# tree (the distance to the outline changes no faster than you move, so
	# the cell's centre bounds it) and away from every clump; then every 0.5 m
	# inside the cells kept.
	var block := 2.0
	var half_diag := block * 0.71
	var cx := -75.0
	while cx < 150.0:
		var cz := -35.0
		while cz < 70.0:
			var centre := Vector2(cx + block / 2.0, cz + block / 2.0)
			var sdf := TerrainMath.pond_sdf(centre.x, centre.y)
			var near_wall := sdf - half_diag <= WALL_INNER_SDF + WALL_MAX and sdf + half_diag >= WALL_INNER_SDF - 0.2
			var near_clump := false
			for c in CLUMPS:
				if centre.distance_to(Vector2(c.x, c.y)) < c.z + half_diag:
					near_clump = true
					break
			if near_wall or near_clump:
				var south := shore_facing(centre).y if near_wall else 0.0
				for i in 4:
					for j in 4:
						var p := Vector2(cx + 0.25 + i * 0.5 + rng.randf_range(-0.2, 0.2), cz + 0.25 + j * 0.5 + rng.randf_range(-0.2, 0.2))
						if (near_clump and in_clump(p)) or (near_wall and in_wall(p, noise, south)):
							candidates.append(p)
			cz += block
		cx += block
	# Crowd them: take candidates in a shuffled order, each at least the
	# spacing from those already taken.
	for i in range(candidates.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = t
	var grid := {}
	var out := PackedVector2Array()
	for p in candidates:
		var cell := Vector2i(floori(p.x / STALK_SPACING), floori(p.y / STALK_SPACING))
		var ok := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for q in grid.get(cell + Vector2i(dx, dz), []):
					if p.distance_to(q) < STALK_SPACING:
						ok = false
		if ok and _clear(p, trunks, fences, boxes):
			out.append(p)
			if not grid.has(cell):
				grid[cell] = []
			grid[cell].append(p)
	return out

## True where the wall grows: on the bank (no deeper than MAX_FLOOD, which
## on the pond's bank profile is WALL_INNER_SDF inside the outline), within
## its wandering depth, on a stretch of shore the wall runs along. `south` is
## how far the shore there faces south (the outline's outward normal's z);
## NAN works it out at `p`.
static func in_wall(p: Vector2, noise: FastNoiseLite, south := NAN) -> bool:
	var sdf := TerrainMath.pond_sdf(p.x, p.y)
	if sdf > WALL_INNER_SDF + WALL_MAX or sdf < WALL_INNER_SDF:
		return false
	# In a narrow stretch WALL_INNER_SDF reaches the middle of the water, so keep
	# stalks to the outer share of the half-width there (D-210).
	if sdf < -WALL_NARROW_SHARE * local_halfwidth(p):
		return false
	var depth := lerpf(WALL_MIN, WALL_MAX, clampf(noise.get_noise_2d(p.x, p.y) * 0.9 + 0.5, 0.0, 1.0))
	if sdf > WALL_INNER_SDF + depth:
		return false
	if p.x < WALL_WEST_X or p.x > WALL_EAST_X:
		return true
	if is_nan(south):
		south = shore_facing(p).y
	return south > WALL_SOUTH

## The pond's half-width at `p`: the radius of the tapered circle nearest it.
static func local_halfwidth(p: Vector2) -> float:
	var caps := TerrainMath.pond_capsules()
	var best := INF
	var r := 0.0
	var i := 0
	while i + 5 < caps.size():
		var a := Vector2(caps[i], caps[i + 1])
		var ab := Vector2(caps[i + 3], caps[i + 4]) - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0) if ab.length_squared() > 0.0 else 0.0
		var rad := lerpf(caps[i + 2], caps[i + 5], t)
		var d := p.distance_to(a + ab * t) - rad
		if d < best:
			best = d
			r = rad
		i += 6
	return r

## The way the shore faces at `p`: the pond outline's outward normal.
static func shore_facing(p: Vector2) -> Vector2:
	var e := 0.5
	return Vector2(TerrainMath.pond_sdf(p.x + e, p.y) - TerrainMath.pond_sdf(p.x - e, p.y),
			TerrainMath.pond_sdf(p.x, p.y + e) - TerrainMath.pond_sdf(p.x, p.y - e)).normalized()

## True inside one of the clumps, on ground no deeper than MAX_FLOOD.
static func in_clump(p: Vector2) -> bool:
	for c in CLUMPS:
		if p.distance_to(Vector2(c.x, c.y)) < c.z:
			return TerrainMath.height_at(p.x, p.y) >= -MAX_FLOOD
	return false

## True inside one of the CLEARINGS.
static func in_clearing(p: Vector2) -> bool:
	for c in CLEARINGS:
		if Geometry2D.get_closest_point_to_segment(p, c[0], c[1]).distance_to(p) < c[2]:
			return true
	return false

static func _clear(p: Vector2, trunks: Array[Vector2], fences: Array, boxes: Array) -> bool:
	if p.x > EAST_EDGE_X or TerrainMath.ditch_distance(p.x, p.y) < 2.0 or in_clearing(p):
		return false
	for k in KEEP_CLEAR:
		if p.distance_to(Vector2(k.x, k.y)) < k.z:
			return false
	for t in trunks:
		if p.distance_to(t) < TRUNK_CLEAR:
			return false
	for f in fences:
		if Geometry2D.get_closest_point_to_segment(p, f[0], f[1]).distance_to(p) < FENCE_CLEAR:
			return false
	for xf in boxes:
		var local: Vector3 = (xf as Transform3D).affine_inverse() * Vector3(p.x, (xf as Transform3D).origin.y, p.y)
		if absf(local.x) < 0.5 + BOX_MARGIN and absf(local.z) < 0.5 + BOX_MARGIN:
			return false
	return true

## The stalks drawn as a few MultiMeshes, one bark and one leaf per grown
## shape, each instance scaled to its height and turned. They are walk-through:
## a wall of trunks would shut people and kayaks out of the pond.
func _build_stalks(spots: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED + 8
	var noise := FastNoiseLite.new()
	noise.seed = SEED + 1
	noise.frequency = 0.05
	var per_variant: Array = []
	for k in STALK_VARIANTS:
		per_variant.append([])
	for p in spots:
		var h := lerpf(STALK_MIN_HEIGHT, STALK_MAX_HEIGHT, clampf(noise.get_noise_2d(p.x, p.y) * 0.8 + 0.5 + rng.randf_range(-0.2, 0.2), 0.0, 1.0))
		var s := h / STALK_POOL_HEIGHT
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(p.x, TerrainMath.height_at(p.x, p.y), p.y))
		per_variant[rng.randi() % STALK_VARIANTS].append(xf)
	var stalks := Node3D.new()
	stalks.name = "Stalks"
	add_child(stalks)
	for k in STALK_VARIANTS:
		var meshes := Willow.stalk_meshes(SEED + 400 + k, STALK_POOL_HEIGHT)
		for part in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[part]
			mm.instance_count = per_variant[k].size()
			for i in per_variant[k].size():
				mm.set_instance_transform(i, per_variant[k][i])
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s%d" % ["Bark" if part == 0 else "Leaves", k]
			mmi.multimesh = mm
			mmi.material_override = Willow.bark_material() if part == 0 else Willow.leaf_material()
			stalks.add_child(mmi)

func _place(tree: Node3D, tree_name: String, at: Vector2, rng: RandomNumberGenerator) -> void:
	tree.name = tree_name
	tree.position = Vector3(at.x, TerrainMath.height_at(at.x, at.y), at.y)
	tree.rotation.y = rng.randf() * TAU
	add_child(tree)

## One of the odd ones out, `height` metres tall.
static func build_other(kind: String, seed: int, height: float) -> Node3D:
	match kind:
		"Conifer":
			return conifer(seed, height)
		"FallTree":
			var birch := Birch.build(seed, height)
			var fall := _recoloured(Birch.leaf_material(), Birch.cluster_image(), FALL_ORANGE)
			Season.track_leaf_material(fall)
			(birch.get_node("Leaves") as MeshInstance3D).material_override = fall
			return birch
		"Snag":
			# A willow that has died: its limbs, no leaves.
			var snag := Willow.build(seed, height, DROOP)
			snag.get_node("Leaves").free()
			return snag
		"DeadShrub":
			var shrub := RussianOlive.build(seed, height)
			shrub.get_node("Leaves").free()
			return shrub
		"DarkWillow":
			var dark := Willow.build(seed, height, DROOP)
			var m := Willow.leaf_material().duplicate() as StandardMaterial3D
			m.albedo_color = Color(0.62, 0.72, 0.6)
			Season.track_leaf_material(m)
			(dark.get_node("Leaves") as MeshInstance3D).material_override = m
			return dark
	push_error("no tree kind %s" % kind)
	return Node3D.new()

## A dark conifer: a short bare trunk and tiers of needles narrowing to a
## point, each tier a cone turned and nudged a little so it is not a lathe
## shape. Bark, leaves and a solid trunk like the other trees.
static func conifer(seed: int, height: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var root := Node3D.new()
	root.name = "Conifer"
	var trunk := MeshInstance3D.new()
	trunk.name = "Bark"
	var tm := CylinderMesh.new()
	tm.top_radius = 0.12
	tm.bottom_radius = 0.28
	tm.height = height * 0.9
	tm.radial_segments = 8
	trunk.mesh = tm
	trunk.position.y = height * 0.45
	trunk.material_override = RussianOlive.bark_material()
	root.add_child(trunk)
	var needles := StandardMaterial3D.new()
	needles.albedo_color = CONIFER_GREEN
	needles.roughness = 0.9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tiers := 6
	for t in tiers:
		var f := float(t) / tiers
		var base_y := height * lerpf(0.15, 0.7, f)
		var tier_h := height * lerpf(0.32, 0.3, f)
		var radius := height * 0.24 * (1.0 - f * 0.8) * rng.randf_range(0.9, 1.1)
		var off := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var spin := rng.randf() * TAU
		var sides := 9
		var apex := off + Vector3(0, base_y + tier_h, 0)
		for s in sides:
			var a0 := spin + TAU * s / sides
			var a1 := spin + TAU * (s + 1) / sides
			var r0 := radius * rng.randf_range(0.85, 1.1)
			var p0 := off + Vector3(cos(a0) * r0, base_y + rng.randf_range(-0.2, 0.2), sin(a0) * r0)
			var p1 := off + Vector3(cos(a1) * radius, base_y, sin(a1) * radius)
			var n := (p1 - p0).cross(apex - p0).normalized()
			for v in [p0, apex, p1]:
				st.set_normal(-n if n.y < 0 else n)
				st.add_vertex(v)
			# The underside, so a tier is not hollow from below.
			for v in [p0, p1, off + Vector3(0, base_y + 0.3, 0)]:
				st.set_normal(Vector3.DOWN)
				st.add_vertex(v)
	var leaves := MeshInstance3D.new()
	leaves.name = "Leaves"
	leaves.mesh = st.commit()
	leaves.material_override = needles
	root.add_child(leaves)
	var body := StaticBody3D.new()
	body.name = "Trunk"
	var shape := CylinderShape3D.new()
	shape.radius = 0.28
	shape.height = 2.5
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 1.25
	body.add_child(cs)
	root.add_child(body)
	return root

## A copy of `base` with its leaf texture repainted in `tint`, keeping each
## leaf's light and shade.
static func _recoloured(base: StandardMaterial3D, img: Image, tint: Color) -> StandardMaterial3D:
	var out := img.duplicate() as Image
	if out.has_mipmaps():
		out.clear_mipmaps()
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			if c.a > 0.0:
				var shade := clampf(c.get_luminance() / 0.55, 0.6, 1.4)
				out.set_pixel(x, y, Color(tint.r * shade, tint.g * shade, tint.b * shade, c.a))
	out.generate_mipmaps()
	var m := base.duplicate() as StandardMaterial3D
	m.albedo_color = Color.WHITE  # the copy may carry the season's tint
	m.albedo_texture = ImageTexture.create_from_image(out)
	return m
