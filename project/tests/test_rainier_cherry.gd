extends SceneTree
## Tests for the Rainier cherry south of the barn (D-205): where it stands,
## about 15 ft tall with a rounded crown, cherries in its leaves, the same
## tree every run, and a solid trunk. Run headless from project/:
##   godot --headless -s res://tests/test_rainier_cherry.gd

const Cherry := preload("res://scripts/rainier_cherry.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	var tree := Cherry.build(Cherry.SEED, Cherry.HEIGHT)
	var leaves := (tree.get_node("Leaves") as MeshInstance3D).mesh.get_aabb()
	var bark := (tree.get_node("Bark") as MeshInstance3D).mesh.get_aabb()
	_check(leaves.end.y > 4.0 and leaves.end.y < 5.8, "about 15 ft tall (%.1f m)" % leaves.end.y)
	var spread := maxf(leaves.size.x, leaves.size.z)
	_check(spread > 3.0 and spread < 6.0, "a rounded crown (%.1f m across)" % spread)
	_check(leaves.position.y > 1.0, "the crown starts above head height (%.1f m)" % leaves.position.y)
	_check(bark.size.y > 2.5, "limbs rise from the trunk (%.1f m)" % bark.size.y)
	_check(Cherry.build(Cherry.SEED, Cherry.HEIGHT).get_node("Bark").mesh.get_aabb().is_equal_approx(bark), "the same tree every run")
	var img := Cherry.leaf_image()
	var fruit := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.75 and c.r > c.g * 1.05 and c.b < 0.45:
				fruit += 1
	_check(fruit > 150, "yellow and red cherries among the leaves (%d px)" % fruit)
	tree.free()

	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await physics_frame
	var node := main.get_node("RainierCherry") as Node3D
	_check(Vector2(node.global_position.x, node.global_position.z).distance_to(Vector2(148.1, 61.1)) < 0.05, "stands at (148.1, 61.1)")
	var space := (main as Node3D).get_world_3d().direct_space_state
	var at := node.global_position
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3(-2, 1.0, 0), at + Vector3(2, 1.0, 0))
	var hit := space.intersect_ray(ray)
	_check(not hit.is_empty() and (hit.collider as Node).name == "Trunk", "its trunk blocks the way")
	print("rainier cherry: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)
