extends SceneTree
## Tests for the pond fountain (D-202): scripts/fountain_math.gd (pure) and the
## Fountain node in main.tscn (scripts/fountain.gd). Run headless from project/:
##   godot --headless -s res://tests/test_fountain.gd

const FountainMath := preload("res://scripts/fountain_math.gd")
const TerrainMath := preload("res://scripts/terrain_math.gd")
const WaterData := preload("res://scripts/water_data.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	_test_jets()
	_test_lights()
	await _test_scene()
	print("fountain: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

func _test_jets() -> void:
	for key in FountainMath.pattern_keys():
		for t in [0.0, 3.3, 7.1, 12.0, 19.9, 23.9]:
			var jets := FountainMath.jets(key, t)
			_check(jets.size() == FountainMath.JET_COUNT, "%s gives every jet" % key)
			var any := false
			for j in jets:
				_check(j[0] >= 0.0 and j[0] <= 7.5, "%s at %s: a jet climbs 0 to 7.5 m: %s" % [key, t, j[0]])
				_check(j[1] >= 0.0 and j[1] < 1.2, "%s at %s: a jet leans less than 70 degrees: %s" % [key, t, j[1]])
				any = any or j[0] > 0.5
			_check(any, "%s at %s sprays something" % [key, t])
			# Nothing lands on the bank: the fountain sits 11 m or more from it.
			for i in range(1, jets.size()):
				_check(FountainMath.reach(jets[i][0], jets[i][1]) < 9.0, "%s at %s: jet %d lands in the pond" % [key, t, i])
	# The geyser is one tall jet; the others are the ring.
	var geyser := FountainMath.jets("geyser", 1.0)
	_check(geyser[0][0] > 5.0 and geyser[1][0] == 0.0, "the geyser is one tall centre jet")
	var crown := FountainMath.jets("crown", 1.0)
	_check(crown[1][1] > 0.1, "the crown's ring leans outward")
	# The dance changes over time; the steady patterns don't move their ring.
	_check(FountainMath.jets("dance", 1.0) != FountainMath.jets("dance", 8.0), "the dance moves")
	_check(FountainMath.jets("crown", 1.0)[1] == FountainMath.jets("crown", 9.0)[1], "the crown holds still")
	# Physics: a jet launched at the launch speed climbs the height asked for.
	var v := FountainMath.launch_speed(4.0, 0.3)
	var vy := v * cos(0.3)
	_check(absf(vy * vy / (2.0 * FountainMath.GRAVITY) - 4.0) < 0.01, "launch speed reaches the height")
	_check(FountainMath.launch_speed(0.0, 0.0) == 0.0 and FountainMath.reach(0.0, 0.5) == 0.0, "an off jet goes nowhere")
	_check(absf(FountainMath.flight_seconds(FountainMath.GRAVITY / 2.0) - 2.0) < 0.001, "flight time up and down")
	_check(FountainMath.jet_direction(0.0, 0.0).is_equal_approx(Vector3.UP), "untilted is straight up")
	_check(FountainMath.jet_direction(0.0, 0.5).x > 0.0, "a tilted jet leans away from the centre")

func _test_lights() -> void:
	_check(FountainMath.lights_lit("auto", 21.0) and FountainMath.lights_lit("auto", 2.0), "auto lights are on at night")
	_check(not FountainMath.lights_lit("auto", 13.0) and not FountainMath.lights_lit("auto", 7.0), "auto lights are off by day")
	_check(FountainMath.lights_lit("on", 13.0) and not FountainMath.lights_lit("off", 23.0), "on is on, off is off")
	_check(not FountainMath.can_run(0.0) and not FountainMath.can_run(0.5) and FountainMath.can_run(1.0), "the pump needs water")
	var heights := []
	for i in FountainMath.RING_JETS:
		heights.append(2.0)
	for color_key in FountainMath.color_keys():
		for pattern_key in FountainMath.light_pattern_keys():
			for t in [0.0, 1.1, 5.0]:
				var lamps := FountainMath.lamp_colors(color_key, pattern_key, t, heights, 1.0)
				_check(lamps.size() == FountainMath.RING_JETS, "%s %s gives every lamp" % [color_key, pattern_key])
				for c in lamps:
					_check(c.r >= 0.0 and c.r <= 1.0001 and c.g <= 1.0001 and c.b <= 1.0001, "%s %s lamp in range" % [color_key, pattern_key])
	# Brightness scales, the colour is the one picked, rainbow differs round the ring.
	var dim := FountainMath.lamp_colors("blue", "steady", 0.0, heights, 0.35)
	var bright := FountainMath.lamp_colors("blue", "steady", 0.0, heights, 1.0)
	_check(absf(dim[0].b - bright[0].b * 0.35) < 0.001, "brightness scales the lamps")
	_check(bright[0].b > bright[0].r and bright[0].b > bright[0].g, "blue is blue")
	var rainbow := FountainMath.lamp_colors("rainbow", "steady", 0.0, heights, 1.0)
	_check(not rainbow[0].is_equal_approx(rainbow[4]), "rainbow lamps differ round the ring")
	# Patterns move over time; steady doesn't.
	var a := FountainMath.lamp_colors("white", "pulse", 0.0, heights, 1.0)
	var b := FountainMath.lamp_colors("white", "pulse", 1.5, heights, 1.0)
	_check(not a[0].is_equal_approx(b[0]), "pulse changes")
	var chase := FountainMath.lamp_colors("white", "chase", 0.3, heights, 1.0)
	_check(not chase[0].is_equal_approx(chase[4]), "chase lights one side of the ring")
	_check(not FountainMath.lamp_colors("red", "wheel", 0.0, heights, 1.0)[0].is_equal_approx(FountainMath.lamp_colors("red", "wheel", 4.0, heights, 1.0)[0]), "the colour wheel turns")
	var low := []
	for i in FountainMath.RING_JETS:
		low.append(4.0 if i == 0 else 0.0)
	var follow := FountainMath.lamp_colors("white", "follow", 0.0, low, 1.0)
	_check(follow[0].r > follow[1].r, "follow is brighter where the water is higher")
	_check(FountainMath.average([Color(1, 0, 0), Color(0, 0, 1)]).is_equal_approx(Color(0.5, 0, 0.5)), "average colour")

func _test_scene() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await process_frame
	var fountain := main.get_node_or_null("Fountain")
	if fountain == null or not fountain.has_method("status_text"):
		_check(false, "fountain.gd compiled and is attached to Fountain")
		return
	var water := main.get_node("Water")
	var tod := main.get_node("TimeOfDay")
	# In the pond, off the inlet pipe, well clear of the bank.
	var spot: Vector2 = fountain.spot
	_check(TerrainMath.height_at(spot.x, spot.y) < -WaterData.POND_DEPTH + 0.1, "the fountain sits over the deepest floor")
	_check(spot.distance_to(Vector2(59.4, 41.0)) < 20.0, "the fountain is near where the ditch comes in")
	_check(TerrainMath.pond_sdf(spot.x, spot.y) < -9.0, "the fountain is well inside the pond")
	var float_node: Node3D = fountain.get_node("Float")
	var jet: CPUParticles3D = float_node.get_node("Jet0")

	# The pond starts empty: the float sits on the mud and the pump can't run.
	_check(water.pond_fill_fraction() == 0.0, "the pond starts empty")
	_check(not fountain.is_spraying() and fountain.status_text() == "Pond too low", "no spray in a dry pond: %s" % fountain.status_text())
	_check(not jet.emitting, "the jets are still in a dry pond")
	_check(float_node.position.y < -WaterData.POND_DEPTH + 0.5, "the float rests on the floor: %s" % float_node.position.y)

	# Fill the pond: it floats up and sprays.
	water.set_pond_fill(1.0)
	await process_frame
	await process_frame
	_check(fountain.is_spraying() and fountain.status_text() == "Running", "a full pond runs the fountain")
	_check(absf(float_node.position.y - water.pond_level) < 0.05, "the float rides the water: %s vs %s" % [float_node.position.y, water.pond_level])
	_check(jet.emitting, "the centre jet sprays")
	fountain.set_pump_on(false)
	await process_frame
	_check(not jet.emitting and fountain.status_text() == "Pump off", "the pump switch stops it")
	fountain.set_pump_on(true)
	fountain.set_pattern("geyser")
	await process_frame
	_check(fountain.pattern == "geyser" and not (float_node.get_node("Jet1") as CPUParticles3D).emitting, "the geyser leaves the ring off")
	fountain.set_pattern("nonsense")
	_check(fountain.pattern == "geyser", "an unknown pattern is ignored")

	# Lights: auto follows the clock, on and off override it.
	var light: OmniLight3D = float_node.get_node("Glow")
	tod.set_preset("day", true)
	tod.set_clock_running(false)
	fountain.set_light_mode("auto")
	await process_frame
	_check(not fountain.lights_on() and not light.visible, "auto lights are off by day")
	tod.set_preset("night", true)
	await process_frame
	_check(fountain.lights_on() and light.visible, "auto lights come on at night")
	fountain.set_light_color("red")
	fountain.set_light_pattern("steady")
	await process_frame
	_check(light.light_color.r > 0.9 and light.light_color.b < 0.3, "the light takes the colour: %s" % light.light_color)
	var bright: float = light.light_energy
	fountain.set_brightness(0)
	await process_frame
	_check(light.light_energy < bright * 0.5, "brightness dims the light")
	fountain.set_light_mode("off")
	await process_frame
	_check(not light.visible, "off turns the lights off")
	fountain.set_light_mode("on")
	tod.set_preset("day", true)
	await process_frame
	_check(light.visible, "on keeps them lit by day")

	# Dry again: the lights stay on, the spray stops.
	water.set_pond_fill(0.0)
	await process_frame
	_check(not fountain.is_spraying() and fountain.lights_on(), "a dry pond stops the spray, not the lights")
	fountain.set_light_color("white")
	fountain.set_light_pattern("follow")
	fountain.set_brightness(2)
	await process_frame
	_check(light.light_energy < 3.0 * 0.2, "follow-the-water lamps stay dim with no spray: %s" % light.light_energy)
	main.queue_free()
	await process_frame
