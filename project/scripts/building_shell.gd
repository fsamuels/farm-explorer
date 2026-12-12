extends Node3D
## A simple walk-in building (D-115): the same idea as the Shop's shell
## (shop_shell.gd, D-98) but driven by data, so a house or a barn is a few lines
## of scene. The solid placeholder box named `building_name` under Buildings
## stays as the map footprint (this node hides its mesh and turns its collision off); this
## node builds one big hollow room over its footprint in the box's own frame:
## inside wall liners with the door openings cut out (collidable), a visual
## floor, a ceiling (flat, or pitched when `rise` > 0) and a few lights, plus
## working doors (shop_door.gd, E to open).
##
## Exteriors: the house keeps the photo-textured wall planes it already has;
## for a door in one of those, the hole is cut in the plane's texture (alpha)
## where the photographed door is. Walls with no plane are listed in
## `skin_walls` and get a plain skin in `skin_color`, or the Shop's blue
## corrugated metal (corrugated.gd) when `corrugated_skin` is on.
##
## Each entry of `doors` is a Dictionary:
##   wall    "north" | "south" | "east" | "west"
##   u       0..1 across the wall as seen from OUTSIDE, left to right. With a
##           `plane` it is across that plane's texture instead.
##   plane   optional name (under Buildings) of the photo wall plane to cut
##   width, height   the opening, metres (default 0.9 x 2.1)
##   kind    DoorScript.Kind (SWING default, SLIDE for big barn doors)
##   label   shown in the prompt ("Open <label>")
##   ribbed, color   optional leaf look
##   along   optional: the centre's offset along the wall from the footprint's
##           centre, metres, in this node's frame (instead of `u`)
##   glass   a patio slider (shop_door.gd's `glass`): the opening is glazed in
##           two panels and the right-hand one slides over the other (D-170)
##   sill    height of the threshold, metres (default 0): the wall stays up to
##           it and an inside ramp runs down from it to the floor, for a door
##           onto a deck that stands above the ground
##
## `windows` (D-170) are openings with a white frame and glass, each a
## Dictionary: wall, `along` (or `u`), width, y0 (sill), y1 (head) and
## optionally `panes` (2 for a twin window with a centre mullion).
##
## `siding` dresses the skin in the farmhouse's pale blue lap siding
## (siding.gd) instead of `skin_color`.
##
## `open_walls` names walls that are not there at all (a pole barn's open
## sides, D-121): no liner, skin, collision or doors, just the roof above.
##
## `wall_height` (when above 0) is how tall the liners stand, instead of the
## footprint box's height, and `ceiling` off leaves out the built-in ceiling,
## for a building whose roof and underside are built elsewhere (the Front
## Barn's facade, D-125). `front_wall` / `front_u` name where the map's
## teleport puts you when there is no door labelled "front door": that wall,
## `front_u` of the way across it seen from outside (D-125).
##
## Floor hatches (D-147): any node in the `floor_hatch` group whose
## `hatch_building` is this building gives a Rect2 (x, z in this frame) from
## `hatch_rect()`; the floor is then cut around it and made solid, since the
## ground under it has a hole (the House's cellar stairs, bunker.gd).

## `teleport_spot` (when `has_teleport_spot`) is a fixed world spot (x, y
## unused, z) where the map's teleport puts you, facing compass bearing
## `teleport_bearing`, instead of outside a door.
##
## A door entry with `"start_open": true` is built open (E still closes it),
## and one with `"leaf": false` is a bare opening with no door in it (the
## garage's side of the House's pantry door, D-195).
##
## Night lights (D-215): a door entry with `"lamp": "sconce"` gets a lantern on
## the wall to the right of it (seen from outside), and `"lamp": "barn"` a
## gooseneck light over it (porch_lamp.gd). Windows' glass glows warm at night.
## Both follow NightLights (night_lights.gd) through the `night_lit` group.
##
## `paint` (D-195) colours stretches of the inside walls: each entry is a
## Dictionary of wall, `from` and `to` (along the wall's axis in this frame,
## metres from the footprint centre) and `color`. A thin coat goes on the
## liner's inside face, cut round the wall's openings like the liner itself.
@export var has_teleport_spot := false
@export var teleport_spot := Vector3.ZERO
@export var teleport_bearing := 0.0

const WallLayout := preload("res://scripts/wall_layout.gd")
const DoorScript := preload("res://scripts/shop_door.gd")
const Corrugated := preload("res://scripts/corrugated.gd")
const Siding := preload("res://scripts/siding.gd")
const PorchLamp := preload("res://scripts/porch_lamp.gd")
const NightLights := preload("res://scripts/night_lights.gd")
## A sconce's centre: this far past the door's edge, at this height.
const SCONCE_GAP := 0.28
const SCONCE_Y := 1.85
## A barn light's mount sits this far above the door's head.
const BARN_LAMP_ABOVE := 0.3

const WALL_T := 0.15
const SKIN_T := 0.03
const FLOOR_TOP := 0.05  # above the 0.03-0.04 ortho patches

## Per wall: outward axis, whether it runs along local x, the direction left to
## right (seen from outside) runs along that axis, the door yaw and the
## direction of a door's local +X along the axis.
const WALLS := {
	"south": {out = Vector3.BACK, along_x = true, sign = 1.0, yaw = 180.0, dir = -1.0},
	"north": {out = Vector3.FORWARD, along_x = true, sign = -1.0, yaw = 0.0, dir = 1.0},
	"east": {out = Vector3.RIGHT, along_x = false, sign = 1.0, yaw = -90.0, dir = 1.0},
	"west": {out = Vector3.LEFT, along_x = false, sign = -1.0, yaw = 90.0, dir = -1.0},
}

@export var building_name := ""
@export var skin_walls := PackedStringArray()
@export var open_walls := PackedStringArray()
@export var skin_color := Color(0.6, 0.55, 0.5)
@export var corrugated_skin := false
@export var siding := false
@export var liner_color := Color(0.84, 0.82, 0.78)
@export var floor_color := Color(0.45, 0.36, 0.29)
@export var rise := 0.0
@export var wall_height := 0.0
@export var ceiling := true
@export var front_wall := ""
@export var front_u := 0.5
@export var ridge_along_z := false
@export var light_count := 1
@export var doors: Array = []
@export var windows: Array = []
@export var paint: Array = []

## How far into the room a sill ramp runs (D-170).
const RAMP_RUN := 0.9
const TRIM := 0.08
const PAINT_T := 0.004

var width := 1.0
var depth := 1.0
var height := 1.0

var _walls_body: StaticBody3D
var _liner: StandardMaterial3D
var _skin: StandardMaterial3D
var _floor: StandardMaterial3D
var _lights: Array[OmniLight3D] = []
var _window_glass: Array[StandardMaterial3D] = []
var _paints := {}

## Where a door's centre sits along a wall's axis (local x or z, from the
## footprint centre), for fraction `u` left to right seen from outside.
static func along_for(wall: String, u: float, length: float) -> float:
	return (u - 0.5) * length * float(WALLS[wall].sign)

func _ready() -> void:
	var box := get_node_or_null("../" + building_name) as Node3D
	if box == null:
		push_warning("building_shell: no building named '%s'" % building_name)
		return
	add_to_group("front_door_spot")
	var b := box.global_transform.basis
	width = b.x.length()
	depth = b.z.length()
	height = b.y.length()
	global_transform = frame_for(box)
	# The placeholder box stays as the map footprint but stops being seen or hit.
	var box_mesh := box.get_node_or_null("MeshInstance3D") as Node3D
	if box_mesh:
		box_mesh.visible = false
	var box_shape := box.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if box_shape:
		# Now, not deferred: a car parked inside (the UTV in the Front Barn)
		# would otherwise be shoved out of the solid box on the first physics
		# frame, straight down through the thin terrain collider (D-147).
		box_shape.disabled = true
	_liner = _material(liner_color, true)
	if siding:
		_skin = Siding.material()
	elif corrugated_skin:
		_skin = Corrugated.material()
	else:
		_skin = _material(skin_color, false)
	_floor = _material(floor_color, false)
	_walls_body = StaticBody3D.new()
	_walls_body.name = "Walls"
	add_child(_walls_body)
	_build()

## The frame a shell over `box` builds in: the box's centre at ground level,
## turned with the box, +y up. bunker.gd uses the same one.
static func frame_for(box: Node3D) -> Transform3D:
	var x_axis := box.global_transform.basis.x.normalized()
	return Transform3D(Basis(x_axis, Vector3.UP, x_axis.cross(Vector3.UP)),
			Vector3(box.global_position.x, 0.0, box.global_position.z))

## The room's lights are on only while the camera is inside (or at the door),
## and not below the floor: unshadowed omnis would otherwise shine through the
## walls and roof at night, or down through the floor into a cellar.
func _process(_delta: float) -> void:
	if _lights.is_empty():
		return
	var cam := get_viewport().get_camera_3d()
	var on := false
	if cam:
		var p := to_local(cam.global_position)
		on = absf(p.x) < width / 2.0 + 1.0 and absf(p.z) < depth / 2.0 + 1.0 and p.y < height + rise + 2.0 and p.y > -0.5
	if _lights[0].visible != on:
		for light in _lights:
			light.visible = on

func _material(color: Color, both_sides: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if both_sides:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## The building this shell belongs to, for the map's teleport (D-118).
func spot_building() -> String:
	return building_name

## The door entries that get built: those not on an open wall.
func live_doors() -> Array:
	return doors.filter(func(d: Dictionary) -> bool: return not open_walls.has(d.wall))

## World position `clearance` metres outside the building's way in: the door
## labelled "front door" if there is one, else `front_wall` (when set), else
## the first door, else the middle of the first open wall; null with none.
func front_door_spot(clearance: float) -> Variant:
	if has_teleport_spot:
		return teleport_spot
	var live := live_doors()
	var d: Dictionary = {}
	for candidate: Dictionary in live:
		if candidate.get("label", "") == "front door":
			d = candidate
			break
	if d.is_empty():
		if front_wall != "":
			d = {"wall": front_wall, "u": front_u}
		elif not live.is_empty():
			d = live[0]
		elif not open_walls.is_empty():
			d = {"wall": open_walls[0], "u": 0.5}
		else:
			return null
	var spec: Dictionary = WALLS[d.wall]
	var out: Vector3 = spec.out
	var along := _door_along(d)
	var half: float = (depth if spec.along_x else width) / 2.0 + clearance
	var local := Vector3(along, 0.0, out.z * half) if spec.along_x else Vector3(out.x * half, 0.0, along)
	return to_global(local)

func _wall_length(wall: String) -> float:
	return width if WALLS[wall].along_x else depth

## A door entry's centre along its wall's axis, from the footprint centre. With
## a photo plane it follows that texture's `u`, else the wall's own.
func _door_along(d: Dictionary) -> float:
	var wall: String = d.wall
	if d.has("along"):
		return float(d.along)
	if d.has("plane"):
		var plane := get_node("../" + String(d.plane)) as MeshInstance3D
		var size := (plane.mesh as PlaneMesh).size
		var world := plane.global_transform * Vector3((float(d.u) - 0.5) * size.x, 0.0, (0.5) * size.y)
		var local := to_local(world)
		return local.x if WALLS[wall].along_x else local.z
	return along_for(wall, float(d.u), _wall_length(wall))

func _build() -> void:
	var by_wall := {}
	for wall in WALLS:
		by_wall[wall] = []
	var lamps := []
	for d: Dictionary in doors:
		if open_walls.has(d.wall):
			push_warning("building_shell: a door on the open %s wall is skipped" % d.wall)
			continue
		var w := float(d.get("width", 0.9))
		var h := float(d.get("height", 2.1))
		var c := _door_along(d)
		var sill := float(d.get("sill", 0.0))
		by_wall[d.wall].append({c = c, w = w + 0.04, y0 = sill, y1 = h})
		if d.has("plane"):
			_cut_hole(d, c, w, h)
		if d.get("leaf", true):
			_add_door(d, c, w, h)
		if sill > 0.0:
			_add_sill_ramp(d.wall, c, w + 0.04, sill)
		if String(d.get("lamp", "")) != "":
			lamps.append([d, c, w, h])
	for win: Dictionary in windows:
		if open_walls.has(win.wall):
			continue
		var c := _door_along(win)
		var w := float(win.width)
		by_wall[win.wall].append({c = c, w = w, y0 = float(win.y0), y1 = float(win.y1)})
		_add_window(win, c)
	# Lamps last, so a sconce can step round every window and door on its wall.
	for l in lamps:
		_add_lamp(l[0], l[1], l[2], l[3], by_wall[l[0].wall])
	for wall in WALLS:
		if open_walls.has(wall):
			continue
		_build_wall(wall, by_wall[wall], skin_walls.has(wall))
	_build_floor()
	if ceiling:
		_build_ceiling()
	_build_lights()
	if not _window_glass.is_empty():
		add_to_group("night_lit")

## Where a door's lamp goes, in this frame: a sconce beside the door on its
## right seen from outside (stepping on past any window or door in
## `openings`, each {c, w, y0, y1} along the same wall), a barn light centred
## over it; both on the outside face of the wall. Returns [position, yaw in
## degrees] (the lamp's -Z out).
static func lamp_spot(wall: String, c: float, w: float, h: float, style: String, half_span: float, openings: Array = []) -> Array:
	var spec: Dictionary = WALLS[wall]
	var out: Vector3 = spec.out
	var along := c
	var y := h + BARN_LAMP_ABOVE
	if style == "sconce":
		y = minf(SCONCE_Y, h - 0.2)
		along = sconce_along(c + float(spec.sign) * (w / 2.0 + SCONCE_GAP), float(spec.sign), y, openings)
	var pos := Vector3(along, y, out.z * half_span) if spec.along_x else Vector3(out.x * half_span, y, along)
	# The lamp's local -Z points out of the wall.
	var yaw := rad_to_deg(atan2(-out.x, -out.z))
	return [pos, yaw]

## A sconce's centre along the wall, starting at `along` and stepping in
## direction `dir` past any opening whose span it would overlap at height `y`.
static func sconce_along(along: float, dir: float, y: float, openings: Array) -> float:
	const HALF := 0.1  # half the fixture's width, plus a little
	for i in 8:
		var moved := false
		for o in openings:
			if y + 0.2 < float(o.y0) or y - 0.2 > float(o.y1):
				continue
			if absf(along - float(o.c)) < float(o.w) / 2.0 + HALF:
				along = float(o.c) + dir * (float(o.w) / 2.0 + SCONCE_GAP)
				moved = true
		if not moved:
			break
	return along

func _add_lamp(d: Dictionary, c: float, w: float, h: float, openings: Array) -> void:
	var style := String(d.lamp)
	var spec: Dictionary = WALLS[d.wall]
	# Just proud of the skin (and of a photo plane, which sits 2 cm out).
	var half_span: float = (depth if spec.along_x else width) / 2.0 + 0.03
	var spot := lamp_spot(d.wall, c, w, h, style, half_span, openings)
	var lamp := PorchLamp.new()
	lamp.name = "Lamp_%s_%d" % [d.wall, get_child_count()]
	lamp.style = PorchLamp.Style.BARN if style == "barn" else PorchLamp.Style.SCONCE
	lamp.position = spot[0]
	lamp.rotation_degrees.y = spot[1]
	add_child(lamp)

## Windows glow warm at night (D-215): NightLights calls this.
func set_night_level(v: float) -> void:
	for m in _window_glass:
		m.emission_energy_multiplier = NightLights.window_glow(v)
		m.albedo_color.a = lerpf(0.65, 0.92, clampf(v, 0.0, 1.0))

## One wall's inside liner (and, when asked, an outside skin), cut around the
## openings.
func _build_wall(wall: String, openings: Array, with_skin: bool) -> void:
	var spec: Dictionary = WALLS[wall]
	var outward: Vector3 = spec.out
	var along_x: bool = spec.along_x
	var length := _wall_length(wall)
	var offset := (depth if along_x else width) / 2.0
	var body_t := WALL_T - SKIN_T
	var wall_h := wall_height if wall_height > 0.0 else height
	for r in WallLayout.pieces(length, wall_h, openings):
		var along := r.position.x + r.size.x / 2.0
		var y := r.position.y + r.size.y / 2.0
		var body_off := offset - SKIN_T - body_t / 2.0
		var skin_off := offset - SKIN_T / 2.0
		if along_x:
			_add_box(Vector3(along, y, outward.z * body_off), Vector3(r.size.x, r.size.y, body_t), _liner, true)
			if with_skin:
				_add_box(Vector3(along, y, outward.z * skin_off), Vector3(r.size.x, r.size.y, SKIN_T), _skin, false)
		else:
			_add_box(Vector3(outward.x * body_off, y, along), Vector3(body_t, r.size.y, r.size.x), _liner, true)
			if with_skin:
				_add_box(Vector3(outward.x * skin_off, y, along), Vector3(SKIN_T, r.size.y, r.size.x), _skin, false)
		_paint_piece(wall, r, offset - WALL_T - PAINT_T / 2.0)

## The coats of `paint` over one liner piece (Rect2 in along-wall, height).
func _paint_piece(wall: String, r: Rect2, face: float) -> void:
	var spec: Dictionary = WALLS[wall]
	var out: Vector3 = spec.out
	for p: Dictionary in paint:
		if p.wall != wall:
			continue
		var a := maxf(r.position.x, minf(float(p.from), float(p.to)))
		var b := minf(r.end.x, maxf(float(p.from), float(p.to)))
		if b - a < 0.005:
			continue
		var mat: StandardMaterial3D = _paints.get(p.color)
		if mat == null:
			mat = _material(p.color, false)
			_paints[p.color] = mat
		var along := (a + b) / 2.0
		var y := r.get_center().y
		if spec.along_x:
			_add_box(Vector3(along, y, out.z * face), Vector3(b - a, r.size.y, PAINT_T), mat, false)
		else:
			_add_box(Vector3(out.x * face, y, along), Vector3(PAINT_T, r.size.y, b - a), mat, false)

func _add_door(d: Dictionary, c: float, w: float, h: float) -> void:
	var spec: Dictionary = WALLS[d.wall]
	var door := DoorScript.new()
	door.kind = d.get("kind", DoorScript.Kind.SWING)
	door.width = w + 0.04
	door.height = h - 0.02
	door.label = d.get("label", "door")
	door.ribbed = d.get("ribbed", false)
	if d.has("color"):
		door.color = d.color
	var half: float = (depth if spec.along_x else width) / 2.0
	var start: float = c - float(spec.dir) * (w / 2.0 + 0.02)
	var out: Vector3 = spec.out
	var slide: bool = door.kind == DoorScript.Kind.SLIDE
	var perp := half if slide else half - WALL_T / 2.0
	var sill := float(d.get("sill", 0.0))
	if d.get("glass", false):
		# A patio slider sits in the wall's thickness, over its sill.
		door.kind = DoorScript.Kind.SLIDE
		door.glass = true
		door.color = d.get("color", Color(0.95, 0.95, 0.93))
		door.height = h - sill - 0.02
		door.thickness = 0.045
		door.swing_time = 0.6
		door.slide = -(door.width / 2.0 - DoorScript.GLASS_FRAME / 2.0)
		perp = half - WALL_T / 2.0
	elif slide:
		door.thickness = 0.06
		door.offset_z = -0.04
		door.slide = float(spec.dir) * (w + 0.1)
		door.swing_time = 1.2
		door.window_pane = false
	else:
		door.window_pane = d.get("window_pane", true)
	if spec.along_x:
		door.position = Vector3(start, sill, out.z * perp)
	else:
		door.position = Vector3(out.x * perp, sill, start)
	door.rotation_degrees.y = float(spec.yaw)
	door.name = "Door_%s_%d" % [d.wall, get_child_count()]
	door.set_meta("wall", d.wall)
	door.start_open = d.get("start_open", false)
	add_child(door)

## A point in this frame from wall coordinates: `along` the wall, `inward`
## metres in from its outside face, at height `y`.
func _wall_point(wall: String, along: float, inward: float, y: float) -> Vector3:
	var spec: Dictionary = WALLS[wall]
	var out: Vector3 = spec.out
	var face: float = (depth if spec.along_x else width) / 2.0 - inward
	return Vector3(along, y, out.z * face) if spec.along_x else Vector3(out.x * face, y, along)

## A wedge inside a raised doorway, from the sill down to the ground, so the
## player can walk in off a deck and back out again (D-170).
func _add_sill_ramp(wall: String, c: float, w: float, sill: float) -> void:
	var pts := PackedVector3Array()
	for a in [c - w / 2.0, c + w / 2.0]:
		pts.append(_wall_point(wall, a, WALL_T, sill))
		pts.append(_wall_point(wall, a, WALL_T, 0.0))
		pts.append(_wall_point(wall, a, WALL_T + RAMP_RUN, 0.0))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var cs := CollisionShape3D.new()
	cs.name = "SillRamp"
	cs.shape = shape
	_walls_body.add_child(cs)
	# Its visible top and sides, in the floor's colour.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tri in [[0, 3, 5], [0, 5, 2], [0, 2, 1], [3, 4, 5]]:
		for i in tri:
			st.add_vertex(pts[i])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "SillRampMesh"
	mi.mesh = st.commit()
	var m := _floor.duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	add_child(mi)

## A window in a cut opening: white trim proud of the outside face, a sill,
## tinted glass in the middle of the wall and a meeting rail (or, for a twin,
## a centre mullion).
func _add_window(win: Dictionary, c: float) -> void:
	var wall: String = win.wall
	var w := float(win.width)
	var y0 := float(win.y0)
	var y1 := float(win.y1)
	var trim := _material(Color(0.95, 0.95, 0.93), false)
	var t := TRIM
	var spec: Dictionary = WALLS[wall]
	# Trim: head, sill (deeper), jambs, all just outside the skin.
	var parts := [
		[c, y1 + t / 2.0, w + 2 * t, t, 0.04],
		[c, y0 - t / 2.0, w + 2 * t + 0.06, t, 0.07],
		[c - w / 2.0 - t / 2.0, (y0 + y1) / 2.0, t, y1 - y0, 0.04],
		[c + w / 2.0 + t / 2.0, (y0 + y1) / 2.0, t, y1 - y0, 0.04],
	]
	if int(win.get("panes", 1)) == 2:
		parts.append([c, (y0 + y1) / 2.0, 0.07, y1 - y0, 0.04])
	else:
		parts.append([c, (y0 + y1) / 2.0, w, 0.05, 0.04])
	for p in parts:
		var proud: float = p[4]
		var pos := _wall_point(wall, p[0], -proud / 2.0 + 0.005, p[1])
		var size := Vector3(p[2], p[3], proud) if spec.along_x else Vector3(proud, p[3], p[2])
		_add_box(pos, size, trim, false)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.12, 0.16, 0.18, 0.65)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.5
	glass.roughness = 0.05
	glass.emission_enabled = true
	glass.emission = PorchLamp.WARM
	glass.emission_energy_multiplier = 0.0
	_window_glass.append(glass)
	var size := Vector3(w, y1 - y0, 0.02) if spec.along_x else Vector3(0.02, y1 - y0, w)
	_add_box(_wall_point(wall, c, WALL_T / 2.0, (y0 + y1) / 2.0), size, glass, true)

## Punch the doorway out of a photo wall plane: copy its texture, make the
## door's rectangle transparent and switch the material to alpha scissor.
func _cut_hole(d: Dictionary, c: float, w: float, h: float) -> void:
	var plane := get_node("../" + String(d.plane)) as MeshInstance3D
	var material := plane.get_surface_override_material(0) as StandardMaterial3D
	if material == null or material.albedo_texture == null:
		push_warning("building_shell: %s has no textured material to cut a doorway in" % d.plane)
		return
	var image := material.albedo_texture.get_image()
	if image == null:
		push_warning("building_shell: could not read the texture of %s" % d.plane)
		return
	if image.is_compressed() and image.decompress() != OK:
		push_warning("building_shell: could not decompress the texture of %s, so its doorway is not cut" % d.plane)
		return
	image.convert(Image.FORMAT_RGBA8)
	var size := (plane.mesh as PlaneMesh).size
	var spec: Dictionary = WALLS[d.wall]
	# The doorway's corners in the shell's frame, through the plane, to texture uv.
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for sa in [-0.5, 0.5]:
		for y in [0.0, h]:
			var a: float = c + float(sa) * w
			var local := Vector3(a, y, 0.0) if spec.along_x else Vector3(0.0, y, a)
			var on_plane := plane.to_local(to_global(local))
			var uv := Vector2(on_plane.x / size.x + 0.5, on_plane.z / size.y + 0.5)
			lo = lo.min(uv)
			hi = hi.max(uv)
	# Everything from the door's top edge to the bottom of the picture (the
	# stoop and foundation under the door) goes too, so the way in is clear.
	var px := Rect2i(Vector2i(floori(lo.x * image.get_width()), floori(lo.y * image.get_height())),
			Vector2i(ceili((hi.x - lo.x) * image.get_width()), image.get_height()))
	px = px.intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	image.fill_rect(px, Color(0, 0, 0, 0))
	image.generate_mipmaps()
	var cut := material.duplicate() as StandardMaterial3D
	cut.albedo_texture = ImageTexture.create_from_image(image)
	cut.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	cut.alpha_scissor_threshold = 0.5
	plane.set_surface_override_material(0, cut)

## The openings floor hatches ask for, as Rect2s in this frame's (x, z).
func floor_holes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if not is_inside_tree():
		return out
	for node in get_tree().get_nodes_in_group("floor_hatch"):
		if node.get("hatch_building") == building_name and node.has_method("hatch_rect"):
			out.append(node.hatch_rect())
	return out

func _build_floor() -> void:
	var inner := Vector2(width - 2 * WALL_T, depth - 2 * WALL_T)
	var holes := floor_holes()
	if holes.is_empty():
		# Visual only: the player walks on the ground's own collision.
		_add_box(Vector3(0, FLOOR_TOP / 2.0, 0), Vector3(inner.x, FLOOR_TOP, inner.y), _floor, false)
		return
	# Cut around the hatches like a wall around its doors (x along, z "up"),
	# and make it solid: the ground under a hatch has a hole in it.
	var openings := []
	for r in holes:
		openings.append({c = r.get_center().x, w = r.size.x, y0 = r.position.y + inner.y / 2.0, y1 = r.end.y + inner.y / 2.0})
	for piece in WallLayout.pieces(inner.x, inner.y, openings):
		var c := piece.get_center()
		_add_box(Vector3(c.x, FLOOR_TOP / 2.0, c.y - inner.y / 2.0), Vector3(piece.size.x, FLOOR_TOP, piece.size.y), _floor, true)

func _build_ceiling() -> void:
	var half_len := (depth if ridge_along_z else width) / 2.0 - WALL_T
	var half_cross := (width if ridge_along_z else depth) / 2.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := height - 0.02
	if rise <= 0.0:
		_quad(st, Vector3(-half_len, h, -half_cross), Vector3(half_len, h, -half_cross), Vector3(half_len, h, half_cross), Vector3(-half_len, h, half_cross), Vector3.DOWN)
	else:
		# Underside of both slopes, nudged down so it never z-fights the roof,
		# and the inside of the two end walls up to the ridge. Built with the
		# ridge along x (cross axis z), then turned if the ridge runs along z.
		var r := rise - 0.04
		_quad(st, Vector3(-half_len, h, -half_cross), Vector3(half_len, h, -half_cross), Vector3(half_len, h + r, 0), Vector3(-half_len, h + r, 0), Vector3(0, -half_cross, r).normalized())
		_quad(st, Vector3(-half_len, h + r, 0), Vector3(half_len, h + r, 0), Vector3(half_len, h, half_cross), Vector3(-half_len, h, half_cross), Vector3(0, -half_cross, -r).normalized())
		for sx in [-1.0, 1.0]:
			var n := Vector3(sx, 0, 0)
			st.set_normal(n); st.add_vertex(Vector3(sx * half_len, h, -half_cross))
			st.set_normal(n); st.add_vertex(Vector3(sx * half_len, h, half_cross))
			st.set_normal(n); st.add_vertex(Vector3(sx * half_len, h + r, 0))
	var mi := MeshInstance3D.new()
	mi.name = "Ceiling"
	mi.mesh = st.commit()
	mi.material_override = _liner
	if ridge_along_z:
		mi.rotation_degrees.y = 90.0
	add_child(mi)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for p in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(p)

func _build_lights() -> void:
	for i in maxi(light_count, 1):
		var f := (float(i) + 0.5) / float(maxi(light_count, 1)) - 0.5
		var light := OmniLight3D.new()
		var long_axis := (depth if ridge_along_z else width)
		light.position = Vector3(0, height * 0.85 + rise * 0.3, f * long_axis * 0.8) if ridge_along_z \
				else Vector3(f * long_axis * 0.8, height * 0.85 + rise * 0.3, 0)
		light.omni_range = maxf(width, depth) * 0.7
		light.light_energy = 1.0
		light.light_color = Color(1.0, 0.95, 0.85)
		light.shadow_enabled = false
		light.visible = false
		add_child(light)
		_lights.append(light)

func _add_box(pos: Vector3, size: Vector3, material: Material, collide: bool) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	add_child(mi)
	if collide:
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = pos
		_walls_body.add_child(cs)
