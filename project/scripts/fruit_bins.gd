extends Node3D
## Two fruit picking bins (D-212, D-213): the big off-white plastic square bins
## growers use for apples and other crops, each standing on pallet-style skids.
## Beside each one is a 5 ft (1.524 m) post, and a black hay bag holding a full
## 90 lb bale leans against the post's top at about 45 degrees, reaching down
## over the bin to a strap tied to the bin's far inside wall, so a horse can eat
## from the bin without pulling the hay out onto the ground.
##
## Both bins are fitted to the middle-section drone orthomosaic (D-213): centre,
## size and edge angle from a rectangle fit to each bin's white rim, and the far
## wall is the one with the dark hay against it in the photo.
##
## Each bin is built in its own frame: local -Z is its front (the far wall the
## bag is tied to) and the post stands behind the back wall on local +Z. The
## frame is turned so the front faces the bin's compass bearing.

## Each bin: (x, z) of its centre in scene metres, and the compass bearing
## (degrees, 0 = north, clockwise) its far wall faces.
const BINS := [
	{"at": Vector2(-2.30, -41.30), "bearing": 296.5},
	{"at": Vector2(-0.96, -46.17), "bearing": 259.5},
]

## Side of the square bin, m (the fitted footprints are 1.05 to 1.13 m).
const BIN_SIDE := 1.12
const BIN_HEIGHT := 0.74
const WALL := 0.045
## The skids the bin stands on, m.
const SKID := 0.12
const POST_HEIGHT := 1.524  # 5 ft
const POST_SIDE := 0.09
## Gap between the bin's back wall and its post, m.
const POST_GAP := 0.06
const BALE_POUNDS := 90.0
## The bag's size, m: a 90 lb bale lengthways (along Y) in its black net bag.
const BAG_SIZE := Vector3(0.46, 1.0, 0.36)
## How far the bag leans from upright, degrees: its top rests on the post.
const BAG_LEAN := 45.0
## How far below the post's top the bag's top rests, m.
const BAG_TOP_DROP := 0.06

const BIN_COLOR := Color(0.84, 0.82, 0.74)
const SKID_COLOR := Color(0.72, 0.7, 0.62)
const POST_COLOR := Color(0.5, 0.36, 0.22)
const BAG_COLOR := Color(0.05, 0.05, 0.06)
const ROPE_COLOR := Color(0.1, 0.1, 0.1)

func _ready() -> void:
	add_to_group("fruit_bins")
	for i in BINS.size():
		add_child(_build_bin(i))

## The bin BINS[i], placed on the ground and turned to face its bearing.
func _build_bin(i: int) -> Node3D:
	var at: Vector2 = BINS[i].at
	var root := StaticBody3D.new()
	root.name = "Bin%d" % (i + 1)
	root.rotation.y = yaw_for_bearing(BINS[i].bearing)
	root.position = Vector3(at.x, ground_under(at, root.rotation.y), at.y)
	_skids(root)
	_walls(root)
	_post_and_bag(root)
	# One solid block for the bin and one thin one for the post. Deliberately
	# not hollow: nothing in the game climbs into a bin, and a solid block keeps
	# the player from snagging on the thin walls and rim.
	_collider(root, Vector3(BIN_SIDE, BIN_HEIGHT, BIN_SIDE), Vector3(0, BIN_HEIGHT * 0.5, 0))
	_collider(root, Vector3(POST_SIDE, POST_HEIGHT, POST_SIDE), post_position() + Vector3(0, POST_HEIGHT * 0.5, 0))
	return root

## Ground height at a scene (x, z): the terrain's own, so the bins sit on it.
static func ground_height(at: Vector2) -> float:
	return preload("res://scripts/terrain_math.gd").height_at(at.x, at.y)

## Height to stand a bin at (x, z) turned `yaw`: the lowest of its four
## corners, so on a slope the skids sink a little at the high side rather than
## float at the low one.
static func ground_under(at: Vector2, yaw: float) -> float:
	var lowest := ground_height(at)
	for corner in footprint(at, yaw):
		lowest = minf(lowest, ground_height(corner))
	return lowest

## The four corners of a bin at (x, z) turned `yaw`, in scene (x, z).
static func footprint(at: Vector2, yaw: float) -> Array[Vector2]:
	var h := BIN_SIDE * 0.5
	var out: Array[Vector2] = []
	for c in [Vector2(-h, -h), Vector2(h, -h), Vector2(h, h), Vector2(-h, h)]:
		# A Y rotation by yaw maps local (x, z) to (x cos + z sin, -x sin + z cos).
		out.append(at + Vector2(c.x * cos(yaw) + c.y * sin(yaw), -c.x * sin(yaw) + c.y * cos(yaw)))
	return out

## Y rotation that turns a node's -Z (its front) to compass bearing `deg`.
static func yaw_for_bearing(deg: float) -> float:
	return -deg_to_rad(deg)

## Where the post stands in the bin's frame (its foot), behind the back wall.
static func post_position() -> Vector3:
	return Vector3(0.0, 0.0, BIN_SIDE * 0.5 + POST_GAP + POST_SIDE * 0.5)

## Unit vector up the bag's long axis, in the bin's frame: leaning BAG_LEAN
## from upright toward the post (+Z).
static func bag_axis() -> Vector3:
	var lean := deg_to_rad(BAG_LEAN)
	return Vector3(0.0, cos(lean), sin(lean))

## Centre of the top end of the bag, in the bin's frame: its back face rests
## on the post's front face, just below the post's top.
static func bag_top() -> Vector3:
	var face_z := post_position().z - POST_SIDE * 0.5
	# Step in from the post by half the bag's thickness, measured square to
	# the bag's leaning face.
	var lean := deg_to_rad(BAG_LEAN)
	return Vector3(0.0, POST_HEIGHT - BAG_TOP_DROP, face_z - BAG_SIZE.z * 0.5 / cos(lean))

## Centre of the bottom end of the bag, in the bin's frame.
static func bag_bottom() -> Vector3:
	return bag_top() - bag_axis() * BAG_SIZE.y

## Where the strap from the bag's bottom is tied: the far (-Z) wall's inside.
static func strap_anchor() -> Vector3:
	return Vector3(0.0, BIN_HEIGHT - 0.12, -BIN_SIDE * 0.5 + WALL)

func _skids(root: Node3D) -> void:
	for dx in [-0.38, 0.0, 0.38]:
		_box(root, Vector3(0.1, SKID, BIN_SIDE), Vector3(dx, SKID * 0.5, 0), SKID_COLOR)
	# The floor, on top of the skids.
	_box(root, Vector3(BIN_SIDE, WALL, BIN_SIDE), Vector3(0, SKID + WALL * 0.5, 0), BIN_COLOR)

func _walls(root: Node3D) -> void:
	var h := BIN_HEIGHT - SKID
	var y := SKID + h * 0.5
	var half := BIN_SIDE * 0.5 - WALL * 0.5
	_box(root, Vector3(BIN_SIDE, h, WALL), Vector3(0, y, -half), BIN_COLOR)
	_box(root, Vector3(BIN_SIDE, h, WALL), Vector3(0, y, half), BIN_COLOR)
	_box(root, Vector3(WALL, h, BIN_SIDE - 2.0 * WALL), Vector3(-half, y, 0), BIN_COLOR)
	_box(root, Vector3(WALL, h, BIN_SIDE - 2.0 * WALL), Vector3(half, y, 0), BIN_COLOR)
	# The thick rolled rim round the top.
	var top := BIN_HEIGHT - 0.015
	_box(root, Vector3(BIN_SIDE + 0.03, 0.03, 0.07), Vector3(0, top, -half), BIN_COLOR)
	_box(root, Vector3(BIN_SIDE + 0.03, 0.03, 0.07), Vector3(0, top, half), BIN_COLOR)
	_box(root, Vector3(0.07, 0.03, BIN_SIDE), Vector3(-half, top, 0), BIN_COLOR)
	_box(root, Vector3(0.07, 0.03, BIN_SIDE), Vector3(half, top, 0), BIN_COLOR)

func _post_and_bag(root: Node3D) -> void:
	var foot := post_position()
	_box(root, Vector3(POST_SIDE, POST_HEIGHT, POST_SIDE), foot + Vector3(0, POST_HEIGHT * 0.5, 0), POST_COLOR)
	# The bag: a black net round the bale, two boxes turned against each other
	# about its long axis so it reads rounded, leaning with its top on the post.
	var bag := Node3D.new()
	bag.name = "HayBag"
	bag.position = (bag_top() + bag_bottom()) * 0.5
	bag.rotation.x = deg_to_rad(BAG_LEAN)
	root.add_child(bag)
	_box(bag, BAG_SIZE, Vector3.ZERO, BAG_COLOR)
	var turned := _box(bag, BAG_SIZE * Vector3(0.92, 0.96, 0.92), Vector3.ZERO, BAG_COLOR)
	turned.rotation.y = PI * 0.25
	# The gathered neck, tied round the post's top.
	_box(bag, Vector3(0.14, 0.1, 0.12), Vector3(0, BAG_SIZE.y * 0.5 + 0.05, 0), BAG_COLOR)
	# The strap from the bag's bottom to the far wall's inside.
	_rope(root, bag_bottom(), strap_anchor())

## A thin rope between two points in `root`'s frame.
func _rope(root: Node3D, a: Vector3, b: Vector3) -> void:
	var length := a.distance_to(b)
	var rope := _box(root, Vector3(0.02, 0.02, length), (a + b) * 0.5, ROPE_COLOR)
	if length > 0.001:
		rope.basis = Basis.looking_at((b - a).normalized(), Vector3.UP)

func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node

func _collider(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = at
	body.add_child(col)
