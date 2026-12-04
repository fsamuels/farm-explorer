extends SceneTree
## Tests for the three gates in the paddocks' west fence (D-206). Run headless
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

## Sweeps the panel from closed to `angle` and checks it crosses no fence wire.
func _check_swing(main: Node, gate: Node3D, angle: float) -> void:
	var width: float = gate.get("width")
	for step in range(1, 91):
		var turn := Basis(Vector3.UP, angle * step / 90.0)
		var a := _flat(gate.to_global(turn * Vector3(0.1, 0.0, 0.0)))
		var b := _flat(gate.to_global(turn * Vector3(width - 0.06, 0.0, 0.0)))
		for path in main.find_children("*", "Path3D", true, false):
			if not path.get_parent().name.ends_with("Fences"):
				continue
			for i in path.curve.point_count - 1:
				var c := _flat(path.to_global(path.curve.get_point_position(i)))
				var d := _flat(path.to_global(path.curve.get_point_position(i + 1)))
				if Geometry2D.segment_intersects_segment(a, b, c, d) != null:
					_check(false, "%s swings through %s at %.0f degrees" % [gate.name, path.name, rad_to_deg(angle) * step / 90.0])
					return

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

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

	# Neither of the two tighter gates swings through a neighbouring fence.
	for name in ["Paddocks_Gate_North", "Paddocks_Gate_Middle"]:
		var gate := main.get_node("BackFences/%s" % name) as Node3D
		var plus_z: float = gate.get("open_angle_plus_z_deg")
		var open: float = gate.get("open_angle_deg")
		for swing in [open, -(plus_z if plus_z >= 0.0 else open)]:
			_check_swing(main, gate, deg_to_rad(swing))

	print("paddock_gates: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)
