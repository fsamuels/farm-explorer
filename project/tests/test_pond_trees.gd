extends SceneTree
## Tests for the trees round the pond (D-203, D-204): a dozen big willows, a
## crowded wall and clumps of single-stalk willows, Russian olives, one of each odd one out, every tree on the bank (not in deep water
## or the ditch) and clear of fences and buildings, sizes from the crowns, the
## upright Pacific willow form, and solid trunks. Run headless from project/:
##   godot --headless -s res://tests/test_pond_trees.gd

const PondTrees := preload("res://scripts/pond_trees.gd")
const Willow := preload("res://scripts/willow.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")
const WaterMath := preload("res://scripts/water_math.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _spots() -> Array:
	var out := []
	for w in PondTrees.WILLOWS:
		out.append(["willow", Vector2(w.x, w.y)])
	for o in PondTrees.OLIVES:
		out.append(["olive", Vector2(o.x, o.y)])
	for o in PondTrees.OTHERS:
		out.append([o[0], o[1]])
	return out

func _run() -> void:
	var big := PondTrees.WILLOWS.size() + 1  # and the dark willow
	_check(big >= 8 and big <= 12, "a dozen or fewer big willows (%d)" % big)
	_check(PondTrees.OLIVES.size() >= 15, "olives on the east arm and south belt (%d)" % PondTrees.OLIVES.size())
	var kinds := {}
	for o in PondTrees.OTHERS:
		kinds[o[0]] = true
	for k in ["Conifer", "FallTree", "Snag", "DeadShrub", "DarkWillow"]:
		_check(kinds.has(k), "a %s among the odd ones out" % k)

	var spots := _spots()
	var full := WaterMath.POND_SPILL_LEVEL
	for i in spots.size():
		var p: Vector2 = spots[i][1]
		var ground := TerrainMath.height_at(p.x, p.y)
		_check(ground >= -PondTrees.MAX_FLOOD - 0.1, "%s at %s stands no more than %.2f m under a full pond (ground %.2f)" % [spots[i][0], p, PondTrees.MAX_FLOOD + full, ground])
		_check(TerrainMath.ditch_distance(p.x, p.y) > 2.0, "%s at %s is out of the ditch" % [spots[i][0], p])
		_check(TerrainMath.pond_sdf(p.x, p.y) < 40.0, "%s at %s is by the pond" % [spots[i][0], p])
		for j in i:
			_check(p.distance_to(spots[j][1]) > 2.0, "%s at %s is not on top of %s at %s" % [spots[i][0], p, spots[j][0], spots[j][1]])
	# The tall row at x 0 is the tallest; small crowns make small trees.
	_check(is_equal_approx(PondTrees.willow_height(6.0), 18.0), "a 12 m crown is an 18 m willow")
	_check(PondTrees.willow_height(2.0) < 8.0, "a small crown is a small willow")
	_check(PondTrees.olive_height(5.0) <= 7.6 and PondTrees.olive_height(2.0) >= 4.5, "olives stay 15 to 25 ft")

	# Pacific form: bushier than the back-yard willow from the same seed, with a
	# broad crown that starts low, and about as tall.
	var weepy := (Willow.build(5, 14.0).get_node("Leaves") as MeshInstance3D).mesh.get_aabb()
	var upright := (Willow.build(5, 14.0, PondTrees.DROOP).get_node("Leaves") as MeshInstance3D).mesh.get_aabb()
	var weepy_spread := maxf(weepy.size.x, weepy.size.z) / weepy.end.y
	var upright_spread := maxf(upright.size.x, upright.size.z) / upright.end.y
	_check(upright_spread > weepy_spread, "the upright willow's crown is broader for its height (%.2f vs %.2f)" % [upright_spread, weepy_spread])
	_check(upright.end.y > weepy.end.y * 0.8, "the upright willow is about as tall (%.1f vs %.1f m)" % [upright.end.y, weepy.end.y])
	_check(upright.position.y > 0.5, "its leaves stay off the ground (%.1f m)" % upright.position.y)
	var conifer := PondTrees.conifer(1, 10.0)
	var needles := (conifer.get_node("Leaves") as MeshInstance3D).mesh.get_aabb()
	_check(needles.end.y > 8.0 and needles.end.y < 12.0, "the conifer is about 10 m (%.1f)" % needles.end.y)
	_check(needles.size.x < needles.size.y, "the conifer is taller than wide")
	conifer.free()
	var fall := PondTrees.build_other("FallTree", 3, 11.0)
	var fall_tex := ((fall.get_node("Leaves") as MeshInstance3D).material_override as StandardMaterial3D).albedo_texture.get_image()
	var orange := 0
	for y in range(0, fall_tex.get_height(), 4):
		for x in range(0, fall_tex.get_width(), 4):
			var c := fall_tex.get_pixel(x, y)
			if c.a > 0.5 and c.r > c.g and c.g > c.b:
				orange += 1
	_check(orange > 20, "the fall tree's leaves are orange (%d)" % orange)
	fall.free()
	var snag := PondTrees.build_other("Snag", 4, 9.0)
	_check(snag.get_node_or_null("Leaves") == null and snag.get_node_or_null("Bark") != null, "the snag is bare")
	snag.free()

	# The single-stalk willows (D-204), without the scene's fences here.
	var stalks := PondTrees.stalk_spots()
	_check(stalks.size() > 500, "a crowded wall of single-stalk willows (%d)" % stalks.size())
	_check(stalks == PondTrees.stalk_spots(), "the same stalks every run")
	var trunks: Array[Vector2] = []
	for s in spots:
		trunks.append(s[1])
	var nearest_sum := 0.0
	var in_clumps := 0
	var west := 0
	var south := 0
	var open_north := 0
	for p in stalks:
		var ground := TerrainMath.height_at(p.x, p.y)
		_check(ground >= -PondTrees.MAX_FLOOD - 0.1, "stalk at %s is on the bank (ground %.2f)" % [p, ground])
		_check(TerrainMath.ditch_distance(p.x, p.y) >= 2.0, "stalk at %s is out of the ditch" % p)
		for k in PondTrees.KEEP_CLEAR:
			_check(p.distance_to(Vector2(k.x, k.y)) >= k.z, "stalk at %s keeps clear of %s" % [p, Vector2(k.x, k.y)])
		for t in trunks:
			_check(p.distance_to(t) >= PondTrees.TRUNK_CLEAR, "stalk at %s is clear of the trunk at %s" % [p, t])
		if PondTrees.in_clump(p):
			in_clumps += 1
		else:
			var sdf := TerrainMath.pond_sdf(p.x, p.y)
			_check(sdf <= PondTrees.WALL_INNER_SDF + PondTrees.WALL_MAX + 0.01, "wall stalk at %s is within the wall's depth (%.1f)" % [p, sdf])
			if p.x < PondTrees.WALL_WEST_X:
				west += 1
			elif p.x <= PondTrees.WALL_EAST_X:
				south += 1
				if PondTrees.shore_facing(p).y < 0.0:
					open_north += 1
	# Crowded: each stalk's nearest neighbour, on average, is close.
	var sample := 0
	for i in range(0, stalks.size(), 7):
		var best := INF
		for j in stalks.size():
			if j != i:
				best = minf(best, stalks[i].distance_to(stalks[j]))
		_check(best >= PondTrees.STALK_SPACING - 0.001, "stalks %d are at least the spacing apart (%.2f)" % [i, best])
		nearest_sum += best
		sample += 1
	_check(nearest_sum / sample < 1.6, "the wall is crowded (%.2f m to the nearest, on average)" % (nearest_sum / sample))
	_check(in_clumps > 100, "clumps on the other willow crowns (%d)" % in_clumps)
	_check(west > 100 and south > 100, "a wall round the west lobe (%d) and along the south banks (%d)" % [west, south])
	_check(open_north < 10, "the north-facing banks of the east lobe and arm stay open (%d)" % open_north)
	var meshes := Willow.stalk_meshes(9, 10.0)
	var stalk_leaves := meshes[1].get_aabb()
	_check(stalk_leaves.end.y > 8.5 and stalk_leaves.end.y < 12.0, "a 10 m stalk reaches %.1f m" % stalk_leaves.end.y)
	_check(maxf(stalk_leaves.size.x, stalk_leaves.size.z) < 5.0, "a stalk's crown is narrow (%.1f m)" % maxf(stalk_leaves.size.x, stalk_leaves.size.z))
	_check(stalk_leaves.position.y < 4.0, "its leaves come down its stem (%.1f m)" % stalk_leaves.position.y)

	# The barn in sight from the House (D-207): nothing in the clearing, and no
	# pond tree within 3 m of the line from the House to the Front Barn.
	var house := Vector2(61.77, -31.3)
	var barn := Vector2(143.5, 46.5)
	var all_spots: Array[Vector2] = []
	for s in spots:
		all_spots.append(s[1])
	all_spots.append_array(Array(stalks))
	for p in all_spots:
		_check(not PondTrees.in_clearing(p), "nothing grows in the clearing (%s)" % p)
		_check(p.x <= PondTrees.EAST_EDGE_X, "%s stands back from the east driveway" % p)
		_check(_seg_dist(p, house, barn) > 3.0, "%s is clear of the line from the House to the barn" % p)

	# Where the pond is narrow (D-210) the stalks keep to the banks, not the middle of the water.
	var narrow := 0
	for p in Array(stalks):
		var hw := PondTrees.local_halfwidth(p)
		if hw < 4.0 and not PondTrees.in_clump(p):
			narrow += 1
			_check(TerrainMath.pond_sdf(p.x, p.y) >= -PondTrees.WALL_NARROW_SHARE * hw - 0.01, "stalk %s is out of the middle of the narrow channel" % p)
	_check(narrow > 20, "the narrow channel's banks still have stalks: %s" % narrow)

	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await physics_frame
	var stand := main.get_node("PondTrees") as Node3D
	_check(stand.get_child_count() == spots.size() + 1, "a tree at every spot, and the stalks (%d of %d)" % [stand.get_child_count(), spots.size() + 1])
	var drawn := 0
	for mmi in stand.get_node("Stalks").get_children():
		drawn += (mmi as MultiMeshInstance3D).multimesh.instance_count
	_check(drawn == (main.get_node("PondTrees").stalk_spots(main.get_node("PondTrees")._scene_fences(), main.get_node("PondTrees")._scene_boxes()) as PackedVector2Array).size() * 2, "every stalk drawn, bark and leaves (%d)" % drawn)
	var tallest := 0.0
	for c in stand.get_children():
		if c.name == "Stalks":
			continue
		var leaves := c.get_node_or_null("Leaves") as MeshInstance3D
		if leaves != null:
			tallest = maxf(tallest, leaves.mesh.get_aabb().end.y * leaves.scale.y)
	_check(tallest > 15.0 and tallest < 24.0, "the big willows are about 18 m (%.1f)" % tallest)
	# Clear of every fence and building.
	var segs: Array = []
	for group_name in ["BackFences", "PastureFences", "TrackTeamFences"]:
		var group := main.get_node_or_null(group_name)
		if group == null:
			continue
		for path in group.get_children():
			if path is Path3D:
				var pts: Array[Vector2] = []
				for k in path.curve.point_count:
					var w: Vector3 = path.global_transform * path.curve.get_point_position(k)
					pts.append(Vector2(w.x, w.z))
				for k in pts.size() - 1:
					segs.append([pts[k], pts[k + 1], path.name])
	for s in spots:
		var p: Vector2 = s[1]
		for seg in segs:
			_check(_seg_dist(p, seg[0], seg[1]) > 1.2, "%s at %s is clear of fence %s" % [s[0], p, seg[2]])
		for b in main.get_node("Buildings").get_children():
			if b is Node3D and b.get_child_count() > 0 and b.get_node_or_null("CollisionShape3D") != null:
				var local := (b as Node3D).to_local(Vector3(p.x, b.global_position.y, p.y))
				_check(absf(local.x) > 0.7 or absf(local.z) > 0.7, "%s at %s is outside building %s" % [s[0], p, b.name])
	var pt := main.get_node("PondTrees")
	for p in pt.stalk_spots(pt._scene_fences(), pt._scene_boxes()):
		for seg in segs:
			_check(_seg_dist(p, seg[0], seg[1]) >= PondTrees.FENCE_CLEAR - 0.01, "stalk at %s is clear of fence %s" % [p, seg[2]])
	# A trunk stops a person.
	var space := (main as Node3D).get_world_3d().direct_space_state
	var first := stand.get_child(0) as Node3D
	var ray := PhysicsRayQueryParameters3D.create(first.global_position + Vector3(-3, 1.0, 0), first.global_position + Vector3(3, 1.0, 0))
	var hit := space.intersect_ray(ray)
	_check(not hit.is_empty() and (hit.collider as Node).name == "Trunk", "a willow trunk blocks the way")
	print("pond trees: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)
