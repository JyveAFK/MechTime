# Code map

Where things are. The game: [DESIGN.md](DESIGN.md). What gets built when: [PLAN.md](PLAN.md). Rules for the code: [CLAUDE.md](CLAUDE.md).

## `game/`

- `main.tscn` + `main.gd`: the main scene: loads the valley, marks its pads, and puts the test walker down at the drop. Its keys are at the top of
  the script. It has no WorldEnvironment, which is Jyve's to add.
- `graphics_switches.gd` (`GraphicsSwitches`): every heavy graphics effect with its own switch. A new effect gets its switch here and a line in
  `DIC_SWITCHES`, which gives it a key in the main scene.
- `walker/test_walker.gd` (`TestWalker`): what the player presses, for walking about until the mech replaces it in stage 2.
- `props/fuel_drum.tscn`, `props/extraction_pad.tscn`: `ModelSlot`s with their grey placeholders.

**`valley/`**

- `valley_one.tres`: the campaign's valley: seed, canyon size, pads (drop, goal, extraction) and the route along its floor. Change the valley here.
- `valley_settings.gd` (`ValleySettings`) and `valley_pad.gd` (`ValleyPad`): NoisyTerrain's settings plus bumps, flat pads without trees, and the route.
- `valley_ground.tres`: the detailed ground near the player: which surfaces there are and where. From NoisyTerrain's demo.
- `ground.gd` (`Ground`): **ask this about the ground**, not physics and not `NoiseTerrain.get_height()`: height, steepness, where a line hits. It matches what
  is drawn, up to about 400 m from the camera.
- `ground_mover.gd` (`GroundMover`): moves anything with feet: walking, flying, landing, stopping at cliffs, sliding down them.
- `pad_marker.tscn` + `pad_marker.gd` (`PadMarker`): the tall light and name on a pad.

## `tools/`

- `check_scripts.gd`: loads every script, shader and scene, and exits with code 1 if one fails.
  `godot --headless --path . -s tools/check_scripts.gd` (on a fresh copy, run `godot --headless --path . --import` first)
- `valley_test.gd`: the pads, the ground against what is drawn, crossing the valley, cliffs, flying and shots. Takes about a minute. Run it after a change to
  `valley/` or an update of NoisyTerrain, whose way of splitting squares `Ground` copies.
- `valley_map.gd`: draws the valley from above with a grid, for finding places in it.
- `valley_shots.gd`: saves pictures from fixed spots in the valley (needs a display).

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
| `prop/extraction_pad` | `game/props/extraction_pad.tscn` | 40 m across, 0.2 m tall, origin at the base. Keep it flat: feet stand on the ground under it |

An id made from code with `ModelOverride.instantiate()` also needs a line in `model_placeholders.cfg`, which the dock writes. There are none yet.
