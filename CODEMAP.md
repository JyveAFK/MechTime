# Code map

Where things are. The game: [DESIGN.md](DESIGN.md). What gets built when: [PLAN.md](PLAN.md). Rules for the code: [CLAUDE.md](CLAUDE.md).

## `game/`

- `main.tscn` + `main.gd`: the main scene: loads the valley, marks its pads, puts everything on its ground and starts the mission. Its keys for trying things out
  are at the top of the script. It has no WorldEnvironment, which is Jyve's to add.
- `graphics_switches.gd` (`GraphicsSwitches`): every heavy graphics effect with its own switch. A new effect gets its switch here and a line in
  `DIC_SWITCHES`, which gives it a key in the main scene.
- `props/fuel_drum.tscn`, `props/extraction_pad.tscn`: `ModelSlot`s with their grey placeholders.

**`hangar/`**

- `hangar.gd` (`Hangar`): what happens between missions: repairs, upgrades, guns, and giving the mech its numbers. What is for sale is in the lists on the `Hangar` node in
  `main.tscn`. **To add an upgrade:** a new `.tres` in `upgrades/` and a place in that list; no code.
- `campaign.gd` (`Campaign`): what is kept between missions, and saving it. The file is `user://campaign.cfg`, set in `main.gd`; the tools never use it.
- `upgrade.gd` (`Upgrade`) + `upgrades/*.tres`: **every price and number of the upgrades**.
- `hangar_screen.gd` (`HangarScreen`): the hangar's page on the cockpit's screen. Its labels are in `mission_screen.tscn`.

**`mission/`**

- `mission_one.tres` + `mission_plan.gd` (`MissionPlan`): **every text and number of the mission**: briefing, drop, insects on the way back, carrier, ejection.
- `mission.gd` (`Mission`): the steps from briefing to result, when the hangar is open, and what each asks of the mech, the carrier and the cockpit's screen. Its `Stage` says where it is.
- `carrier.tscn` + `carrier.gd` (`Carrier`): the flying carrier: holds the mech, flies off, comes to fetch it.
- `scrap_field.gd` (`ScrapField`): all small scrap: heaps, what insects and nests leave, and collecting it. The heaps stand under `Heaps` in `main.tscn`: only their x
  and z count. `scrap.tscn`: one piece.
- `wreck.tscn`: the wreck at the goal. It is solid.

**`combat/`**

- `battle.tscn` + `battle.gd` (`Battle`): flies the shots, finds what a line or a fist meets, and **deals out all damage** (`deal()`). `hit.gd` (`Hit`) is one
  thing hitting another.
- `armour.gd` (`Armour`): how much something can take. **To make a thing that can be hit:** a physics body with an `Armour` node under it, on one of the
  physics layers named in `Battle`: solid things, insects or mechs. The player's shots don't meet mechs yet.
- `battle_effects.gd` (`BattleEffects`): sparks, dust, fire, smoke and goo. The particles themselves are in `battle.tscn`.
- `practice_target.tscn` + `practice_target.gd` (`PracticeTarget`): something to practise on at the drop. Placed under `Targets` in `main.tscn`.

**`insects/`**

- `swarmer.tres` + `insect_stats.gd` (`InsectStats`): **every number of the insect**: speed, sight, leap, bite. `swarmer.tscn` + `insect.gd` (`Insect`): one insect
  and what it does.
- `swarm.gd` (`Swarm`): makes, moves and reuses all of them, and decides how many attack at once. **What they attack is its `nodPreyArray`**: any physics body with an
  `Armour`, so enemy mechs can join it later.
- `insect_nest.tscn` + `insect_nest.gd` (`InsectNest`): sends them out until it is destroyed. The nests stand under `Nests` in `main.tscn`: only their x and z count.

**`weapons/`**

- `autocannon.tres`, `scattergun.tres`, `rocket_launcher.tres` + `gun_stats.gd` (`GunStats`): **every number of the guns**, their prices too. Each has a `.tscn` with its model.

**`mech/`**

- `mech.tscn` + `mech.gd` (`Mech`): the player's mech: walking, jogging, dash, jetpack and fuel. Does what its orders ask, and says `stepped`, `landed` and `dashed`.
- `junker.tres` + `mech_stats.gd` (`MechStats`): **every number of how it moves**, its energy, aim, punches and armour, to tune in the inspector.
- `mech_orders.gd` (`MechOrders`): what a mech is asked to do. `player_input.gd` (`PlayerInput`): fills it in from the keys, mouse and gamepad. Which key does what is in
  Project Settings > Input Map; the mouse's and stick's speed is on the `PlayerInput` node in `main.tscn`.
- `mech_dust.gd` (`MechDust`): dust from its feet and jetpack.

**`mech/damage/`**

- `mech_damage.gd` (`MechDamage`): marks, smoke and fire outside. The marks are `Decal`s in `junker_arms.tscn`, in the groups `marks_left` and `marks_right`; their
  pictures are `scratches.png` and `scorch.png`.

**`mech/arms/`**

- `junker_arms.tscn` + `mech_arms.gd` (`MechArms`): the four arms: what the pilot looks at, turning the guns there a little late, and firing and punching as ordered.
- `gun_arm.gd` (`GunArm`): one arm with a gun, and the rounds in it. `fit()` gives it another. `crane_arm.gd` (`CraneArm`): one punching arm, with its shoulder, elbow and fist.
- `crosshair.tscn` + `crosshair.gd` (`Crosshair`): the ring where you look and the dot where the guns point. Drawn by `crosshair.gdshader`.

**`mech/cockpit/`**

- `cockpit.tscn` + `cockpit.gd` (`Cockpit`): the room round the player's eyes: sways with the mech's weight (its numbers are in the inspector) and feeds the gauges.
- `mission_screen.tscn` + `mission_screen.gd` (`MissionScreen`): the screen that folds down for the briefing, the hangar and the result, and the line of text on the dashboard.
  `mission_map.gd` (`MissionMap`): the map on it.
- `cockpit_damage.gd` (`CockpitDamage`): the red light where you are hit, cracks (`crack.gdshader`), sparks, smoke and gauges that drop out.
- `dial.tscn` (`CockpitDial`), `bar.tscn` (`CockpitBar`), `compass.tscn` (`CockpitCompass`): the gauges, each with its script.

**`valley/`**

- `valley_one.tres`: the campaign's valley: seed, canyon size, pads (drop, goal, extraction) and the route along its floor. Change the valley here.
  `ValleySettings` also answers which way the route goes from one place to another, and how far that is.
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
- `mech_test.gd`: how the mech moves, what its fuel does, and that keys and gamepad reach it, on made-up ground. Takes seconds. Run it after a change to `mech/`.
- `combat_test.gd`: aiming, guns, punches, energy and targets, on made-up ground. Takes seconds. Run it after a change to `combat/`, `weapons/` or `mech/`.
  `godot --headless --fixed-fps 60 --path . -s tools/combat_test.gd`
- `insect_test.gd`: nests, hunting, leaping, cliffs, how long a mech lasts among 40, and what damage shows. Takes seconds. Run it after a change to `insects/`,
  `mech/damage/` or `mech/cockpit/`. `godot --headless --fixed-fps 60 --path . -s tools/insect_test.gd`
- `mission_test.gd`: the mission's steps, buttons, scrap and losing the mech, on flat ground. Takes seconds. Run it after a change to `mission/` or `main.tscn`.
  `godot --headless --fixed-fps 60 --path . -s tools/mission_test.gd`
- `hangar_test.gd`: prices, repairs, upgrades, guns, saving, and how the new guns shoot. Takes seconds. Run it after a change to `hangar/` or `weapons/`.
  `godot --headless --fixed-fps 60 --path . -s tools/hangar_test.gd`
- `mission_run.gd`: a simple pilot plays the whole mission in the real valley, and prints how it goes. Takes under a minute. Run it after a change to the mission, the insects' or
  the mech's numbers. `godot --headless --fixed-fps 60 --path . -s tools/mission_run.gd`
- `fight_compare.gd`: two simple pilots fight the same insects, one backing away and one diving in and out, and it prints what each gets out of it. Takes half a minute. Run it after a change to
  the numbers of the insects, the jetpack, punches or dives. `godot --headless --fixed-fps 60 --path . -s tools/fight_compare.gd`
- `mission_shots.gd`: saves pictures of the mission's steps on plain ground (needs a display). Takes two minutes without a graphics card.
- `insect_shots.gd`: saves pictures of insects, a nest and a damaged mech on plain ground (needs a display). Takes a minute without a graphics card.
- `combat_shots.gd`: saves pictures of guns, punches and blasts on plain ground (needs a display). Takes a minute without a graphics card.
- `mech_shots.gd`: saves pictures of the cockpit and the dust on plain ground (needs a display). Takes seconds.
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
| `mech/junker/cockpit` | `game/mech/cockpit/cockpit.tscn` | 1.8 m wide, 1.9 m tall. Its origin is the pilot's **eyes**, not the base. Empties called `GaugeSpeed`, `GaugeHeight`, `GaugeFuel`, `GaugeEnergy`, `GaugeArmour`, `GaugeRounds` and `GaugeCompass`, facing +Z, move the gauges to where you want them. `GaugeStatus` does so for the line of text, and `ScreenMission` for the screen: it is the middle of its upper edge |
| `mech/junker/arm_left`, `arm_right` | `game/mech/arms/junker_arms.tscn` | 2.3 m long. Its origin is the **shoulder**, and it points to -Z. An empty called `Hand` says where the gun goes |
| `mech/junker/crane_left_upper`, `crane_right_upper` | the same | 6.5 m from the shoulder (origin) to the elbow, along -Z |
| `mech/junker/crane_left_lower`, `crane_right_lower` | the same | 7.5 m from the elbow (origin) to the wrist, along -Z. Other lengths: `fltUpper` and `fltLower` on the crane |
| `mech/junker/crane_left_fist`, `crane_right_fist` | the same | About 2.5 m. Its origin is the wrist |
| `weapon/autocannon` | `game/weapons/autocannon.tscn` | 4 m long, along -Z. Its origin is where the hand holds it. An empty called `Muzzle` is where shots come out |
| `weapon/scattergun` | `game/weapons/scattergun.tscn` | 3.2 m long, otherwise like the autocannon |
| `weapon/rocket_launcher` | `game/weapons/rocket_launcher.tscn` | 2.9 m long, otherwise like the autocannon |
| `insect/swarmer` | `game/insects/swarmer.tscn` | About 4.5 m long and 2.5 m tall, facing -Z, origin at the base. If it has an animation, choose the walk in the dock; the game sets its pace |
| `insect/nest` | `game/insects/insect_nest.tscn` | 11 m across, 10 m tall, origin at the base. Put some of it below the origin, as the ground slopes |
| `prop/carrier` | `game/mission/carrier.tscn` | 34 m long, 56 m wide with its rotors, facing -Z. Its origin is where the feet of the mech are that hangs in it, 20 m under the roof. Leave the front and the bottom open |
| `prop/wreck` | `game/mission/wreck.tscn` | About 18 m wide, 30 m long and 19 m tall, origin at the base. Its solid box is 18 x 9 x 30 m, `Shape` in the scene |
| `prop/scrap` | `game/mission/scrap.tscn` | About 1.5 m, origin at the base. There are up to 180, so keep it simple |
| `prop/practice_target` | `game/combat/practice_target.tscn` | 7 m tall, 3 m across, origin at the base |

An id made from code with `ModelOverride.instantiate()` also needs a line in `model_placeholders.cfg`, which the dock writes. There are none yet.
