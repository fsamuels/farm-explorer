extends SceneTree
## Tests for the compass strip across the top of the screen (D-216). Run
## headless from project/:
##   godot --headless -s res://tests/test_compass_strip.gd

const Compass := preload("res://scripts/compass_strip.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	_test_math()
	await _test_scene()
	print("compass_strip: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

func _test_math() -> void:
	# World axes: -z north, +x east.
	_check(is_zero_approx(Compass.bearing_of(Vector3(0, 0, -1))), "facing -z is north")
	_check(is_equal_approx(Compass.bearing_of(Vector3(1, 0, 0)), 90.0), "facing +x is east")
	_check(is_equal_approx(Compass.bearing_of(Vector3(0, -0.5, 1)), 180.0), "facing +z is south, looking down or not")
	_check(is_equal_approx(Compass.bearing_of(Vector3(-1, 0, -1)), 315.0), "north-west is 315")
	_check(is_equal_approx(Compass.delta(350.0, 10.0), 20.0) and is_equal_approx(Compass.delta(10.0, 350.0), -20.0), "delta wraps through north")
	# Ticks: facing north, N sits in the middle and E/W are past the edges.
	var ticks := Compass.ticks(0.0, 150.0, 5.0)
	_check(ticks.size() == 31, "150 degrees of 5-degree ticks: %d" % ticks.size())
	var mid: Array = ticks.filter(func(t): return is_zero_approx(t[1]))
	_check(mid.size() == 1 and is_equal_approx(mid[0][0], 0.5), "north is in the middle facing north")
	var first: Array = ticks[0]
	_check(is_equal_approx(first[1], 285.0) and is_zero_approx(first[0]), "the left edge is 285 when facing north: %s" % [first])
	for t in ticks:
		_check(t[0] >= -0.001 and t[0] <= 1.001, "every tick is on the strip: %s" % [t])
	# Facing east, east is in the middle, north-east to the left and north off the strip.
	var east := Compass.ticks(90.0)
	var n: Array = east.filter(func(t): return is_zero_approx(t[1]))
	var ne: Array = east.filter(func(t): return is_equal_approx(t[1], 45.0))
	var e: Array = east.filter(func(t): return is_equal_approx(t[1], 90.0))
	_check(n.is_empty() and ne.size() == 1 and ne[0][0] < 0.5 and e.size() == 1 and is_equal_approx(e[0][0], 0.5), "facing east: NE to the left, E centred, N off the strip")
	_check(Compass.tick_label(0.0) == "N" and Compass.tick_label(225.0) == "SW" and Compass.tick_label(360.0) == "N", "compass points every 45")
	_check(Compass.tick_label(30.0) == "30" and Compass.tick_label(10.0) == "", "numbers every 15, nothing between")

func _test_scene() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var strip = main.get_node("CompassStrip")
	var cam := root.get_viewport().get_camera_3d()
	_check(cam != null and strip.visible, "the strip shows while walking")
	var want := Compass.bearing_of(-cam.global_basis.z)
	_check(absf(Compass.delta(strip.bearing, want)) < 0.5, "it reads the camera's facing: %s vs %s" % [strip.bearing, want])
	_check(strip._readout.text == "%d°" % (roundi(strip.bearing) % 360), "and writes the bearing under the mark: %s" % strip._readout.text)
	strip.set_bearing(-90.0)
	_check(is_equal_approx(strip.bearing, 270.0) and strip._readout.text == "270°", "bearings wrap to 0..360")
	# The full map pauses the game: the strip steps aside.
	paused = true
	await process_frame
	_check(not strip.visible, "hidden while paused (map, menus)")
	paused = false
	await process_frame
	_check(strip.visible, "back when the game runs")
	main.queue_free()
