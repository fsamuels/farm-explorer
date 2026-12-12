extends SceneTree
## Tests for the lights that come on at night (D-215): glowing windows and the
## lamps by the doors. Run headless from project/:
##   godot --headless -s res://tests/test_night_lights.gd

const NightLights := preload("res://scripts/night_lights.gd")
const PorchLamp := preload("res://scripts/porch_lamp.gd")
const BuildingShell := preload("res://scripts/building_shell.gd")
const TimeOfDay := preload("res://scripts/time_of_day.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	_test_demand()
	_test_lamp_spot()
	await _test_scene()
	print("night_lights: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

func _test_demand() -> void:
	# Off by day, sunset, sunrise and dawn; on at dusk and night, moon or not.
	for preset in ["day", "sunset", "sunrise", "dawn"]:
		var e: float = TimeOfDay.PRESETS[preset].sun_energy
		_check(is_zero_approx(NightLights.demand(e)), "lights off at %s (sun %s)" % [preset, e])
	for preset in ["dusk", "night"]:
		var e: float = TimeOfDay.PRESETS[preset].sun_energy
		_check(is_equal_approx(NightLights.demand(e), 1.0), "lights on at %s (sun %s)" % [preset, e])
	_check(is_equal_approx(NightLights.demand(0.0), 1.0), "on with the moon down")
	# By day under weather (sun 1.0 dimmed by cloud, see TimeOfDay.overcast_preset).
	var day_under := func(overcast: float) -> float: return NightLights.demand(1.0 * (1.0 - 0.75 * overcast))
	_check(is_zero_approx(day_under.call(0.55)) and is_zero_approx(day_under.call(0.5)) and is_zero_approx(day_under.call(0.2)), "off by day in drizzle, fog or light cloud")
	_check(is_equal_approx(day_under.call(1.0), 1.0) and day_under.call(0.9) > 0.99, "on by day in rain, storms and heavy snow")
	var mid := NightLights.demand((NightLights.OFF_ABOVE + NightLights.ON_BELOW) / 2.0)
	_check(mid > 0.4 and mid < 0.6, "half on half way: %s" % mid)
	_check(is_zero_approx(NightLights.window_glow(0.0)) and NightLights.window_glow(1.0) > 1.0, "windows glow only at night")

func _test_lamp_spot() -> void:
	# A sconce sits beside its door at hand height; a barn light over the door.
	var s := BuildingShell.lamp_spot("east", 1.0, 0.9, 2.1, "sconce", 5.0)
	var pos: Vector3 = s[0]
	_check(is_equal_approx(pos.x, 5.0) and is_equal_approx(absf(pos.z - 1.0), 0.45 + BuildingShell.SCONCE_GAP), "sconce beside an east door: %s" % pos)
	_check(is_equal_approx(pos.y, BuildingShell.SCONCE_Y), "sconce at hand height")
	# A window (or another door) right where the sconce would go moves it past.
	var side := [{c = 1.0 + 0.45 + BuildingShell.SCONCE_GAP, w = 0.3, y0 = 0.1, y1 = 2.1}]
	var stepped: Vector3 = BuildingShell.lamp_spot("east", 1.0, 0.9, 2.1, "sconce", 5.0, side)[0]
	var sl: Dictionary = side[0]
	_check(absf(stepped.z - sl.c) >= sl.w / 2.0 + 0.1, "the sconce steps past a sidelight: %s" % stepped)
	var high := [{c = 1.0 + 0.45 + BuildingShell.SCONCE_GAP, w = 0.3, y0 = 2.5, y1 = 3.0}]
	_check(BuildingShell.lamp_spot("east", 1.0, 0.9, 2.1, "sconce", 5.0, high)[0].is_equal_approx(pos), "but not past a window well above it")
	var b := BuildingShell.lamp_spot("south", -2.0, 3.0, 3.2, "barn", 4.0)
	_check((b[0] as Vector3).is_equal_approx(Vector3(-2.0, 3.2 + BuildingShell.BARN_LAMP_ABOVE, 4.0)), "barn light over a south door: %s" % b[0])
	# Each lamp's -Z points out of its wall.
	for wall in BuildingShell.WALLS:
		var yaw: float = BuildingShell.lamp_spot(wall, 0.0, 1.0, 2.0, "sconce", 3.0)[1]
		var facing := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3.FORWARD
		_check(facing.is_equal_approx(BuildingShell.WALLS[wall].out), "the %s lamp faces out: %s" % [wall, facing])

## No light here casts shadows, so a lamp's cone must miss every point inside
## its building (walls WALL_T thick, from the floor to the wall top), or it
## would light the rooms through the wall. Checked on a 0.2 m grid of points
## within the light's range.
func _cone_misses_inside(shell: Node3D, light: SpotLight3D, wall_top: float) -> bool:
	var half_w: float = shell.get("width") / 2.0 - BuildingShell.WALL_T
	var half_d: float = shell.get("depth") / 2.0 - BuildingShell.WALL_T
	var axis := -light.global_basis.z.normalized()
	var limit := cos(deg_to_rad(light.spot_angle))
	var here := shell.to_local(light.global_position)
	var r := light.spot_range
	var x := maxf(-half_w, here.x - r)
	while x <= minf(half_w, here.x + r):
		var z := maxf(-half_d, here.z - r)
		while z <= minf(half_d, here.z + r):
			var y := 0.0
			while y <= wall_top:
				var to := shell.to_global(Vector3(x, y, z)) - light.global_position
				if to.length() < r and to.normalized().dot(axis) > limit:
					push_error("lit inside at %s" % Vector3(x, y, z))
					return false
				y += 0.2
			z += 0.2
		x += 0.2
	return true

func _test_scene() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var tod = main.get_node("TimeOfDay")
	var nl = main.get_node("NightLights")
	tod.set_moon_full(true)
	var lamps: Array = []
	for n in get_nodes_in_group("night_lit"):
		if n is PorchLamp:
			lamps.append(n)
	# Two by the House, one by the Wing, two over the garage, two at Sally's,
	# two over the Back Barn's doors and three at the Shop.
	_check(lamps.size() == 12, "twelve door lamps: %d" % lamps.size())
	# Each lamp is on the outside of its building, beside or over a door, and
	# below the eaves (the wall top).
	for lamp: Node3D in lamps:
		var shell := lamp.get_parent() as Node3D
		var p := shell.to_local(lamp.global_position)
		var half_w: float = shell.get("width") / 2.0
		var half_d: float = shell.get("depth") / 2.0
		var outside := absf(p.x) >= half_w - 0.01 or absf(p.z) >= half_d - 0.01
		_check(outside, "%s/%s is on the outside of the wall: %s" % [shell.name, lamp.name, p])
		var wall_top: float = shell.get("wall_height") if shell.get("wall_height") else shell.get("height")
		_check(p.y > 1.5 and p.y < wall_top + 0.01, "%s/%s is between hand height and the wall top %.2f: %.2f" % [shell.name, lamp.name, wall_top, p.y])
		_check(_cone_misses_inside(shell, lamp.get_node("Light") as SpotLight3D, wall_top), "%s/%s's light cone stays out of the building" % [shell.name, lamp.name])
	# The House's front-door lantern is clear of the door's sidelights (the windows beside it).
	var front: Node3D = null
	for lamp: Node3D in lamps:
		if lamp.get_parent().name == "HouseShell" and lamp.get_parent().to_local(lamp.global_position).x > 0.0:
			front = lamp
	var house_shell = main.get_node("Buildings/HouseShell")
	var fz: float = house_shell.to_local(front.global_position).z
	for win: Dictionary in house_shell.windows:
		if win.wall == "east" and float(win.y0) < 2.0:
			_check(absf(fz - float(win.along)) >= float(win.width) / 2.0 + 0.1, "the front lantern is off the east window at %s: %s" % [win.along, fz])
	# Day: everything off.
	tod.set_clock_running(false)
	tod.set_preset("day", true)
	nl.snap()
	_check(is_zero_approx(nl.level), "off by day")
	for lamp in lamps:
		_check(not lamp.get_node("Light").visible, "%s is dark by day" % lamp.name)
	var house = main.get_node("Buildings/HouseShell")
	_check(house.is_in_group("night_lit") and not house._window_glass.is_empty(), "the House's windows are night-lit")
	_check(is_zero_approx(house._window_glass[0].emission_energy_multiplier), "no window glow by day")
	# Night: on, after a fade rather than at once.
	tod.set_preset("night", true)
	_check(is_equal_approx(nl.target, 1.0) and nl.level < 0.01, "night turns the target on but the lights fade")
	for i in 120:
		await process_frame
	_check(nl.level > 0.0, "the lights fade on")
	nl.snap()
	for lamp in lamps:
		var light := lamp.get_node("Light") as SpotLight3D
		_check(light.visible and light.light_energy > 0.9, "%s shines at night: %s" % [lamp.name, light.light_energy])
	_check(house._window_glass[0].emission_energy_multiplier > 1.0, "the House's windows glow at night")
	var shop = main.get_node("Buildings/ShopShell")
	_check(shop._glass_material.emission_energy_multiplier > 1.0, "the Shop's windows glow at night")
	# The sky menu pauses the game: the lights still fade while it is open.
	tod.set_preset("day", true)
	nl.snap()
	paused = true
	tod.set_preset("night", true)
	for i in 30:
		await process_frame
	_check(nl.level > 0.0, "the lights fade on while the game is paused")
	paused = false
	# Weather: a storm by day darkens the scene enough to turn them on, like headlights.
	tod.set_preset("day", true)
	tod.set_overcast(1.0)
	nl.snap()
	_check(nl.level > 0.5, "a dark storm turns the lights on: %s" % nl.level)
	tod.set_overcast(0.0)
	nl.snap()
	_check(is_zero_approx(nl.level), "and the sun turns them off")
	main.queue_free()
