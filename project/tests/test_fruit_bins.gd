extends SceneTree
## Tests for the fruit picking bins (D-212). Run headless from project/:
##   godot --headless -s res://tests/test_fruit_bins.gd

const FruitBins := preload("res://scripts/fruit_bins.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	var bins := main.get_node("FruitBins") as Node3D
	_check(bins != null and bins.is_in_group("fruit_bins"), "the fruit bins are in the scene")
	_check(bins.get_child_count() == 2, "there are two bins")
	var a := bins.get_child(0) as Node3D
	var b := bins.get_child(1) as Node3D
	# Fitted to the drone photo's bin footprints (D-213).
	_check(Vector2(a.position.x, a.position.z).distance_to(Vector2(-2.30, -41.30)) < 0.05, "the first bin is on its footprint at -2.30, -41.30")
	_check(Vector2(b.position.x, b.position.z).distance_to(Vector2(-0.96, -46.17)) < 0.05, "the second bin is on its footprint at -0.96, -46.17")
	_check(b.position.z < a.position.z, "the second bin is north of the first")
	_check(FruitBins.BIN_SIDE > 1.04 and FruitBins.BIN_SIDE < 1.15, "the bins are the photo's size (%.2f m)" % FruitBins.BIN_SIDE)
	# Facing: the far wall (local -Z) points to each bin's fitted bearing.
	for pair in [[a, 296.5], [b, 259.5]]:
		var front := -(pair[0] as Node3D).global_transform.basis.z
		var bearing := fposmod(rad_to_deg(atan2(front.x, -front.z)), 360.0)
		_check(absf(bearing - pair[1]) < 0.5, "%s faces %.1f degrees (%.1f)" % [pair[0].name, pair[1], bearing])
	# The bag leans about 45 degrees, its top against the post's top and its
	# bottom over the bin, strapped to the far inside wall.
	var axis := FruitBins.bag_axis()
	var lean := rad_to_deg(acos(axis.dot(Vector3.UP)))
	_check(absf(lean - 45.0) < 5.0, "the bag leans about 45 degrees (%.1f)" % lean)
	_check(axis.z > 0.0, "the bag leans toward the post")
	var top := FruitBins.bag_top()
	var post := FruitBins.post_position()
	_check(absf(top.y - FruitBins.POST_HEIGHT) < 0.15, "the bag's top is at the post's top (%.2f m)" % top.y)
	var back := top.z + FruitBins.BAG_SIZE.z * 0.5 / cos(deg_to_rad(FruitBins.BAG_LEAN))
	_check(absf(back - (post.z - FruitBins.POST_SIDE * 0.5)) < 0.01, "the bag's back rests on the post")
	var bottom := FruitBins.bag_bottom()
	var half := FruitBins.BIN_SIDE * 0.5
	_check(absf(bottom.z) < half and bottom.y > FruitBins.SKID, "the bag's bottom is over the bin (%.2f, %.2f)" % [bottom.z, bottom.y])
	var anchor := FruitBins.strap_anchor()
	_check(anchor.z < 0.0 and absf(anchor.z + half - FruitBins.WALL) < 0.001, "the strap ties to the far inside wall")
	_check(post.z > half, "the post stands outside the back wall")
	for bin in [a, b]:
		var box := _aabb(bin)
		_check(box.end.y - bin.position.y < FruitBins.POST_HEIGHT + 0.12, "nothing stands much above the 5 ft post (%.3f m)" % (box.end.y - bin.position.y))
		var local := _local_aabb(bin)
		_check(local.size.x >= FruitBins.BIN_SIDE - 0.01 and local.size.x < FruitBins.BIN_SIDE + 0.1, "the bin is square, %.2f m a side" % local.size.x)
		_check(bin.get_node_or_null("HayBag") != null, "the bin has its hay bag")
		_check(bin.get_child_count() > 10, "the bin has its parts")
		var ground := FruitBins.ground_under(Vector2(bin.position.x, bin.position.z), bin.rotation.y)
		_check(is_equal_approx(bin.position.y, ground), "the bin sits on the ground")
		for corner in FruitBins.footprint(Vector2(bin.position.x, bin.position.z), bin.rotation.y):
			_check(bin.position.y <= FruitBins.ground_height(corner) + 0.001, "no corner of the bin floats above the ground")
	# They don't overlap: no corner of either bin (or its post) comes within
	# 0.25 m of the other bin's square, in that bin's own frame.
	for pair in [[a, b], [b, a]]:
		var me: Node3D = pair[0]
		var other: Node3D = pair[1]
		var points: Array[Vector3] = [me.to_global(FruitBins.post_position())]
		for c in FruitBins.footprint(Vector2(me.position.x, me.position.z), me.rotation.y):
			points.append(Vector3(c.x, me.position.y, c.y))
		for p in points:
			var l := other.to_local(p)
			var reach := maxf(absf(l.x), absf(l.z))
			_check(reach > FruitBins.BIN_SIDE * 0.5 + 0.25, "%s's corners and post keep clear of %s (%.2f m from its centre)" % [me.name, other.name, reach])
	_check(FruitBins.BALE_POUNDS == 90.0, "the bale is 90 lb")
	print("fruit bins: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)

## Bounding box of every mesh under `node`, in world space.
func _aabb(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var box := mi.global_transform * mi.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out

## Bounding box of the meshes in the bin's own frame.
func _local_aabb(node: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var box := mi.transform * mi.mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out
