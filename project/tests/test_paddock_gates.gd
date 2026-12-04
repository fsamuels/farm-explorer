extends SceneTree
## Tests for the three gates in the paddocks' west fence (D-203). Run headless
## from project/:
##   godot --headless -s res://tests/test_paddock_gates.gd

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _end(main: Node, name: String, front: bool) -> Vector3:
	var path := main.get_node("BackFences/%s" % name) as Path3D
	var i := 0 if front else path.curve.point_count - 1
	return path.global_transform * path.curve.get_point_position(i)

func _latch(main: Node, name: String) -> Vector3:
	var gate := main.get_node("BackFences/%s" % name) as Node3D
	return gate.to_global(Vector3(gate.get("width"), 0.0, 0.0))

func _hinge(main: Node, name: String) -> Vector3:
	return (main.get_node("BackFences/%s" % name) as Node3D).global_position

func _near(a: Vector3, b: Vector3, what: String) -> void:
	_check(a.distance_to(b) < 0.05, "%s (%s vs %s)" % [what, a, b])

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await physics_frame

	_near(_hinge(main, "Paddocks_Gate_North"), Vector3(-18.0, 0.0, -51.5), "north gate hinge")
	_near(_latch(main, "Paddocks_Gate_North"), _end(main, "Paddocks_West", true), "north gate meets the fence")
	_near(_hinge(main, "Paddocks_Gate_Middle"), _end(main, "Paddocks_West", false), "middle gate hangs on the fence end")
	_near(_latch(main, "Paddocks_Gate_Middle"), _end(main, "Paddocks_West_B", true), "middle gate meets the fence")
	_near(_hinge(main, "Paddocks_Gate_South"), _end(main, "Paddocks_West_B", false), "south gate hangs on the fence end")
	_near(_latch(main, "Paddocks_Gate_South"), Vector3(-31.3, 0.0, 1.2), "south gate reaches the old fence end")

	print("paddock_gates: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)
