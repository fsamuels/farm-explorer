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
	_check(Vector2(a.position.x, a.position.z).is_equal_approx(Vector2(-2.5, -41.5)), "the first bin is at -2.5, -41.5")
	_check(is_equal_approx(b.position.x, a.position.x) and b.position.z < a.position.z, "the second bin is just north of the first")
	_check(a.position.z - b.position.z < 3.0, "the second bin is close by (%.1f m)" % (a.position.z - b.position.z))
	# Facing: the front (local -Z) points to compass bearing 313.
	var front := -a.global_transform.basis.z
	var bearing := fposmod(rad_to_deg(atan2(front.x, -front.z)), 360.0)
	_check(absf(bearing - 313.0) < 0.5, "the bins face 313 degrees (%.1f)" % bearing)
	_check(is_equal_approx(a.rotation.y, b.rotation.y), "both bins face the same way")
	for bin in [a, b]:
		var box := _aabb(bin)
		_check(absf(box.size.y - FruitBins.POST_HEIGHT) < 0.02, "the tallest thing is the 5 ft post (%.3f m)" % box.size.y)
		# In the bin's own frame the bin is square and the post stands beside it.
		var local := _local_aabb(bin)
		_check(local.size.z >= FruitBins.BIN_SIDE - 0.01 and local.size.z < FruitBins.BIN_SIDE + 0.1, "the bin is square, %.2f m a side" % local.size.z)
		var bag_c := FruitBins.bag_center()
		_check(bag_c.x < 0.0 and bag_c.x - FruitBins.BAG_SIZE.x * 0.5 > -FruitBins.BIN_SIDE * 0.5, "the bag hangs inside the bin's far wall")
		_check(bag_c.x < FruitBins.post_position().x - FruitBins.BIN_SIDE * 0.5, "the bag is on the far side from the post")
		_check(bag_c.y + FruitBins.BAG_SIZE.y * 0.5 < FruitBins.POST_HEIGHT, "the bag hangs below the post's top")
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
