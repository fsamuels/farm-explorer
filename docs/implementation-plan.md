# Implementation Plan

Built on Godot 4 — the engine decision is finalized (D-2; see
[docs/engine-decision.md](engine-decision.md) for the tradeoffs considered).
Steps are ordered by recognition-impact-per-hour, not by conventional game dev
milestones — the priority is fast, visible progress toward "that's clearly the farm."

## Current priority — realism pass

The user's stated next focus, ahead of finishing out any one phase in full:
make the property look and feel more like the real place, rather than a
placeholder blockout. Tracked as new items in their respective phases below;
listed together here since they're the immediate priority as a group:

1. **Missing buildings** (Phase 2) — the current 7 buildings are all Overture
   Maps' ML-detected footprints (D-5); an ML model trained on satellite
   imagery can miss small/irregular real structures (sheds, coops, run-ins).
   Needs a real on-the-ground inventory of what's out there but not yet placed.
   Partial progress: a `Sally's House Garage` wing, a third turnout shed, and
   a red shipping container were added from what's visible in the orthomosaic
   itself (D-32–D-34) — still not a full ground-truth inventory pass.
2. **Fence gates** (Phase 2) — the boundary fence (D-11) has no gates. Its
   east side is open since D-148 (the fence stops at the road-side property
   line, x = 264, so you can drive out of the driveway onto Lowden-Gardena
   Road), but the north, west and south sides are still solid
   ([docs/parcel-data.md](parcel-data.md)). Needs real gate
   locations.
3. **Building wall textures** (Phase 4) — every roof but the turnout sheds'
   now has a real photo texture (D-20 through D-23, D-85). Walls are partly
   done: Sally's House has 5 photo-textured walls (D-44, D-46), the House has
   its pale blue lap siding (D-170), the Shop and Back Barn are corrugated
   metal (D-98, D-123) and the Front Barn's facade has generated textures
   matched to a photo (D-125). The rest are still plain.
4. ~~**Building/overlay alignment** (Phase 4)~~ — done for the 5 buildings
   covered by the front-section orthomosaic: position, size, and rotation
   all re-derived from the orthomosaic pixels rather than the ML footprints
   (D-30–D-34), then for House and Back Barn once the middle-section flight
   covered them (D-84).
5. **Missing animals** (Phase 5) — current roster is 14 horses, a flock (6
   hens + 1 rooster), 1 coyote, 3 ducks, 10 geese, 6 quail. Needs the real
   list of what's actually kept on the property today.
6. **Trees and other foliage** (Phase 4) — partly done: the back yard's tall
   poplar-like trees (D-192, D-196), the old-growth Russian olive forest north
   of the House (D-194, D-199), the willows, Russian olives and other trees
   round the pond traced from the drone imagery (D-203, D-204, D-207) and a
   Rainier cherry by the barn (D-205). Trees elsewhere on the property, brush
   and roadside trees still need placing.
7. **Drone coverage for the back of the property** (Phase 0/1) — the first
   real drone capture was D-19's single flight over the "front
   section" (Front Barn/Shop/Sally's House, all near the Lowden-Gardena Road
   entrance). **Update (D-83):** a second flight now covers the middle
   section (House, Back Barn, the paddocks behind it, pond and tree belt)
   and is in the scene as a second ground patch, shot at dusk. House and
   Back Barn have been re-aligned to the imagery (D-84) and given gable
   roofs textured from it (D-85); their walls are still plain boxes. The far back of the
   property is still on the NAIP stand-in. Needs its
   own flight, then the same OpenDroneMap processing plus
   `tools/ortho_join_section.py` to join it on.

## Phase 0 — Source data

- [~] Fly drone in a structured overlapping grid pattern over the full property, to support photogrammetry terrain generation later — front section (129 nadir, GPS-tagged photos over the Front Barn/Shop/Sally's House area, D-19) and middle section (House, Back Barn, paddocks, pond, D-83) done; **next up: the far back of the property — current priority, see above**
- [x] Fly a straight-down pass for a clean top-down orthomosaic (aerial texture) — done for that same front section (D-19) and, at dusk, the middle section (D-83); the far back of the property is next
- [x] Gather any existing parcel boundary / measurement data (check water rights project docs — parcel is 340732310005) — confirmed acreage, real boundary polygon, and approximate (ML-derived) building footprints, all via public GIS REST APIs, see [docs/parcel-data.md](parcel-data.md)
- [ ] Note real-world dimensions of key structures (barn, key fences) for scale validation later

## Phase 1 — Terrain

- [x] Process drone photos into an orthomosaic (top-down stitched image) — OpenDroneMap (`opendronemap/odm` Docker image, `--fast-orthophoto --skip-report`) processed the D-19 capture into a real orthophoto; proven for one section, repeatable as more sections are flown
- [ ] Optionally process into a heightmap/DEM if photogrammetry is used — explicitly skipped for the D-19 run (orthophoto only, no 3D mesh was needed for a ground texture)
- [~] Import terrain into engine, scaled to match real property dimensions — beyond the farm the ground is real elevation now (D-148); on the farm: the ground is now a carved mesh with collision (D-140): the irrigation ditch (weir at the NE corner, along the road and the south fence, buried under the driveway and into the pond) and the 3-lobed pond are cut into an otherwise level farm, from the owner's traced route (`docs/gis/water-features-340732310005.json`). Everywhere else is still dead level — real elevation (public LiDAR or a drone DEM) is not in yet; the water that fills them is in (D-141): a weir you open with E, a ditch that runs and a pond that fills and drains, topped up by rain; wading and swimming are not
- [~] Burn the ditch (D-156): a wind-driven grass fire along the irrigation ditch and the strip by the road, with a propane torch and the Burn the Ditch quest; still to come are the hose and rake, a tool picker, and the east-west ditch to the pond
- [~] Apply orthomosaic as terrain texture — the front section (Front Barn/Shop/Sally's House area) now uses the real drone-derived orthomosaic as a higher-resolution ground patch layered over the base texture, positioned via its own UTM georeferencing (D-19); the middle section (House, Back Barn, pond) has a second patch joined to it and light-matched by `tools/ortho_join_section.py` (D-83); the far back of the property is still the public-NAIP-imagery stand-in (see [docs/parcel-data.md](parcel-data.md)) — current priority, see above
- [ ] Validate scale: confirm walking speed vs. known real-world distances (e.g. barn to fence line) feels correct

## Phase 2 — Layout blockout

- [~] Place boxy placeholder geometry for every building at correct position, orientation, and rough scale — 13 boxes now (the original 7 plus a Sally's House garage wing, a House garage and south wing (D-84), a third turnout shed, a red shipping container (D-32), and a white-walled Pump House east of Sally's House (D-35)), with the 5 orthomosaic-covered buildings re-positioned/sized/rotated from real drone imagery rather than ML approximations (D-30–D-34; Turn Out Shed 1 re-fit again to its roof outline through the exact ground-plane mapping, D-77, and Turn Out Sheds 2/3 likewise, with Front Barn checked and already accurate, D-78); the 3 turnout sheds and the Pump House use single-slope lean-to roofs (D-35), the rest use sloped gable roofs/gable-end fills (Phase 4, D-20 through D-23/D-25); House and Back Barn were re-aligned to the middle-section imagery (D-84) and given gable roofs (D-85)
- [x] Add fence lines and pasture divisions as simple planes/lines — fence now traces the real parcel boundary polygon (11 segments; the east side was moved across Lowden-Gardena Road in D-82) as a procedurally-generated wire/post fence rather than a placeholder box (see D-11); the 5 numbered pastures east of Front Barn now also have their perimeter and dividing fences (plus Turn Out Shed 2's pen) as 12 traced `FencePath` polylines, re-derived from the orthomosaic through the ground plane's own transform (D-72, superseding D-61's approximate straight segments) — currently non-solid (`FencePath` has no collision, D-62/D-72). Each numbered pasture's dirt dry lot between Front Barn / Turn Out Shed 1 and the pastures' west fence is fenced too, along with the yard south of Front Barn and the wooden lane fence under the barn (7 `FencePath` polylines under `DryLotFences`, D-74; the shared west fence between the lots and pastures was re-fit as a polyline to match, D-75). The NE corner's backwards-L fence (along the driveway to the road, then north along the road to the property line) is also traced (D-80). The rest of the property has no pasture-division lines yet. The property's two round pens (west of Front Barn, and between the House and Shop) are also now fenced, same post/wire look, on a `Path3D`/`Curve3D`-based scene (`scenes/fence_path.tscn`) rather than the straight `fence_segment.tscn` — the large pen (west of Front Barn) is now traced from the orthomosaic through the ground plane's own transform (D-71), and the small pen (between the House and Shop) is traced the same way (D-72), as is the riding arena's perimeter fence (D-73). The Track Team's dirt pasture west of the large round pen is also now fenced the same way (D-71; its gap between the round pen and Front Barn is still open), with `tools/ortho_fence_trace.py` as the tracing method for the remaining fences; the back yard and Back Barn fences were added from the middle-section imagery as 13 `FencePath` polylines, including the paddocks west of the barn (D-86); tree-hidden stretches are assumed straight and want a re-check; the dirt track linking the Track Team pasture to the paddocks is fenced on both sides (D-87)
- [x] Edge-of-map treatment — superseded by D-148: the treeline wall (D-11, `tree_line_segment`) is gone and the world is open all round, out to the 5.6 km edge of the real-elevation ground, where an invisible wall stops you (the distant terrain carries on past it as scenery)
- [ ] Walk the blockout and compare against memory/photos of the real property
- [ ] Add any real buildings not yet represented — current 7 are Overture Maps' ML-detected footprints (D-5); small/irregular structures (sheds, coops, run-ins) an ML model can miss may be unrepresented. Needs a real inventory from the user — current priority, see above
- [ ] Add gate openings to the boundary fence at real vehicle/pedestrian access points — the north, west and south sides have no way through (D-11); the east side is open to the road since D-148, so the driveway now needs no gate to get out — current priority, see above

## Phase 3 — First-person exploration

- [x] Add built-in first-person/walking character controller — WASD movement, mouse look, jump, and gravity in `player.gd`
- [x] Player character (Forrest) with a first/third-person toggle (F, or zoom with the mouse wheel — D-91): CC0 Quaternius body dressed by `tools/build_player_model.py` in a plaid shirt, jeans, muck boots and a "FARM DADDY / FORREST" cap, with idle/walk/sprint/jump animations driven by ground speed (D-89). Checked in the Godot 4.7.2 editor after fixing the textures that crashed the import (D-92)
- [x] Hold Shift to walk (1.5 m/s; sprint stays the default) and an on-screen controls help panel, shown at launch and toggled with F1 (D-90, rebound in D-91). Checked in Godot 4.7.2 (D-92)
- [~] Interactable gates — look at a gate (crosshair within 2.5m), see an "E — Open gate" prompt, press E and it swings 90° away from you on its hinge; press again to close. The player-side interaction ray is generic (anything with an `interact(actor)` method works), so doors or other interactables can reuse it. Six gates so far: a 12ft gate between Front Barn and Turn Out Shed 1 (`DryLot3_West_Gate`, D-76), a short gate north of Turn Out Shed 1 (`DryLot4_North_Gate`), the arena's SW and NW gates (`Arena_Gate_SouthWest`, `Arena_Gate_NorthWest`) (D-79), and the Track Team dry lot's short SE-corner gate and its gate north of Turn Out Shed 3 (`TrackTeam_Gate_SouthEast`, `TrackTeam_Gate_NorthWest`, D-81). Solid fences so far: the barn-side panel beside the first gate, Pasture 4's dry-lot north fence, the full arena perimeter (its two gates are the only ways into the arena), and the Track Team dry lot (fence, Turn Out Shed 3 and its two gates now close it off from the rest of the pasture); every other fence is still walk-through
- [x] Add collision to terrain, buildings, fences — `StaticBody3D`/`CollisionShape3D` on the ground plane, every building, and every fence segment
- [ ] Confirm free exploration of full property bounds — not yet walked end-to-end in-editor; the boundary itself has now been wrong twice (skewed collision shapes, then wrong edge directions entirely — see `parcel-data.md` and D-12) and caught both times by inspection rather than an actual walkthrough, so this is worth doing for real before trusting the boundary further
- [x] Minimap overlay — corner HUD reusing the NAIP ground texture with a rotating position marker (see D-13), now also showing a live X/Z coordinate readout above the map to make repositioning other objects during development easier (D-27); debug window bumped from Godot's 1152x648 default to 1920x1080 (an initial bump to 1600x900 was later bumped again), not an item from the original plan, added at the user's request
- [x] Full-screen map on M (D-93) — pauses the game; aerial imagery with labeled building footprints, fences, property line, named horses, a breadcrumb trail, a right-click waypoint, compass, scale bar, legend and layer toggles. The minimap now follows the player and shares the same renderer; both read the scene's groups, so new buildings appear automatically. Not an item from the original plan, added at the user's request

**Milestone: first "show someone" build.** This is the target for the first
recognizable, shareable version.

## Phase 4 — Detail pass

- [ ] Ground-level textures (grass, dirt, gravel) blended into terrain
- [ ] Vegetation scatter (grass shader/tool) — ground-cover only (grass/dirt shading); see the separate discrete-tree/foliage item below
- [~] Dynamic lighting / time-of-day — **partly done:** T switches between Day, Sunset, Dusk, Night, Dawn and Sunrise lighting presets with a short blend (D-94, D-95, D-96), and a running clock (on from the start, Y pauses it, D-151) advances the lighting through them on its own (24 h in 20 real minutes, D-99), showing an estimated time in the top-right corner that changes every 25 real seconds (D-103). Windows glow and the lamps by the doors come on at dusk and night (D-215). Still to do: tying animals and chores to the hour (Phase 6)
- [~] Weather — **partly done:** R cycles Clear, Drizzle, Rain, Downpour, Thunderstorm (random lightning), Light fog, Heavy fog, Snow, Heavy snow, Rainbow (a faint arch that stays in the eastern sky as you move, D-101, D-102) and Aurora (pink and green curtains in the northern sky, at night, D-105); camera-following particles hidden under roofs and trees, overcast sky (D-95, D-99, D-101). Still to do:
  - [x] Rain variants as separate weather states: drizzle, downpour and a thunderstorm with lightning flashes (D-99) — thunder sound is under the sound item below
  - [x] Sky bodies and ash (D-120): a sun disc by day and a moon at night, Venus / Mars / Jupiter / Saturn at their real positions, occasional shooting stars on dark clear skies, and a small amount of falling ash in smoke
  - [x] Wildfire smoke: smoke haze and heavy smoke, warm-tinted light and a thin distance haze (D-119)
  - [x] Fog as weather states: light fog and heavy fog (D-99)
  - [x] Wet ground / puddles, snow settling on the ground and roofs, melting and drying afterwards (D-105)
  - [ ] Rain, wind and thunder sound — needs CC0 audio assets (add to `docs/credits.md` if CC-BY)
  - [ ] Web export check (second-class, D-96): confirm roofs stop rain in the Compatibility renderer (fallback: stop emitting while under a roof), and profile the frame rate (fallback: fewer drops on Web only)
- [x] Map coordinate grid (D-97): faint lines in world X / Z metres on the full map, labelled on the top and left edges, spacing 5–500 m by zoom; key 5 toggles it. Lets locations be given as "X 120, Z -40" when placing or moving things
- [x] HUD compass strip (D-216) — a slim heading bar across the top of the screen with compass points, degree ticks and the bearing you face; follows the camera on foot and driving, hides while paused
- [x] Night sky (D-104): a sky shader replaces the flat background colour; ~1,600 Yale Bright Star Catalogue stars (to magnitude 5), a procedural Milky Way and faint lines for 12 constellations, placed for Lowden (46.05° N) and today's date. Fades in at dusk and dawn, hidden by cloud and fog, turns with the running clock; N toggles the lines. Since done: a sun and moon disc, Venus, Mars, Jupiter and Saturn, shooting stars (D-120), a moon that rises and sets and lights the night (D-123), a Starlink train (D-123) and real moon phases with an evening crescent and a daytime moon (D-214). Still to do: the moon's declination and orbit tilt (it rides the celestial equator); the daytime look is unchanged by design but wasn't compared on the Forward+ renderer
- [x] Walk-in Shop (D-98): hollow blue corrugated walls, two east windows, an entry door, a roll-up garage door with a concrete pad and a sliding barn door, all opened with E. Still bare inside — no furniture, tools or workbenches yet
- [x] Get into the cars and drive them (D-106): E gets in and out of the TR6 and the BMW 2002 tii, W/S gas-brake-reverse, A/D steer, Space handbrake, camera from the driver's seat (F for third person). Arcade handling, solid collision with fences and walls. Wheels roll and the front pair steer, and a synthesized engine note follows speed through four gears (D-107); speed shows in mph. Headlights fade on at dusk and night while driving (D-112); handling was tested by script, not by hand (D-26, D-40)
- [x] Driveable world (D-148): the roads within 3 miles (to 5.6 km) of the farm are real and driveable. Real USGS 3DEP elevation on a 20 m grid under everything (the farm stays level), named TIGERweb road polylines (the 59 km that match the photo, D-154; US 12, Lowden-Gardena Rd and so on) laid on it as asphalt with edge and centre lines, each road cut into the ground as a bench with a 9% grade cap, the ground built in 320 m chunks around the camera with colliders, NAIP photo of the whole square draped over it. Cars tilt to hills and hold speed on them. The east fence across the road and the whole treeline wall are gone; the map shows and pans over the whole world. Gravel roads (D-150) read off the aerial photo: asphalt where a grey ribbon shows, otherwise gravel (57% of the road, a default rather than a detection). Roads are snapped to the photo and the ones with no road under them dropped (D-154): 59 of 146 km kept. Still to do: roads the photo shows that TIGER lacks (the unnamed farm roads), road names on the HUD, junction shaping, landmarks along the roads (the owner's idea for later), bridges and the Touchet River, trees, roadside props, and something better than an invisible wall at the 5.6 km edge
- [x] Distant terrain (D-133): real USGS 3DEP land out to 80 km all round, drawn low-poly at true bearing and distance (so it shifts as you walk), heights stretched up to 2.5x with distance: the Blue Mountains 35-65 km east, the wind-farm ridges 9-23 km south-west and west. All ~1,100 turbines from the US Wind Turbine Database in that radius stand at their real spots, spin, and flash red at night. Summer / Winter season in the sky menu (winter default; falling snow shows winter). Still to do: check the look and the far-terrain depth on the Forward+ renderer and on Web (24-bit depth there may flicker between far ridges); towns (Walla Walla lights at night), roads and rivers beyond the farm; seasonal snow tied to a calendar rather than a button
- [x] Sky menu and start (D-110): G (or the sun-and-cloud icon under the minimap) opens a menu that picks the time of day (one colour-coded row), weather, a separate rainbow / aurora row (rainbow dawn–sunset only, aurora dusk and night only, D-114), clock and constellation names directly (pauses the game, picks apply instantly); the night sky names its 12 constellations beside their lines (N toggles both); the player starts at X 232.6, Z -48.4 facing 249° in third person
- [x] Cub Cadet 550 UTV (D-127): a drivable yellow UTV (body: a recoloured Polaris Ranger XP 1000 model, D-138), parked in the Front Barn; slower and tighter than the cars, with a dump bed on B (slow down to raise it, crawl speed while up)
- [x] What's New dialog (D-130): C or the star icon under the minimap shows the changelog (newest first, one-line summary per release) and game-size stats; the changelog is generated into the game and a test keeps it current
- [ ] Farm equipment for the Shop: a tractor, brush hog, aerator and riding lawn mower, parked inside once the Shop works; likely downloaded models like the cars, later maybe drivable
- [x] Sally's House and the Front Barn are walk-in, as one big room each (D-115): the house's two photographed doors (south, and the porch front door) open; the barn has big sliding doors at both ends (guessed until a photo is shared; the stalls took the east wall, so no side door). Still to do: interior walls, real barn doors and stalls from photos, furniture; the barn now has three east-side stalls with gates, a tack room in the middle third of the west side and a hay stack in the middle (D-116)
- [ ] Barn detail pass — stall and tack room contents, the lower east roof step, real doors from photos, hay loft
- [ ] Hero building detail pass (start with barn) — hand-modeled or photogrammetry
- [ ] Ambient effects (wind, sound) — cheap realism wins
- [x] Higher-resolution ground patch over the front section (Front Barn/Shop/Sally's House area) from the first real drone capture, layered over the base NAIP ground plane (D-19) — not an item from the original plan, pulled forward once drone photos became available
- [x] Second ground patch over the middle section (House, Back Barn, pond and tree belt) from a dusk flight, registered to the front patch, light-matched to it and feathered at the seam (D-83)
- [x] Sloped roof geometry and gable-end fills for the 5 buildings covered by that orthomosaic — roof crops textured per building/slope, plus a shared procedural gable-fill script (D-20 through D-23, D-25); House and Back Barn followed in D-85 (next item) — not an item from the original plan
- [x] Same for the House (main body, garage, south wing) and Back Barn — 8 roof slopes textured from the orthomosaics and 7 gable-end fills; house walls lowered to 2.7m with a 22° roof, Back Barn at the usual 30° (D-85)
- [x] One decorative parked prop — a Triumph TR6 east of the Shop, facing south (CC BY 4.0, Configcars via Sketchfab, D-26); simplified from a 32MB/879k-triangle download to 7.7MB since it's a static background object — not an item from the original plan, added at the user's request
- [x] A second decorative parked prop — a BMW 2002 tii in Sally's House's driveway, facing north (Sketchfab, D-40); simplified from a 22.63MB/1.79M-vertex download to 5.6MB — not an item from the original plan, added at the user's request
- [~] Texture each building's exterior walls — roofs have real photo textures (D-20 through D-23, D-85); since this was written the House got lap siding (D-170), the Shop and Back Barn corrugated metal (D-98, D-123) and the Front Barn a facade with generated textures matched to a photo (D-125); the `Red Shipping Container` now has a real corrugated-metal texture on its top *and* sides, triplanar-tiled from a clean crop of its own top-down photo (D-39, no side-elevation photos existed for any building at the time). Sally's House and its garage now have 5 of their 8 walls (house north/south/east, garage north/east) textured from the user's own ground-level phone photos, re-cropped with a proper perspective correction rather than a stretch (D-44, D-46) — using a new project tool, `tools/elevation-rectifier.html`, for the corner-picking; not yet verified with an in-engine screenshot. The remaining 3 walls on those two buildings, and every wall on every other building, are still the placeholder box color — current priority, see above
- [ ] Model the east side of Sally's House as a real covered porch/entry addition (its own projecting volume — posts, depth, open sides) instead of a flat decal on the box — the user's own east-side photo shows a full porch structure there, not a plain gable wall (D-47). The *shape* of the gable cap above it is now measured and modeled (`gable_end_eave.gd`, 23.4° pitch with a fascia-overhang step, D-51), which is a real improvement over the old flat-triangle stopgap, but it's still a flat vertical plane, not a projecting volume — that needs a depth measurement or a side-angle photo this session doesn't have
- [ ] **KNOWN BROKEN (D-60):** the photo texture on `SallysHouse_Gable_East` and `SallysHouseGarage_Gable_North` — despite D-51 through D-59 (winding fix, roof overhang/extension, two rounds of UV-range bugs found and fixed, a tool feature to restore saved trace points), the user reports no visible change in-game. Every check this session could run (headless mesh/UV/material checks, eyeballing the exported crop images) passed, but an actual GPU render of the live scene was never achieved (blocked by host memory limits both times it was attempted), so something about how Godot's editor actually renders this isn't covered by anything verified so far. Next step: open the actual Godot editor (not headless) and look directly at these two nodes before changing anything else — texture import settings (filter/repeat/compression) and editor mesh/material caching are both unchecked and plausible
- [x] Give the garage a real sloped roof — north/south gable ends (with the same measured fascia-overhang shape as the house-east fix) and east/west sloped panels, photo-textured from the same front-section orthomosaic as the other buildings' roofs, pitch measured from the user's own photo (28.0°) rather than guessed (D-51)
- [x] Re-align building placement (and their roof-texture overlays) against the real drone orthomosaic/ground imagery — the 5 buildings under the front-section orthomosaic had position, size, and rotation re-derived directly from the orthomosaic pixels (D-30–D-34); House and Back Barn followed once the middle-section flight covered them (D-84), with the House split into main body, garage and south wing
- [~] Add trees and other foliage scattered around the property itself (yard trees, wooded areas, brush) — partly done: back-yard trees (D-192, D-196), the Russian olive forest north of the House (D-194, D-199), the pond's willows and other trees (D-203, D-204, D-207) and a Rainier cherry (D-205); the rest of the property, brush and roadside trees still to do — current priority, see above

## Phase 5 — Animals

- [x] Static horse models placed in pastures — CC0 rigged/animated horse model (Quaternius, see [decisions.md](project/decisions.md) D-9), now 14 named instances spread across the 5 numbered pastures east of Front Barn and a triangular dirt pasture west of it, each with its own roam rectangle derived from the real drone orthomosaic rather than one shared box (D-61)
- [x] Simple wander/movement AI — done ahead of the plan's stated ordering, at the user's request; picks a random point within its pasture's roam rectangle, walks to it, idles, repeats (`scripts/horse.gd`, generalized as `scripts/wander.gd` for the animals below). Horses now collide with the Player and each other (`CharacterBody3D` + `move_and_slide()`, D-63) and the walk animation loops properly on long walks (also D-63)
- [x] Rough per-horse coat coloring/patterning to match real photographed horses — flat color tints for solid-colored horses, triplanar-projected polka-dot textures standing in for appaloosa/pinto markings since the shared horse mesh has no UV coordinates (D-64)
- [x] A loose flock (6 hens + 1 rooster, CC-BY — see D-10 and [docs/credits.md](credits.md)) that wanders the farmyard together — each bird micro-wanders near a shared, slower-wandering flock center, so the group drifts as a unit without moving in lockstep
- [x] One coyote (CC-BY, same source) wandering a fixed area in the back section of the property, away from the horse and flock — was found walking backwards (same forward-axis mismatch as the D-28 horse fix) and corrected the same way (D-65)
- [x] 3 ducks (CC-BY — see D-15/D-17 and [docs/credits.md](credits.md)) wandering independently, recentered near `(37.5, 17.9)` using the new minimap coordinate readout (D-27)
- [x] 10 geese (CC-BY, same source — see D-16) in their own cluster, kept 15 ft (4.572m) south of the ducks — tightened from the original 30m gap at the user's request (D-27)
- [x] 6 quail (CC-BY, same source — see D-17) wandering near the player's original road-side spawn point (the player now starts in the front yard, D-88)
- The horse (D-9) was found to be ~6.9m tall — `horse.tscn` had never applied a scale correction at all — and fixed to ~1.6m (D-18). Every animal in the scene has now been re-verified with an engine-instanced bounding-box check rather than an assumed or hand-parsed scale
- The flock's hens were floating with their feet buried — `hen.glb`'s origin was at the model's vertical center rather than its feet (unlike the rooster) — fixed with a Y-offset in `hen.tscn`, and the flock moved 20 ft north at the user's request (D-24)
- The horses were found facing 180° backwards while walking ("moonwalking" per the user) — `horse.gd`'s `look_at()` was correctly orienting them toward their direction of travel, but the model's own local forward axis didn't match, so the body faced away from the direction of movement while the walk animation kept cycling; fixed with a rotation correction in `horse.tscn` (D-28)
- [ ] Add any real animals not yet represented — current roster is 14 horses, a flock (6 hens + 1 rooster), 1 coyote, 3 ducks, 10 geese, 6 quail. Needs the real list of what's actually kept on the property today — current priority, see above
- [ ] Upgrade the horse model to something more realistic with a richer action set (current CC0 Quaternius horse only has Idle/Walk/Run/etc., see D-9) — not started, no asset chosen yet. Research so far (2026-09-15), prompted by [this Godot horse-locomotion demo](https://www.reddit.com/r/godot/comments/1td8uzx/testing_two_different_horse_locomotion_systems/):
  - The Reddit demo's variety traces back to a [Sketchfab "Armored Horse" by naminoff](https://sketchfab.com/3d-models/armored-horse-98c3f1c40a6b422dba76bf5403e0a3d8) (CC BY 4.0, free, 44k tris, medieval/fantasy armor) via its creator's own [Horse-Riding-Simulator](https://github.com/Lakshman-YT/Horse-Riding-Simulator) repo — but the extra actions were **hand-animated in Blender by that developer**, not shipped with the download, so there's no ready-made rich-animation asset to just pull from there
  - Considered as free/CC alternatives: [abhayexe's "Horse Rigged (Game Ready)"](https://sketchfab.com/3d-models/horse-riggedgame-ready-bc64f4ff7966474ca9bacd42fa73a754) (CC BY, free, but low-poly/stylized at 2.9k tris — not more realistic than what we have); more Quaternius horse variants exist on poly.pizza but are almost certainly the same limited animation set as the current model
  - Considered as paid options, not yet vetted for Godot import or license terms: Synty Studios' "POLYGON Horse" (~$4, stylized, on poly.pizza) and a "Realistic Rigged and Animated 3D Horse Model" listing on Fab (price/animation list/license unconfirmed — page blocked automated fetch)
  - Also considered a real Unity Asset Store package, [Stylized Low Poly Animated Horse Pack](https://assetstore.unity.com/packages/3d/characters/animals/mammals/stylized-low-poly-animated-horse-pack-137631) (free, Standard Unity Asset Store EULA) — technically extractable (raw FBX + animation clips import fine into Godot 4.7's native FBX importer, bypassing the Unity-only Animator/prefab parts) but its EULA's terms on non-Unity use weren't confirmed, and it's stylized rather than realistic
  - No clear winner yet — either spend a little on a paid pack and verify it imports cleanly, or hand-animate 1-2 more actions (grazing, rearing) onto the existing CC0 horse

## Phase 6 — Chores / gameplay (lowest priority)

- [ ] Task list matching real farm chores (feeding, turnout, mucking, pasture rotation)
- [ ] Simple time-of-day / task-scheduling loop

## Ideas for later (not scheduled)

- [~] **Walk-a-line placement capture.** **First version done (D-217):** X turns on capture mode. The owner marks points (with the way they face), paths (by hand, or a point every 5 to 50 ft as they walk), closed areas and object notes (the scene node under the crosshair), each with a typed note and a screenshot; Z undoes, Enter finishes, Backspace deletes. Leaving (or 6) saves `capture.json`, `capture.md` and the screenshots to `user://captures/<date-time>/`, off the repo, and copies the Markdown to the clipboard. **Workflow:** capture in the game → paste the Markdown into a Claude Code session with the ask → the session builds from the exact points, lengths, bearings, landmarks and node paths (a path drops straight into a `fence_path.gd` curve). The Markdown has the axes and units, one section per item with its points as a table, and ends with the folder so screenshots can be attached. Still to do from the ideas below: lat/lon (left out on purpose), rectangles, intent fields, snapping, a top-down image, named captures, and the preview mode that loads a capture back and draws it in the world. Ideas gathered before it was built:
  - **Recording:** one key drops a point at the player's feet (or auto-drop every N feet); undo last point; name and end a line. Tag each line as path, closed polygon, single point, or rectangle (two corners plus a width). Record heading at each point, so "stand here facing the front door" gives position and orientation together (the duck house turn, D-156, needed this).
  - **Numbers:** export game-local x/y/z and real-world lat/lon for every point, ground height, and segment lengths and bearings in feet, plus total length and area for closed shapes. Optional snapping to existing fence ends, building corners and roads.
  - **Context for the AI:** nearest-landmark note per point ("12 ft west of the duck house NW corner"), a free-text label per point or line, intent fields (feature type, height, width, solid), and a top-down image with the points drawn on it.
  - **Output and round trip:** JSON to a file and the clipboard, plus a Markdown table for chat; named, versioned captures; a preview mode that loads the JSON back and draws markers in the world to compare against what the AI built. Fences already use `Path3D` points, so a capture could feed `fence_path.gd` directly.
  - **Smaller options:** a live distance-and-bearing measuring tool with no export; a vertical profile for slopes and ramps; a ruler overlay on the minimap.
  - Suggested first version: capture mode, line types, heading, feet-based lengths, game plus lat/lon coordinates, JSON and clipboard export; preview/reload next.

## Fallback

If this becomes too involved before Phase 3's milestone, fall back to a smaller
2D Lemmings-clone project to maintain momentum (see project overview for context).
