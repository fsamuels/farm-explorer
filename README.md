# Farm Sim — Explorable Digital Model of Reign Cloud Ranch

A first-person explorable 3D model of a real horse boarding farm in Touchet, WA,
built from drone survey data. Long-term goal: add buildings, animals, chores/tasks,
and light gameplay — in that order.

## Status

Engine chosen: Godot 4 (see [docs/engine-decision.md](docs/engine-decision.md)).
Project skeleton is in [`project/`](project) — a walkable first-person controller
(F or the mouse wheel switches to a third-person view of the player character, D-89/D-91;
M opens a full-screen map with labeled buildings, a waypoint, your trail and an X / Z coordinate grid, D-93/D-97, and a double-click on a building teleports you to just outside its front door, D-118;
T cycles the time of day through day, sunset, dusk, night, dawn and sunrise, D-94–D-96,
and a clock (running from the start, Y pauses it) that advances it on its own, with a small top-right time estimate, D-99/D-103, under a sky with a sun and moon disc, real stars, a Milky Way, constellation lines and names (N), the planets and shooting stars, a moon in today's real phase that rises and sets (or held full, or never, your choice), D-104/D-110/D-120/D-123/D-214, and a sky menu (G, or the icon under the minimap) that picks the time of day, weather, moon and shooting stars directly, D-110;
windows glow and lamps by the doors come on as it gets dark, D-215, and a compass strip across the top of the screen shows which way you face, D-216;
C opens a What's New window with the changelog and the game's size, D-130;
a small Things to Do list shows at the start in place of the F1 controls and tucks away after 2 s of moving; H opens the full Things to Do card (burn the ditch, open the weir, paddle, drive the Cub Cadet, drive a car) with drawn icons, stars, buttons that teleport you there and ticks that are saved, D-167/D-168;
R cycles the weather through clear, drizzle, rain, downpour, thunderstorm, light and heavy fog, smoke haze and heavy smoke, snow, heavy snow, a rainbow and the northern lights, with wet ground, puddles and settling snow, D-95/D-99/D-101/D-102/D-105;
the Shop is walk-in — blue corrugated walls, windows, and an entry door, roll-up garage door and sliding barn door you open with E, D-98 — and so are Sally's House, the Back Barn (D-123) and the Front Barn, Sally's House one big room for now (D-115) and the Front Barn an open pole barn with posts, stalls, a tack room and cubbies (D-121), shaped and textured from a photo of its north end, which is also where the map teleport puts you (D-125);
the Triumph TR6, BMW 2002 tii and the Front Barn's yellow Cub Cadet 550 UTV can be driven — E to get in or out, W/S gas and brake, A/D steer, Space handbrake, D-106, and B tips the UTV's dump bed, D-127),
holding Ctrl is a super sprint and the map (M) also teleports you to named transport points in the back pastures, D-131 and D-139, and likewise to the three driveable vehicles, which the map also shows, D-144,
two off-white fruit picking bins stand on their footprints in the drone photo, each with a 5 ft post and a black 90 lb hay bag leaning on it at 45 degrees, D-212/D-213,
the pond's east two-thirds follow its real shoreline, fitted to drone photos (a bowl at the east end, a thin channel and a middle lobe), D-210,
a floating fountain plays in the pond's middle lobe, with five spray patterns and lamps in nine colours and six light patterns, run from a Fountain section in the sky menu (G), D-202,
trees ring the pond where the drone imagery shows them: a dozen big Pacific willows, a crowded wall of tall single-stalk willows round most of the banks, Russian olives along the east arm, and a conifer, a tree in fall colour and a dead snag in the west lobe, D-203/D-204, and a Rainier cherry in fruit stands south of the barn, D-205,
three swinging gates open the paddocks' west fence, D-206,
a weather station tour (V, or the Things to Do card) puts a Davis/Ambient-style station at each of the five best places on the farm for one, best first, takes you to each in turn on a 20 s timer and says why, with ← → to step, ↓ to pause and V to end, D-209,
X turns on capture mode for marking what to build or fix next (see below), D-217,
and the irrigation ditch can be burned — 1 takes out a propane torch, hold the left mouse button to burn, with a wind-driven fire, tall dry grass and the "Burn the Ditch" quest, D-156,
the real parcel boundary and (approximate) building footprints, and a ground
plane textured with public NAIP aerial imagery as a stand-in for the real
drone-derived orthomosaic (Phase 1). See
[docs/implementation-plan.md](docs/implementation-plan.md).

## Capture mode: telling an AI what to build

The quickest way to ask for a change at an exact spot is to walk to it in the game.
Press **X** for capture mode (a panel at the right lists its keys), then mark each thing:

| Key | Does |
| --- | --- |
| **1 / 2 / 3** | Mark a **point** (one spot and the way you face: "a bench facing the pond"), a **path** ("a fence along here") or an **area** ("a garden bed"); a path or area in progress is finished first |
| **Q** | Drop a point where you stand (a point item finishes at once) |
| **5** | Auto-drop a path point every 5, 10, 25 or 50 ft as you walk, or off |
| **Z** | Undo the last point |
| **Enter** | Finish the item and type its note (the game pauses while you type) |
| **4** | Note whatever is under the crosshair, by its scene node: "this gate swings the wrong way" |
| **Backspace** | Delete the item being marked, or else the last finished one |
| **6** | Save and copy now; **7** opens the captures folder |
| **X** | Leave capture mode: it saves and copies everything marked |

Walking, driving and looking work as usual. Each item gets a screenshot. Saving writes
`capture.json`, `capture.md` and the screenshots to a new
`captures/<date-time>/` folder in the game's user data (on Windows
`%APPDATA%\Godot\app_userdata\Farm Explorer\captures`, on macOS
`~/Library/Application Support/Godot/app_userdata/Farm Explorer/captures`), never the
repo, and copies `capture.md` to the clipboard.

Then paste it into a Claude Code session with what you want done. The Markdown stands on
its own: one section per item with its type and note, its points as a table (x, ground y
and z in game metres, the bearing you faced), each leg's length in feet and bearing, the
total length and area, the nearest building corner in words ("12 ft W of Back Barn NW
corner") and, for an object note, the node path and the surface hit. It ends with the
folder path, so you can attach the screenshots too. A path's points are in order, ready
to become a `Path3D` fence (`fence_path.gd`).

## Goals (priority order)

1. Recognizable, accurately-scaled terrain and property layout
2. Placeholder buildings and fences at correct positions
3. First-person walking exploration
4. Detail pass: textures, vegetation, lighting, hero buildings
5. Animals (static, then simple movement)
6. Chores/task systems (gameplay — lowest priority)

## Non-goals (for now)

- Full photorealism
- Any gameplay/scoring systems
- Multiplayer

## Repo layout

See [docs/repo-structure.md](docs/repo-structure.md).

## Docs

| Document | Contents | Changes |
| --- | --- | --- |
| [docs/implementation-plan.md](docs/implementation-plan.md) | Phased build plan, engine-agnostic | As phases complete or reorder |
| [docs/drone-capture-plan.md](docs/drone-capture-plan.md) | Drone flight + processing plan for Phase 0 | Rarely, once capture happens |
| [docs/engine-decision.md](docs/engine-decision.md) | Godot vs Unity vs Unreal tradeoffs | Once, when the engine is chosen |
| [docs/parcel-data.md](docs/parcel-data.md) | Confirmed parcel facts (ID, acreage, boundary source) and how the boundary GeoJSON was obtained | As real GIS/survey data lands |
| [docs/repo-structure.md](docs/repo-structure.md) | Repo layout reference | Rarely, when layout changes |
| [docs/credits.md](docs/credits.md) | Attribution for third-party assets that require it (CC-BY etc.) | Whenever a non-CC0 asset is added |
| [docs/distribution.md](docs/distribution.md) | How to export a Web build and publish it to itch.io | As export/publishing steps change |
| [CHANGELOG.md](CHANGELOG.md) | Customer-facing "what's new" highlights, newest first; shown in the game's What's New window (C) | Every player-visible change, with a one-line summary (see CLAUDE.md) |
| [docs/easter-eggs.md](docs/easter-eggs.md) | Hidden things in the game, found and planned | When an easter egg is found or added |
| [docs/project/decisions.md](docs/project/decisions.md) | Append-only decision log | Every decision |

## Process

This project follows the shared SDLC standard from
[`fsamuels/sdlc-standards`](https://github.com/fsamuels/sdlc-standards) — see
[CONTRIBUTING.md](CONTRIBUTING.md).
