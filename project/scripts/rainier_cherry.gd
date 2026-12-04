extends Node3D
## A Rainier cherry tree (D-205), about 15 ft (4.6 m), in the strip of grass
## south of the barn where the owner asked for one. The node stands at the
## tree's spot; on _ready it grows the tree there, on the ground.
##
## build() grows one from a seed: a short trunk, three to five scaffold limbs
## spreading out and up into a rounded, open crown, smooth red-brown bark with
## pale horizontal bands (lenticels), and broad deep-green leaves in clusters
## with pairs of yellow cherries blushed red hanging among them. Limbs fork
## like the Russian olive's (D-194), with less wander and sag; the leaf card
## is birch.gd's. Bark, leaves, and a solid trunk; the crown is walk-through.

const Birch := preload("res://scripts/birch.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")

## 15 ft.
const HEIGHT := 4.6
const SEED := 2050
const DEPTH := 3
const BARK_COLOR := Color(0.42, 0.22, 0.17)
const LEAF_COLOR := Color(0.22, 0.42, 0.14)
const CHERRY_YELLOW := Color(0.98, 0.84, 0.35)
const CHERRY_BLUSH := Color(0.86, 0.2, 0.15)
const TRUNK_RADIUS := 0.13
const REF_HEIGHT := 4.6

static var _leaf_material: StandardMaterial3D
static var _bark_material: StandardMaterial3D

func _ready() -> void:
	var tree := build(SEED, HEIGHT)
	tree.position.y = TerrainMath.height_at(global_position.x, global_position.z) - global_position.y
	add_child(tree)

## A Rainier cherry about `height` metres tall from `seed`.
static func build(seed: int, height: float) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var scale := height / REF_HEIGHT
	var girth := pow(scale, 0.8)
	# The trunk to where the scaffold limbs branch, a little over a metre up.
	var fork_at := Vector3(rng.randf_range(-0.05, 0.05), 1.1 * scale, rng.randf_range(-0.05, 0.05))
	var trunk: Array[Vector3] = [Vector3(0, -0.1, 0), fork_at * 0.5, fork_at]
	var trunk_radii: Array[float] = [TRUNK_RADIUS * girth, TRUNK_RADIUS * 0.9 * girth, TRUNK_RADIUS * 0.8 * girth]
	Birch._tube(bark, trunk, trunk_radii)
	var limbs := rng.randi_range(3, 5)
	var turn := rng.randf() * TAU
	for i in limbs:
		var az := turn + TAU * float(i) / limbs + rng.randf_range(-0.3, 0.3)
		var lean := deg_to_rad(rng.randf_range(22.0, 38.0))
		var dir := Vector3(sin(lean) * cos(az), cos(lean), sin(lean) * sin(az))
		_limb(rng, bark, leaves, fork_at, dir, height * rng.randf_range(0.26, 0.31), TRUNK_RADIUS * 0.6 * girth, 0, scale)
	# A leader up the middle fills the top of the crown.
	_limb(rng, bark, leaves, fork_at, Vector3(0.05, 1, 0.05).normalized(), height * 0.3, TRUNK_RADIUS * 0.5 * girth, 1, scale)

	var root := Node3D.new()
	root.name = "RainierCherry"
	var bark_mi := MeshInstance3D.new()
	bark_mi.name = "Bark"
	bark_mi.mesh = bark.commit()
	bark_mi.material_override = bark_material()
	root.add_child(bark_mi)
	var leaf_mi := MeshInstance3D.new()
	leaf_mi.name = "Leaves"
	leaf_mi.mesh = leaves.commit()
	leaf_mi.material_override = leaf_material()
	root.add_child(leaf_mi)
	var body := StaticBody3D.new()
	body.name = "Trunk"
	var shape := CylinderShape3D.new()
	shape.radius = TRUNK_RADIUS * girth
	shape.height = 2.0
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = 1.0
	body.add_child(cs)
	root.add_child(body)
	return root

## One limb from `start` along `dir`: forks until DEPTH, each fork turning up
## a little, and carries leaf clusters at its tip and middle.
static func _limb(rng: RandomNumberGenerator, bark: SurfaceTool, leaves: SurfaceTool, start: Vector3, dir: Vector3, length: float, radius: float, depth: int, scale: float) -> void:
	var pts: Array[Vector3] = []
	var radii: Array[float] = []
	var sag := 0.05 * depth
	for i in 4:
		var t := float(i) / 3.0
		pts.append(start + dir * length * t + Vector3.DOWN * length * sag * t * t)
		radii.append(lerpf(radius, radius * 0.65, t))
	Birch._tube(bark, pts, radii)
	var tip := pts[3]
	var tip_dir := (pts[3] - pts[2]).normalized()
	if depth >= DEPTH:
		Birch._cluster(rng, leaves, tip, rng.randf_range(0.9, 1.2) * scale, 3)
		Birch._cluster(rng, leaves, pts[1], rng.randf_range(0.7, 1.0) * scale, 2)
		return
	if depth >= 1:
		Birch._cluster(rng, leaves, pts[2], rng.randf_range(0.7, 1.0) * scale, 2)
	var forks := rng.randi_range(2, 3)
	var spin := rng.randf() * TAU
	for i in forks:
		var side := Birch._perpendicular(tip_dir).rotated(tip_dir, spin + TAU * float(i) / forks)
		var spread := deg_to_rad(rng.randf_range(25.0, 45.0))
		var child := (tip_dir * cos(spread) + side * sin(spread) + Vector3.UP * 0.2).normalized()
		_limb(rng, bark, leaves, tip, child, length * rng.randf_range(0.65, 0.8), radius * 0.6, depth + 1, scale)

static func bark_material() -> StandardMaterial3D:
	if _bark_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(bark_image())
		m.roughness = 0.6
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_bark_material = m
	return _bark_material

static func leaf_material() -> StandardMaterial3D:
	if _leaf_material == null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(leaf_image())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.4
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.6
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_leaf_material = m
	return _leaf_material

## Smooth, glossy red-brown cherry bark with pale horizontal lenticel bands
## running round the limb. Tiles.
static func bark_image() -> Image:
	var w := 64
	var h := 64
	var img := Image.create(w, h, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 205
	noise.frequency = 0.06
	var rng := RandomNumberGenerator.new()
	rng.seed = 2051
	for y in h:
		for x in w:
			var a := TAU * float(x) / w
			var v := noise.get_noise_3d(cos(a) * 6.0, sin(a) * 6.0, y * 0.4)
			var c := BARK_COLOR * (1.0 + 0.25 * v)
			c.a = 1.0
			img.set_pixel(x, y, c)
	# Lenticels: short pale dashes across the bark.
	for i in 40:
		var y0 := rng.randi_range(0, h - 1)
		var x0 := rng.randi_range(0, w - 1)
		for k in rng.randi_range(4, 10):
			img.set_pixel((x0 + k) % w, y0, Color(0.7, 0.58, 0.48))
	img.generate_mipmaps()
	return img

## Birch's broad-leaf cluster repainted cherry-leaf green, with pairs of
## yellow, red-blushed cherries on stalks among the leaves.
static func leaf_image() -> Image:
	var img := Birch.cluster_image()
	if img.has_mipmaps():
		img.clear_mipmaps()
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				var shade := clampf(c.get_luminance() / 0.55, 0.6, 1.4)
				img.set_pixel(x, y, Color(LEAF_COLOR.r * shade, LEAF_COLOR.g * shade, LEAF_COLOR.b * shade, c.a))
	var rng := RandomNumberGenerator.new()
	rng.seed = 2052
	var size := img.get_width()
	for i in 9:
		var stalk_top := Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.15, 0.6)) * size
		for k in 2:
			var centre := stalk_top + Vector2((k * 2 - 1) * rng.randf_range(3.0, 6.0), rng.randf_range(12.0, 18.0))
			for t in 12:
				var p := stalk_top.lerp(centre, t / 12.0)
				img.set_pixel(clampi(int(p.x), 0, size - 1), clampi(int(p.y), 0, size - 1), Color(0.35, 0.4, 0.15))
			var r := rng.randf_range(4.0, 5.5)
			for py in range(int(centre.y - r), int(centre.y + r) + 1):
				for px in range(int(centre.x - r), int(centre.x + r) + 1):
					if px < 0 or py < 0 or px >= size or py >= size:
						continue
					var d := Vector2(px, py) - centre
					if d.length() <= r:
						# Yellow, blushed red on the sunny upper side, a highlight.
						var blush := clampf(0.5 - d.y / r * 0.6 + d.x / r * 0.2, 0.0, 1.0)
						var col := CHERRY_YELLOW.lerp(CHERRY_BLUSH, blush)
						if (d - Vector2(-r * 0.35, -r * 0.35)).length() < r * 0.25:
							col = col.lightened(0.5)
						img.set_pixel(px, py, col)
	img.generate_mipmaps()
	return img
