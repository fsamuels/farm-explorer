# Contributing

This project follows the shared process standard in
[`fsamuels/sdlc-standards`](https://github.com/fsamuels/sdlc-standards) (the `sdlc`
plugin, full adoption). It defines branch naming, documentation organization, and
the docs-before-PR gate — see that repo rather than a local restatement.

Wired via `.claude/settings.json` (`extraKnownMarketplaces` + `enabledPlugins`), with
`scripts/ensure-sdlc-plugin.sh` vendored as a `SessionStart` self-heal in case the
plugin doesn't auto-install (see
[`docs/packaging.md`](https://github.com/fsamuels/sdlc-standards/blob/main/docs/packaging.md#known-gap-intermittent-auto-install-failure)
in that repo). When the plugin is already installed, the same script also runs
`claude plugin marketplace update` and `claude plugin update`, so every session start
pulls the latest `sdlc` version (applied on the next restart or `/reload-plugins`).

## What's local to this project

- **Docs stay flat under `docs/`** — four small planning files, plus the decision log
  at the standard's fixed path (`docs/project/decisions.md`). No full
  `product/`/`technical`/`project` split yet; revisit past ~5 files per topic area
  per the standard's own threshold.
- **No link checker yet** — docs don't meaningfully cross-reference each other yet.
  Add one (per `documentation.md#link-integrity-is-enforced-not-hoped-for`) once they do.
- **Engine is Godot 4** — see [`docs/engine-decision.md`](docs/engine-decision.md).
  No build/lint tooling or CI is wired up yet (no headless-export check). There are
  headless test scripts under `project/tests/` (D-93); run them from `project/`
  after the editor has imported assets once (`godot --headless --import`):

  ```
  godot --headless -s res://tests/test_map_math.gd
  godot --headless -s res://tests/test_map_scene.gd
  godot --headless -s res://tests/test_time_of_day.gd
  godot --headless -s res://tests/test_weather.gd
  godot --headless -s res://tests/test_night_sky.gd
  godot --headless -s res://tests/test_night_lights.gd
  godot --headless -s res://tests/test_compass_strip.gd
  godot --headless -s res://tests/test_wall_layout.gd
  godot --headless -s res://tests/test_shop.gd
  godot --headless -s res://tests/test_bunker.gd
  godot --headless -s res://tests/test_house_interior.gd
  godot --headless -s res://tests/test_vehicle.gd
  godot --headless -s res://tests/test_transport.gd
  godot --headless -s res://tests/test_parked_cars.gd
  godot --headless -s res://tests/test_hud.gd
  godot --headless -s res://tests/test_horizon.gd
  godot --headless -s res://tests/test_terrain.gd
  godot --headless -s res://tests/test_water.gd
  godot --headless -s res://tests/test_fountain.gd
  godot --headless -s res://tests/test_pond_trees.gd
  godot --headless -s res://tests/test_fruit_bins.gd
  godot --headless -s res://tests/test_rainier_cherry.gd
  godot --headless -s res://tests/test_weather_tour.gd
  godot --headless -s res://tests/test_paddock_gates.gd
  godot --headless -s res://tests/test_season.gd
  godot --headless -s res://tests/test_swim.gd
  godot --headless -s res://tests/test_duck_house.gd
  godot --headless -s res://tests/test_fire.gd
  godot --headless -s res://tests/test_world.gd
  godot --headless -s res://tests/test_toast.gd
  godot --headless -s res://tests/test_capture.gd
  godot --headless -s res://tests/test_release_notes.gd
  godot --headless -s res://tests/test_decisions.gd
  ```

  Each prints `OK` and exits 0, or prints the failures and exits 1. The scene test
  also logs a pre-existing `Animation not found: Jump_Loop` error from player.gd
  under the headless renderer; it doesn't affect the result.

## Where the process differs from this repo's day-to-day

Nowhere yet — this project has no code, so nothing has had a chance to diverge.
Anything that does diverge gets reconciled per the standard's own guidance
(routed upward if it's a guess, answered locally if it's been run — see
[`README.md#applying-this-to-a-project`](https://github.com/fsamuels/sdlc-standards#applying-this-to-a-project)
in that repo).
