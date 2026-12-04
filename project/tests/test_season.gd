extends SceneTree
## Tests for the four seasons (D-211). Run headless from project/:
##   godot --headless -s res://tests/test_season.gd

const Season := preload("res://scripts/season.gd")
const Weather := preload("res://scripts/weather.gd")
const Birch := preload("res://scripts/birch.gd")
const Willow := preload("res://scripts/willow.gd")

var _failures := 0

func _init() -> void:
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _run() -> void:
	_test_math()
	_test_snow_floor()
	await _test_scene()
	print("season: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

func _test_math() -> void:
	_check(Season.SEASONS == ["spring", "summer", "autumn", "winter"], "four seasons in order")
	for s in Season.SEASONS:
		_check(Season.KEYFRAMES.has(s) and Season.LABELS.has(s), "%s has a look and a label" % s)
		_check(Season.look_at(Season.year_of(s)).leaves == Season.KEYFRAMES[s].leaves, "%s's own year gives its look" % s)
	var summer := Season.look_at(1.0)
	_check(summer.ground.is_equal_approx(Color(1, 1, 1)) and is_zero_approx(summer.fog) and is_equal_approx(summer.leaves, 1.0), "summer leaves everything as it was")
	_check(is_equal_approx(Season.look_at(5.0).leaves, summer.leaves), "the year wraps")
	_check(is_equal_approx(Season.look_at(3.5).leaves, 0.45), "leaves go half way between autumn and bare")
	_check(Season.look_at(3.0).fog > Season.look_at(2.0).fog and Season.look_at(2.0).fog > Season.look_at(1.0).fog, "fog thickens into winter")
	_check(Season.drift_of(Season.look_at(2.0)).amount > Season.drift_of(Season.look_at(1.0)).amount and is_zero_approx(Season.drift_of(Season.look_at(3.0)).amount), "leaves fall in autumn and not in winter")
	_check(Season.drift_of(Season.look_at(0.0)).petal and not Season.drift_of(Season.look_at(2.0)).petal, "spring drops petals, autumn leaves")
	# Between seasons it is never autumn leaves outside summer-to-winter.
	for k in 40:
		var t := 3.0 + k * 0.05  # winter, through spring, to summer
		var d := Season.drift_of(Season.look_at(t))
		_check(d.amount <= 0.02 or d.petal, "only petals in the air at year %.2f" % t)
	for k in 20:
		var t := 1.0 + k * 0.1  # summer to autumn to winter
		_check(not Season.drift_of(Season.look_at(t)).petal or Season.drift_of(Season.look_at(t)).amount <= 0.02, "no petals at year %.1f" % t)
	_check(Season.look_at(3.0).snow > 0.0 and is_zero_approx(Season.look_at(1.0).snow), "snow lies in winter only")
	_check(Season.look_at(2.0).ground.r > Season.look_at(2.0).ground.b, "autumn ground is warm")
	_check(Season.next_season("winter") == "spring" and Season.next_season("spring") == "summer", "seasons step on and wrap")
	_check(Season.next_season("monsoon") == "spring", "unknown restarts at spring")
	_check(Season.season_at(3.7) == "spring" and Season.season_at(2.4) == "autumn", "nearest season")
	_check(is_equal_approx(Season.year_delta(3.0, 0.0), 1.0) and is_equal_approx(Season.year_delta(0.0, 3.0), -1.0), "glides the short way round")
	var summer_tint := Season.leaf_tint("birch", summer)
	_check(summer_tint.is_equal_approx(Color(1, 1, 1)), "summer leaves are untinted")
	var autumn_birch := Season.leaf_tint("birch", Season.look_at(2.0))
	var autumn_cherry := Season.leaf_tint("cherry", Season.look_at(2.0))
	_check(autumn_birch.r > autumn_birch.b and autumn_cherry.r > autumn_cherry.g * 2.0, "birches turn gold and cherries red")
	var mat := StandardMaterial3D.new()
	Season.dress(mat, Color(1, 0.5, 0.2), 0.5)
	_check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_HASH and is_equal_approx(mat.albedo_color.a, 0.5), "half the leaves use hashed transparency")
	Season.dress(mat, Color(1, 1, 1), 1.0)
	_check(mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and is_equal_approx(mat.albedo_color.a, 1.0), "all the leaves are cut-outs again")
	var img := Season.leaf_shape_image()
	_check(img.get_pixel(16, 16).a > 0.5 and img.get_pixel(1, 1).a < 0.5, "the falling leaf has a shape")

func _test_snow_floor() -> void:
	var s := Weather.surface_step(0.0, 0.0, "clear", 1.0, 0.35)
	_check(is_equal_approx(s.y, Weather.SNOW_FLOOR_RATE), "snow builds up towards the floor in clear weather")
	var held := Vector2(0, 0.35)
	for i in 600:
		held = Weather.surface_step(held.x, held.y, "clear", 1.0, 0.35)
	_check(is_equal_approx(held.y, 0.35) and is_zero_approx(held.x), "clear weather doesn't melt it, or wet the ground, below the floor")
	var melting := Weather.surface_step(0.0, 0.8, "clear", 10.0, 0.35)
	_check(melting.y < 0.8 and melting.y >= 0.35, "deeper snow still melts down to the floor")
	_check(is_equal_approx(Weather.surface_step(0.0, 0.5, "clear", 10.0).y, 0.5 - 0.0017 * 10.0), "no floor: melts as before")
	var gone := Weather.lower_floor(0.0, 0.35, 0.35, 0.0)
	_check(is_zero_approx(gone.y) and is_equal_approx(gone.x, 0.35), "the floor's snow goes with it, as meltwater")
	var kept := Weather.lower_floor(0.0, 0.6, 0.35, 0.0)
	_check(is_equal_approx(kept.y, 0.25), "snow that fell on top stays to melt at its own pace")
	_check(is_equal_approx(Weather.lower_floor(0.0, 0.35, 0.35, 0.2).y, 0.2), "a lower floor keeps its own share")
	_check(is_equal_approx(Weather.lower_floor(0.0, 0.1, 0.35, 0.0).y, 0.0), "thin snow never goes negative")

func _test_scene() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var season: Node = main.get_node("Season")
	var tod: Node = main.get_node("TimeOfDay")
	var weather: Node = main.get_node("Weather")
	var terrain: Node = main.get_node("DistantTerrain")
	var birch := Birch.leaf_material()
	var willow := Willow.leaf_material()
	_check(season.current == "summer" and is_equal_approx(birch.albedo_color.a, 1.0), "the game starts in summer")
	_check(is_zero_approx(tod.season_fog) and is_zero_approx(weather.snow_floor), "summer has no extra fog or snow")
	_check(terrain.season == "winter" and is_equal_approx(terrain.snow_amount(), 1.0), "the hills keep their snow until a season is picked")

	season.set_season("autumn", true)
	_check(birch.albedo_color.r > birch.albedo_color.b * 2.0, "autumn turns the birch leaves")
	_check(willow.albedo_color.g > 1.0, "autumn turns the willow leaves yellow")
	_check(tod.season_fog > 0.0 and is_equal_approx(tod.fog_total(), tod.fog_extra + tod.season_fog), "autumn adds fog")
	_check(season._drift.emitting and season._drift.amount_ratio > 0.9, "leaves fall in autumn")
	_check(not Season.ground_tint.is_equal_approx(Color(1, 1, 1)), "the ground changes colour")
	var surface := main.get_node("Terrain/Surface") as MeshInstance3D
	var tint: Vector3 = (surface.material_override as ShaderMaterial).get_shader_parameter("season_tint")
	_check(is_equal_approx(tint.x, Season.ground_tint.r), "the farm's ground shader has the tint")
	_check(is_zero_approx(terrain.snow_amount()), "autumn has no snow on the hills")

	season.set_season("winter", true)
	_check(is_zero_approx(birch.albedo_color.a), "winter strips the leaves")
	_check(is_equal_approx(weather.snow_floor, 0.35) and not season._drift.emitting, "winter keeps snow down and the air clear of leaves")
	_check(tod.season_fog > 0.005, "winter is misty")
	var env: Environment = (main.get_node("WorldEnvironment") as WorldEnvironment).environment
	_check(env.fog_enabled and env.fog_density >= tod.season_fog, "the fog is in the scene's environment")
	_check(is_equal_approx(terrain.snow_amount(), 1.0), "winter snows the hills")
	for i in 3000:  # 50 s of clear weather at 60 fps
		weather._process(1.0 / 60.0)
	_check(is_equal_approx(weather.surface_snow, 0.35), "snow settles to the floor")

	season.set_season("spring", true)
	_check(birch.albedo_color.a > 0.5 and birch.albedo_color.g > birch.albedo_color.r, "spring brings the leaves back, fresh green")
	_check(season._drift.emitting and Season.drift_of(season._look).petal, "spring drops blossom")
	season.set_season("summer", true)
	_check(is_equal_approx(birch.albedo_color.a, 1.0) and birch.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR, "summer is back to normal")
	_check(is_zero_approx(tod.season_fog) and is_zero_approx(weather.snow_floor) and not season._drift.emitting, "and fog, snow and leaves are gone")
	season.set_season("winter", true)
	for i in 1200:
		weather._process(1.0 / 60.0)
	season.set_season("summer", true)
	_check(weather.surface_snow < 0.01, "winter's lying snow is gone as soon as it is summer (%.2f left)" % weather.surface_snow)

	# The year runs by itself and the U key steps through it.
	season.run_year(true)
	var before: float = season.year
	season._process(60.0)
	_check(is_equal_approx(season.year, fposmod(before + 1.0, 4.0)), "a running year moves a season a minute")
	season.run_year(false)
	season.set_season("winter", true)
	season.cycle_season()
	season._tween.custom_step(10.0)
	_check(season.current == "spring" and is_equal_approx(season.year, 0.0), "cycling from winter glides to spring")

	var menu: Node = main.get_node("SkyMenu")
	menu.choose_season("autumn")
	_check(season.current == "autumn" and menu._season_buttons["autumn"].button_pressed, "the sky menu picks autumn")
	menu.choose_season("winter")
	_check(season.current == "winter" and not menu._season_buttons["autumn"].button_pressed, "the menu moves on to winter")
	menu.toggle_year()
	_check(season.running and menu._year_button.button_pressed and menu._year_button.text.contains("turning"), "the menu starts the year")
	main.queue_free()
	await process_frame
