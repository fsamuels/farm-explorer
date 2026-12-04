extends Node3D
## Two fruit picking bins (D-212): the big off-white plastic square bins growers
## use for apples and other crops, about 1.2 m on a side and 0.75 m tall, each
## standing on its own pallet-style skids. Beside each one is a 5 ft (1.524 m)
## post with a black hay bag (a full 90 lb bale) hanging from its top and tied to
## the far inside wall of the bin, so a horse can eat from the bin without
## tipping the hay out. The two sit side by side, the second just north of the
## first, at the spot the owner read off the ground imagery.
##
## Each bin is built in its own frame (local -Z is its front, the post is on its
## local +X side) and the frame is turned so the front faces `bearing`.

## (x, z) of the first bin, and the one just north of it, in scene metres. Turned
## 313 degrees the bins are nearly diamonds pointing north and south, so 2.1 m
## between centres leaves about 0.35 m between the nearest corners.
const SPOTS: Array[Vector2] = [Vector2(-2.5, -41.5), Vector2(-2.5, -43.6)]
## Compass bearing (degrees, 0 = north, clockwise) the bins face.
const BEARING := 313.0

const BIN_SIDE := 1.2
const BIN_HEIGHT := 0.75
const WALL := 0.045
## The skids the bin stands on, m.
const SKID := 0.12
const POST_HEIGHT := 1.524  # 5 ft
const POST_SIDE := 0.09
## Gap between the bin's side and its post, m.
const POST_GAP := 0.06
const BALE_POUNDS := 90.0
## The bag's size, m: a 90 lb bale stood on end, in its black net bag.
const BAG_SIZE := Vector3(0.46, 0.9, 0.36)
## How far the bag hangs off the far wall's inside face, m.
const BAG_FROM_WALL := 0.07
## Height of the bottom of the bag above the ground, m.
const BAG_BOTTOM := 0.42

const BIN_COLOR := Color(0.84, 0.82, 0.74)
const SKID_COLOR := Color(0.72, 0.7, 0.62)
const POST_COLOR := Color(0.5, 0.36, 0.22)
const BAG_COLOR := Color(0.05, 0.05, 0.06)
const ROPE_COLOR := Color(0.1, 0.1, 0.1)

func _ready() -> void:
	add_to_group("fruit_bins")
	for i in SPOTS.size():
		add_child(_build_bin(i))

## The bin at SPOTS[i], placed on the ground and turned to face BEARING.
func _build_bin(i: int) -> Node3D:
	var at := SPOTS[i]
	var root := StaticBody3D.new()
	root.name = "Bin%d" % (i + 1)
	root.rotation.y = yaw_for_bearing(BEARING)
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

## Where the post stands in the bin's frame (its foot).
static func post_position() -> Vector3:
	return Vector3(BIN_SIDE * 0.5 + POST_GAP + POST_SIDE * 0.5, 0.0, 0.0)

## Centre of the bag in the bin's frame: hung just inside the far (-X) wall.
static func bag_center() -> Vector3:
	var x := -BIN_SIDE * 0.5 + WALL + BAG_FROM_WALL + BAG_SIZE.x * 0.5
	return Vector3(x, BAG_BOTTOM + BAG_SIZE.y * 0.5, 0.0)

func _skids(root: Node3D) -> void:
	for dz in [-0.4, 0.0, 0.4]:
		_box(root, Vector3(BIN_SIDE, SKID, 0.1), Vector3(0, SKID * 0.5, dz), SKID_COLOR)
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
	var c := bag_center()
	# The bag: a black net round the bale, two boxes turned against each other so
	# it reads rounded, with a gathered neck at the top.
	_box(root, BAG_SIZE, c, BAG_COLOR)
	var turned := _box(root, BAG_SIZE * Vector3(0.92, 0.96, 0.92), c, BAG_COLOR)
	turned.rotation.y = PI * 0.25
	var top_y := BAG_BOTTOM + BAG_SIZE.y
	_box(root, Vector3(0.14, 0.1, 0.12), Vector3(c.x, top_y + 0.05, 0), BAG_COLOR)
	# The bag hangs from the post's top on a rope over the bin...
	var rope_top := Vector3(foot.x - POST_SIDE * 0.5, POST_HEIGHT - 0.08, 0)
	_rope(root, rope_top, Vector3(c.x, top_y + 0.1, 0))
	# ...and is tied back to a loop on the far wall's inside, so it holds still.
	var wall_in := Vector3(-BIN_SIDE * 0.5 + WALL, BAG_BOTTOM + BAG_SIZE.y * 0.75, 0)
	_rope(root, wall_in, Vector3(c.x - BAG_SIZE.x * 0.5, wall_in.y, 0))

## A thin round-ish rope between two points in `root`'s frame.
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
