# Code map

Where things are. The game: [DESIGN.md](DESIGN.md). What gets built when: [PLAN.md](PLAN.md). Rules for the code: [CLAUDE.md](CLAUDE.md).

## `game/`

- `main.tscn` + `main.gd`: the main scene, for now only a view to show that everything works: the terrain, a sun, and a fuel drum in front of a still
  camera. The script puts drum and camera on the ground and shows the loading. Stage 1 replaces this with the valley.
  It has no WorldEnvironment, which is Jyve's to add.
- `props/fuel_drum.tscn`: a `ModelSlot` with the id `prop/fuel_drum`, and its grey placeholder.

## `tools/`

- `check_scripts.gd`: loads every script, shader and scene, and exits with code 1 if one fails.
  `godot --headless --path . -s tools/check_scripts.gd` (on a fresh copy, run `godot --headless --path . --import` first)

## `addons/` (copies, not changed here)

| Folder | From | Commit |
| --- | --- | --- |
| `noise_terrain/` | [NoisyTerrain](https://github.com/JyveAFK/NoisyTerrain) | `ca8dbf8` |
| `model_override/` | [ModelOverride](https://github.com/JyveAFK/ModelOverride) | `d707189` |

To update one, replace its folder with the newer one and change the commit here. Each repo's own CODEMAP.md says what is in it. ModelOverride's plugin
is switched on in `project.godot` for the Models dock; NoisyTerrain has no plugin.

## Your own models

Put a model at `user_models/scenes/<id>.glb`, such as `user_models/scenes/prop/fuel_drum.glb`, or choose one in the Models dock. The game then shows it
instead of the placeholder. Git ignores the whole folder.

| Id | Where | Size of the placeholder |
| --- | --- | --- |
| `prop/fuel_drum` | `game/props/fuel_drum.tscn` | 2 m tall, 1.5 m across, origin at the base |

An id made from code with `ModelOverride.instantiate()` also needs a line in `model_placeholders.cfg`, which the dock writes. There are none yet.
