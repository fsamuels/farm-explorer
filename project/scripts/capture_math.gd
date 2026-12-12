extends RefCounted
## The pure side of capture mode (D-217): lengths, bearings and areas of the
## points the owner marks, the nearest-landmark text, and the Markdown and JSON
## a capture is saved as. No scene access, so tests/test_capture.gd covers it
## headless. capture_mode.gd does the recording, the HUD and the saving.
##
## World axes are the game's: +x east, -z north, metres. Points are kept as
## Vector2(x, z) for the maths, like MapMath; a captured point is a Dictionary
## {x, y, z, bearing} where y is the ground height and bearing is the compass
## bearing faced when it was dropped (0 north, 90 east).
##
## An item is a Dictionary:
##   {type: "point" | "path" | "area" | "object", note: String,
##    points: Array of point dictionaries, landmark: String,
##    screenshot: String (file name, or ""),
##    object: {node_path, hit: point, normal: Vector3, surface, distance_ft,
##             interactable: String} (object notes only)}

const MapMath := preload("res://scripts/map_math.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")
const WorldMath := preload("res://scripts/world_math.gd")
const CompassStrip := preload("res://scripts/compass_strip.gd")

const FEET_PER_METRE := 3.28084
const SQFT_PER_SQM := FEET_PER_METRE * FEET_PER_METRE
## Closer than this (ft) to a corner reads as "at" it.
const AT_CORNER_FT := 2.0
## An object note's landmark is read this far (m) off the surface it hit.
const OBJECT_STEP_OFF := 0.3
## The kinds of item, in the order the number keys pick them.
const TYPES := ["point", "path", "area", "object"]
const TYPE_TITLES := {"point": "Point", "path": "Path", "area": "Area", "object": "Object note"}
## The fewest points each kind needs to be finished.
const MIN_POINTS := {"point": 1, "path": 2, "area": 3, "object": 1}

static func feet(metres: float) -> float:
	return metres * FEET_PER_METRE

static func metres(ft: float) -> float:
	return ft / FEET_PER_METRE

## Rounds to one decimal, the precision every coordinate is saved at.
static func r1(v: float) -> float:
	return roundf(v * 10.0) / 10.0

## Ground height at (x, z): the carved farm (ditch, pond) inside the farm
## square, the real relief of the wider world outside it.
static func ground_y(x: float, z: float) -> float:
	if WorldMath.FARM.has_point(Vector2(x, z)):
		return TerrainMath.height_at(x, z)
	return WorldMath.height_at(x, z)

## A captured point at (x, z) facing `bearing`, rounded as it is saved.
static func make_point(x: float, z: float, bearing: float, y := NAN) -> Dictionary:
	if is_nan(y):
		y = ground_y(x, z)
	return {"x": r1(x), "y": r1(y), "z": r1(z), "bearing": roundi(fposmod(bearing, 360.0)) % 360}

static func flat(p: Dictionary) -> Vector2:
	return Vector2(p.x, p.z)

static func is_closed(item: Dictionary) -> bool:
	return item.type == "area"

## Whether `item` has enough points to be finished.
static func is_complete(item: Dictionary) -> bool:
	return item.points.size() >= MIN_POINTS[item.type]

## "45° NE": a bearing as a whole number with its compass point.
static func bearing_text(bearing: float) -> String:
	return "%d° %s" % [roundi(fposmod(bearing, 360.0)) % 360, MapMath.cardinal(bearing)]

## The legs between `points` in order, and back to the first when `closed`:
## [{from, to (1-based point numbers), length_ft, bearing}]. A closed shape
## with fewer than three points has no closing leg.
static func segments(points: Array, closed: bool) -> Array:
	var out := []
	var n := points.size()
	var legs := n if closed and n >= 3 else n - 1
	for i in maxi(legs, 0):
		var a := flat(points[i])
		var b := flat(points[(i + 1) % n])
		out.append({
			"from": i + 1,
			"to": (i + 1) % n + 1,
			"length_ft": r1(feet(a.distance_to(b))),
			"bearing": roundi(MapMath.bearing_between(a, b)) % 360,
		})
	return out

## Total length in feet along `points` (closed: all the way round).
static func length_ft(points: Array, closed: bool) -> float:
	var total := 0.0
	var n := points.size()
	var legs := n if closed and n >= 3 else n - 1
	for i in maxi(legs, 0):
		total += flat(points[i]).distance_to(flat(points[(i + 1) % n]))
	return feet(total)

## Area in square feet of the closed shape through `points` (shoelace), 0 for
## fewer than three points. Either winding gives a positive area.
static func area_sqft(points: Array) -> float:
	var n := points.size()
	if n < 3:
		return 0.0
	var twice := 0.0
	for i in n:
		var a := flat(points[i])
		var b := flat(points[(i + 1) % n])
		twice += a.x * b.y - b.x * a.y
	return absf(twice) * 0.5 * SQFT_PER_SQM

## The middle of `points` (their average), for an area's landmark.
static func centroid(points: Array) -> Vector2:
	var sum := Vector2.ZERO
	for p in points:
		sum += flat(p)
	return sum / maxf(points.size(), 1)

## "NW" for a footprint corner: which side of the footprint's middle it lies,
## north or south and west or east. A corner nearly level with the middle on
## one axis is named by the other alone.
static func corner_name(corner: Vector2, center: Vector2) -> String:
	var d := corner - center
	var size := maxf(absf(d.x), absf(d.y))
	var ns := "" if absf(d.y) < size * 0.2 else ("N" if d.y < 0.0 else "S")
	var ew := "" if absf(d.x) < size * 0.2 else ("W" if d.x < 0.0 else "E")
	return ns + ew

## Where `p` is in words, from the nearest building corner or named place:
## "12 ft W of Back Barn NW corner", "inside House, 8 ft SE of its NW corner",
## "at Shop SE corner", "30 ft N of West Pasture". `buildings` are
## [{name, poly}] (map_canvas.gd collect()), `places` [{name, at}].
static func landmark_text(p: Vector2, buildings: Array, places: Array) -> String:
	# Inside a building: its own nearest corner is the reference.
	for b: Dictionary in buildings:
		var poly: PackedVector2Array = b.poly
		if poly.size() >= 3 and Geometry2D.is_point_in_polygon(p, poly):
			return _nearest_corner_text(p, b, true)[1]
	var best_dist := INF
	var best := ""
	for b: Dictionary in buildings:
		if (b.poly as PackedVector2Array).size() < 3:
			continue
		var found := _nearest_corner_text(p, b, false)
		if found[0] < best_dist:
			best_dist = found[0]
			best = found[1]
	for place: Dictionary in places:
		var at: Vector2 = place.at
		var dist := p.distance_to(at)
		if dist < best_dist:
			best_dist = dist
			var ft := feet(dist)
			best = ("at %s" % place.name) if ft < AT_CORNER_FT else "%d ft %s of %s" % [roundi(ft), MapMath.cardinal(MapMath.bearing_between(at, p)), place.name]
	return best if best != "" else "out on the farm"

## [distance m, text] from `p` to the nearest corner of building `b`.
static func _nearest_corner_text(p: Vector2, b: Dictionary, inside: bool) -> Array:
	var poly: PackedVector2Array = b.poly
	var center := MapMath.polygon_center(poly)
	var best := poly[0]
	for corner in poly:
		if p.distance_to(corner) < p.distance_to(best):
			best = corner
	return [p.distance_to(best), _from_corner(p, best, b.name, corner_name(best, center), inside)]

static func _from_corner(p: Vector2, corner: Vector2, building: String, corner_label: String, inside: bool) -> String:
	var ft := feet(p.distance_to(corner))
	var corner_words := ("%s corner" % corner_label) if corner_label != "" else "corner"
	if ft < AT_CORNER_FT:
		return ("inside %s, at its %s" if inside else "at %s %s") % [building, corner_words]
	var dir := MapMath.cardinal(MapMath.bearing_between(corner, p))
	if inside:
		return "inside %s, %d ft %s of its %s" % [building, roundi(ft), dir, corner_words]
	return "%d ft %s of %s %s" % [roundi(ft), dir, building, corner_words]

## The landmark line for a whole item: a point or object note by its spot, a
## path by where it starts and ends, an area by its middle.
static func item_landmark(item: Dictionary, buildings: Array, places: Array) -> String:
	var pts: Array = item.points
	if pts.is_empty():
		return ""
	match item.type:
		"path":
			var start := landmark_text(flat(pts[0]), buildings, places)
			if pts.size() < 2:
				return start
			return "starts %s; ends %s" % [start, landmark_text(flat(pts[pts.size() - 1]), buildings, places)]
		"area":
			return "centre %s" % landmark_text(centroid(pts), buildings, places)
		"object":
			# A hit lies on a wall; step off it so it doesn't read as inside.
			var o: Dictionary = item.object
			var nrm: Vector3 = o.normal
			var off := Vector2(nrm.x, nrm.z) * OBJECT_STEP_OFF
			return landmark_text(Vector2(o.hit.x, o.hit.z) + off, buildings, places)
	return landmark_text(flat(pts[0]), buildings, places)

## Which way a surface with this normal faces, in words: "top", "underside",
## or "side facing W".
static func surface_text(normal: Vector3) -> String:
	if normal.y > 0.7:
		return "top"
	if normal.y < -0.7:
		return "underside"
	return "side facing %s" % MapMath.cardinal(CompassStrip.bearing_of(normal))

## The HUD's one-line summary of an item: "Path · 4 points · 86 ft".
static func summary(item: Dictionary) -> String:
	var n: int = item.points.size()
	var parts := [TYPE_TITLES[item.type], "%d point%s" % [n, "" if n == 1 else "s"]]
	if item.type in ["path", "area"]:
		parts.append("%d ft" % roundi(length_ft(item.points, is_closed(item))))
	if item.type == "area" and n >= 3:
		parts.append("%d sq ft" % roundi(area_sqft(item.points)))
	return " · ".join(parts)

# --- output ------------------------------------------------------------------------

## A capture as plain data for capture.json.
static func to_json_data(items: Array, created: String, folder: String) -> Dictionary:
	var out_items := []
	for i in items.size():
		var item: Dictionary = items[i]
		var entry := {
			"index": i + 1,
			"type": item.type,
			"note": item.get("note", ""),
			"landmark": item.get("landmark", ""),
			"points": item.points.map(func(p): return {"x": p.x, "y": p.y, "z": p.z, "bearing": p.bearing}),
			"screenshot": item.get("screenshot", ""),
		}
		if item.type in ["path", "area"]:
			entry["closed"] = is_closed(item)
			entry["segments"] = segments(item.points, is_closed(item))
			entry["length_ft"] = r1(length_ft(item.points, is_closed(item)))
		if item.type == "area":
			entry["area_sqft"] = roundi(area_sqft(item.points))
		if item.type == "object":
			var o: Dictionary = item.object
			var nrm: Vector3 = o.normal
			entry["object"] = {
				"node_path": o.node_path,
				"interactable": o.get("interactable", ""),
				"hit": {"x": o.hit.x, "y": o.hit.y, "z": o.hit.z},
				"normal": [r1(nrm.x), r1(nrm.y), r1(nrm.z)],
				"surface": o.surface,
				"distance_ft": o.distance_ft,
			}
		out_items.append(entry)
	return {
		"format": "farm-explorer-capture",
		"version": 1,
		"created": created,
		"folder": folder,
		"axes": "game metres: +x east, -z north, y is ground height; bearings are compass degrees (0 north, 90 east)",
		"items": out_items,
	}

static func to_json(items: Array, created: String, folder: String) -> String:
	return JSON.stringify(to_json_data(items, created, folder), "  ", false)

## A capture as Markdown that reads on its own pasted into a chat: one section
## per item, then the folder the files are in.
static func to_markdown(items: Array, created: String, folder: String) -> String:
	var lines: Array[String] = []
	lines.append("# Farm Explorer capture, %s" % created)
	lines.append("")
	lines.append("%d item%s marked in the game. Coordinates are game metres: +x east, -z north, y is the ground height. Bearings are compass degrees (0 north, 90 east). Lengths are in feet." % [items.size(), "" if items.size() == 1 else "s"])
	for i in items.size():
		lines.append("")
		lines.append_array(_item_markdown(i + 1, items[i]))
	lines.append("")
	lines.append("---")
	var shots := items.filter(func(it): return it.get("screenshot", "") != "").map(func(it): return it.screenshot)
	lines.append("Saved in: `%s` (capture.json, capture.md%s)" % [folder, (", " + ", ".join(shots)) if not shots.is_empty() else ""])
	return "\n".join(lines) + "\n"

static func _item_markdown(n: int, item: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var note: String = item.get("note", "").strip_edges()
	out.append("## %d. %s%s" % [n, TYPE_TITLES[item.type], (": " + note) if note != "" else ""])
	out.append("")
	out.append("- Note: %s" % (note if note != "" else "(none)"))
	if item.get("landmark", "") != "":
		out.append("- Where: %s" % item.landmark)
	var pts: Array = item.points
	match item.type:
		"point":
			var p: Dictionary = pts[0]
			out.append("- Spot: x %.1f, ground y %.1f, z %.1f, facing %s" % [p.x, p.y, p.z, bearing_text(p.bearing)])
		"path", "area":
			var closed := is_closed(item)
			var summary_line := "- %d points, %s length %.1f ft" % [pts.size(), "perimeter" if closed else "total", length_ft(pts, closed)]
			if closed:
				summary_line += ", area %d sq ft (closed: the last point joins the first)" % roundi(area_sqft(pts))
			out.append(summary_line)
			out.append("")
			out.append("| # | x | ground y | z | facing | to next point |")
			out.append("|---|---|---|---|---|---|")
			var segs := segments(pts, closed)
			for i in pts.size():
				var p: Dictionary = pts[i]
				var leg := ""
				if i < segs.size():
					var s: Dictionary = segs[i]
					leg = "%.1f ft at %s to #%d" % [s.length_ft, bearing_text(s.bearing), s.to]
				out.append("| %d | %.1f | %.1f | %.1f | %s | %s |" % [i + 1, p.x, p.y, p.z, bearing_text(p.bearing), leg])
		"object":
			var o: Dictionary = item.object
			out.append("- Node: `%s`" % o.node_path)
			if o.get("interactable", "") != "" and o.interactable != o.node_path:
				out.append("- Interactable: `%s` (has interact())" % o.interactable)
			out.append("- Hit point: x %.1f, y %.1f, z %.1f, on its %s" % [o.hit.x, o.hit.y, o.hit.z, o.surface])
			var p: Dictionary = pts[0]
			out.append("- Seen from: x %.1f, z %.1f, looking %s, %.1f ft away" % [p.x, p.z, bearing_text(p.bearing), o.distance_ft])
	if item.get("screenshot", "") != "":
		out.append("")
		out.append("Screenshot: %s" % item.screenshot)
	return out

## The folder name for a capture made at `dt` (Time.get_datetime_dict_from_system()):
## "2026-12-12_14-03-22", safe on every OS.
static func folder_name(dt: Dictionary) -> String:
	return "%04d-%02d-%02d_%02d-%02d-%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute, dt.second]

## "2026-12-12 14:03" for the heading.
static func created_text(dt: Dictionary) -> String:
	return "%04d-%02d-%02d %02d:%02d" % [dt.year, dt.month, dt.day, dt.hour, dt.minute]

## Whether the walker at `here` is far enough (`every_ft`) from the last point
## to drop the next one automatically. Never with auto-drop off (0).
static func should_auto_drop(points: Array, here: Vector2, every_ft: float) -> bool:
	if every_ft <= 0.0:
		return false
	if points.is_empty():
		return true
	return feet(flat(points[points.size() - 1]).distance_to(here)) >= every_ft

## A ray hit as an object note: what node it is (its path from `root`), where
## it was hit, which way that surface faces, and the nearest ancestor that can
## be interacted with (gates, doors, cars). `hit` is what
## PhysicsDirectSpaceState3D.intersect_ray returns; `from` is the ray's start.
static func object_from_hit(hit: Dictionary, root: Node, from: Vector3) -> Dictionary:
	var collider := hit.get("collider") as Node
	var pos: Vector3 = hit.position
	var nrm: Vector3 = hit.get("normal", Vector3.UP)
	var interactable := collider
	while interactable and not interactable.has_method("interact"):
		interactable = interactable.get_parent()
	return {
		"node_path": _path_of(collider, root),
		"interactable": _path_of(interactable, root) if interactable else "",
		"hit": {"x": r1(pos.x), "y": r1(pos.y), "z": r1(pos.z)},
		"normal": nrm,
		"surface": surface_text(nrm),
		"distance_ft": r1(feet(from.distance_to(pos))),
	}

## The first thing a ray from `from` along `dir` hits within `reach` metres,
## on the `mask` layers, skipping the `exclude` RIDs: what
## intersect_ray returns, or {} for nothing. The player's crosshair_hit()
## calls this with its interact rays' mask (D-217).
static func ray_hit(space: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, reach: float, mask: int, exclude: Array[RID] = []) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * reach, mask, exclude)
	return space.intersect_ray(query)

static func _path_of(node: Node, root: Node) -> String:
	if node == null:
		return ""
	if root != null and (node == root or root.is_ancestor_of(node)):
		return String(root.get_path_to(node))
	return String(node.get_path())
