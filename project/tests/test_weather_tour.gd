extends SceneTree
## Tests for the weather station tour and its station model (D-209). Run headless
## from project/ (after the editor has imported assets once):
##   godot --headless -s res://tests/test_weather_tour.gd
##
## Besides the flow (start, next, back, pause, the countdown, the last stop,
## ending), this measures each stop in the real scene: every mesh within
## SCAN_RADIUS that stands taller than MIN_OBSTACLE (buildings, every tree, each
## willow in the pond's MultiMeshes) and how many times its own height away it
## is. The tour quotes that number as `clear`, so it must match.

const Tour := preload("res://scripts/weather_tour.gd")
const Station := preload("res://scripts/weather_station.gd")
const WorldMath := preload("res://scripts/world_math.gd")

## Things lower than this (fences, gates, the ground) don't count, m.
const MIN_OBSTACLE := 2.0
## Meshes wider than this are ground, terrain or water, not obstacles, m.
const MAX_OBSTACLE_SPAN := 60.0
const SCAN_RADIUS := 200.0
## How close a stop's quoted clearance must be to the measured one (fraction).
const CLEAR_TOLERANCE := 0.15
## Stops must be this far inside the property line, m.
const BOUNDARY_MARGIN := 15.0

var _failures := 0

func _init() -> void:
	_test_pure()
	_run.call_deferred()

func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		push_error("FAIL: " + what)

func _done() -> void:
	print("weather tour: %s" % ("OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures else 0)

func _test_pure() -> void:
	_check(Tour.STOPS.size() == 5, "five stops")
	_check(Tour.countdown(10.0, 1.0, false) == 9.0, "the countdown runs")
	_check(Tour.countdown(10.0, 1.0, true) == 10.0, "a held countdown does not")
	for i in Tour.STOPS.size():
		var stop: Dictionary = Tour.STOPS[i]
		var spot := Tour.viewer_spot(i)
		_check(absf(spot.distance_to(stop.at) - Tour.VIEW_DISTANCE) < 0.01, "%s: you stand %.0f m off" % [stop.name, Tour.VIEW_DISTANCE])
		var yaw := Tour.viewer_yaw(i)
		var facing := Vector2(-sin(yaw), -cos(yaw))
		var to_station := ((stop.at as Vector2) - spot).normalized()
		var left := Vector2(facing.y, -facing.x)  # x east, y south: a quarter turn anticlockwise from above
		_check(absf(absf(facing.angle_to(to_station)) - Tour.AIM_OFFSET) < 0.001 and to_station.dot(left) > 0.0,
				"%s: the station is just left of straight ahead" % stop.name)
		_check((stop.points as Array).size() >= 3, "%s: says why" % stop.name)
	# Bearing 90 is east (+x), 0 is north (-z).
	var east := Tour.viewer_spot(0) - (Tour.STOPS[0].at as Vector2)
	var b := deg_to_rad(float(Tour.STOPS[0].view_from))
	_check(east.normalized().distance_to(Vector2(sin(b), -cos(b))) < 0.001, "view_from is a compass bearing")
	# The vane's nose points where the wind comes from.
	var wind := Vector2(3.0, -3.0)  # from the south-west, toward the north-east
	var yaw := Station.vane_yaw(wind)
	var nose := Vector2(-sin(yaw), -cos(yaw))
	_check(nose.dot(-wind.normalized()) > 0.999, "the vane points into the wind")
	for action in ["weather_tour", "tour_next", "tour_prev", "tour_pause"]:
		_check(InputMap.has_action(action) and not InputMap.action_get_events(action).is_empty(), "%s is bound to a key" % action)

func _run() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 3:
		await physics_frame
	var tour = main.get_node("WeatherTour")
	var player: Node3D = main.get_node("Player")

	_test_boundary(main)
	_test_clearance(main)

	# Start: a station at stop 1 and the player in front of it.
	_check(tour.start(), "the tour starts")
	_check(tour.active and tour.index == 0, "at the first stop")
	var station: Node3D = tour.station
	_check(station != null and station.is_inside_tree(), "a station is put up")
	var at: Vector2 = Tour.STOPS[0].at
	_check(Vector2(station.global_position.x, station.global_position.z).distance_to(at) < 0.01, "the station stands at stop 1")
	_check(absf(station.global_position.y - WorldMath.height_at(at.x, at.y)) < 0.01, "on the ground")
	var here := Vector2(player.global_position.x, player.global_position.z)
	_check(here.distance_to(Tour.viewer_spot(0)) < 0.01, "the player is taken to stop 1")
	_check(station.label.text.contains(Tour.STOPS[0].name), "the label names the spot")
	_check(tour._panel.visible, "the panel shows")

	# Next and back, wrapping both ways.
	tour.next()
	_check(tour.index == 1, "next goes on")
	here = Vector2(player.global_position.x, player.global_position.z)
	_check(here.distance_to(Tour.viewer_spot(1)) < 0.01, "and takes the player along")
	tour.previous()
	tour.previous()
	_check(tour.index == Tour.STOPS.size() - 1, "back from the first wraps to the last")
	tour.next()
	_check(tour.index == 0, "on from the last wraps to the first")

	# The countdown moves you on by itself, unless paused.
	tour.time_left = 0.05
	tour._process(0.1)
	_check(tour.index == 1, "the countdown moves on by itself")
	_check(tour.time_left == Tour.STOP_SECONDS, "and starts again")
	tour.toggle_pause()
	tour._process(5.0)
	_check(tour.time_left == Tour.STOP_SECONDS, "paused, the countdown holds")
	tour.toggle_pause()
	tour._process(5.0)
	_check(tour.time_left < Tour.STOP_SECONDS, "resumed, it runs again")

	# The last stop waits instead of starting over.
	tour.show_stop(Tour.STOPS.size() - 1)
	tour._process(Tour.STOP_SECONDS + 1.0)
	_check(tour.index == Tour.STOPS.size() - 1, "the last stop waits")

	# Ending takes the station down and leaves the player there.
	var before := player.global_position
	tour.stop()
	_check(not tour.active and tour.station == null, "ending takes the station down")
	_check(not tour._panel.visible, "and hides the panel")
	_check(player.global_position == before, "and leaves the player where they are")
	await process_frame
	_check(main.get_tree().get_nodes_in_group("weather_station").is_empty(), "no station left in the world")

	# The Things to Do card's button starts it too.
	var card = main.get_node("ThingsToDo")
	_check(card.tour_button != null, "the card has a tour button")
	_check(card.start_weather_tour(), "the card's button starts the tour")
	_check(tour.active, "the tour is running from the card")
	tour.stop()
	_done()

func _test_boundary(main: Node) -> void:
	var segments: Array = []
	for fence in main.get_node("Boundary").get_children():
		var half: Vector3 = fence.global_transform.basis.x.normalized() * float(fence.get("length")) * 0.5
		segments.append([Vector2(fence.global_position.x - half.x, fence.global_position.z - half.z),
				Vector2(fence.global_position.x + half.x, fence.global_position.z + half.z)])
	for i in Tour.STOPS.size():
		var stop: Dictionary = Tour.STOPS[i]
		for point: Vector2 in [stop.at, Tour.viewer_spot(i)]:
			var nearest := INF
			var crossings := 0
			for seg in segments:
				nearest = minf(nearest, (Geometry2D.get_closest_point_to_segment(point, seg[0], seg[1]) - point).length())
				if Geometry2D.segment_intersects_segment(point, point + Vector2(-1000.0, 0.0), seg[0], seg[1]) != null:
					crossings += 1
			_check(nearest >= BOUNDARY_MARGIN, "%s is %.1f m from the property line" % [stop.name, nearest])
			_check(crossings % 2 == 1, "%s is inside the property" % stop.name)

## For each stop, the nearest obstacle in units of its own height must match the
## tour's `clear`, and the stops must be listed with the open pastures (bigger
## clearances) after the front lawn only because of the radio, not by mistake:
## every pasture stop is clearer than the lawn.
func _test_clearance(main: Node) -> void:
	var boxes := obstacles(main)
	_check(boxes.size() > 500, "found the trees and buildings: %d" % boxes.size())
	for i in Tour.STOPS.size():
		var stop: Dictionary = Tour.STOPS[i]
		var worst := clearance(stop.at, boxes)
		var quoted: float = stop.clear
		print("  %s: nearest obstacle %.1f heights away (%s at %s, %.0f m, %.1f m tall); quoted %.1f" % [
				stop.name, worst.ratio, worst.path, worst.at, worst.distance, worst.height, quoted])
		_check(absf(worst.ratio - quoted) <= quoted * CLEAR_TOLERANCE,
				"%s: quoted clearance %.1f, measured %.1f (%s)" % [stop.name, quoted, worst.ratio, worst.path])
		if i > 0:
			_check(worst.ratio > float(Tour.STOPS[0].clear), "%s is clearer than the front lawn" % stop.name)

## Every mesh (and every MultiMesh instance) taller than MIN_OBSTACLE above the
## ground, as {"rect": Rect2 in x/z, "height": float, "name": String}.
static func obstacles(main: Node) -> Array:
	var out: Array = []
	for node in main.find_children("*", "GeometryInstance3D", true, false):
		var geo := node as GeometryInstance3D
		if not geo.is_visible_in_tree() or _skip(geo, main):
			continue
		if geo is MultiMeshInstance3D:
			var mm := (geo as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			var local := mm.mesh.get_aabb()
			for k in mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count:
				_add(out, geo.global_transform * mm.get_instance_transform(k) * local, str(main.get_path_to(geo)))
		elif geo is MeshInstance3D and (geo as MeshInstance3D).mesh != null:
			_add(out, geo.global_transform * (geo as MeshInstance3D).mesh.get_aabb(), str(main.get_path_to(geo)))
	return out

static func _skip(geo: Node, main: Node) -> bool:
	var n := geo
	while n != null and n != main:
		if n.name in ["Player", "Terrain", "Ground", "Water", "Weather", "DistantTerrain", "World", "TourWeatherStation"] \
				or n is CanvasLayer:
			return true
		n = n.get_parent()
	return false

static func _add(out: Array, box: AABB, what: String) -> void:
	if box.size.x > MAX_OBSTACLE_SPAN or box.size.z > MAX_OBSTACLE_SPAN:
		return
	var c := box.get_center()
	var height := box.end.y - WorldMath.height_at(c.x, c.z)
	if height < MIN_OBSTACLE:
		return
	out.append({"rect": Rect2(box.position.x, box.position.z, box.size.x, box.size.z), "height": height, "name": what})

## The worst (smallest) distance-over-height of `boxes` from `at` within
## SCAN_RADIUS: {"ratio", "name", "distance", "height"}.
static func clearance(at: Vector2, boxes: Array) -> Dictionary:
	var worst := {"ratio": INF, "path": "", "at": Vector2.ZERO, "distance": 0.0, "height": 0.0}
	for b: Dictionary in boxes:
		var r: Rect2 = b.rect
		var nearest := Vector2(clampf(at.x, r.position.x, r.end.x), clampf(at.y, r.position.y, r.end.y))
		var d := nearest.distance_to(at)
		if d > SCAN_RADIUS:
			continue
		var ratio: float = d / float(b.height)
		if ratio < worst.ratio:
			worst = {"ratio": ratio, "path": b.name, "at": nearest.round(), "distance": d, "height": b.height}
	return worst
