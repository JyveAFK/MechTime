# MechTime: build plan

What gets built, in what order, and what the other repos give us. The game itself: [DESIGN.md](DESIGN.md).

Jyve agreed to version one on 30 December 2026. The rest is Claude's suggestion, for Jyve to change.
One branch and pull request per stage; Jyve plays it, then merges. No stage starts before the one ahead of it is merged.

## Version one

One valley, one mech with four arms, one gun, the crane punch, the jetpack and one kind of insect, in one mission: reach the goal and get to the
extraction point. Small scrap is collected and counted. That is stages 0 to 5.

It has to answer one question: **is jetpack in, hit, jetpack out fun?** If not, we change that before adding anything.

Left out on purpose: enemy mechs, shields, repairs and upgrades, the sky crane, big parts, the backup mech, and the other mission types.

## Stages to version one

| Stage | What gets built | Done when |
| --- | --- | --- |
| **0. Project** | Godot 4.8 project, ModelOverride and NoisyTerrain copied in, `/user_models/` in `.gitignore`, `CLAUDE.md`, `CODEMAP.md`, `CREDITS.md`, a check that every script loads | It opens and runs without errors on a fresh copy of the repo. A model put in `user_models/` shows in the game and not in git |
| **1. A valley to stand on** | A seed with a good canyon, flat pads for the goal and extraction, and the shared questions about the ground: how high is it here, how steep, and where does a shot hit it | A test walker crosses the whole valley, also at jetpack speed, with its feet on the ground you see, on cliffs too. It can't walk up a cliff. Shots stop at the ground |
| **2. The mech** | Walking, jogging, dash and jetpack, with fuel. A grey cockpit with working gauges. Mouse and keyboard, and gamepad | Jyve plays it with nothing to shoot and likes moving about. This is the stage to spend time on |
| **3. Hitting things** | Arms that aim, one gun, the crane punch with and without power, energy, targets that take damage, sparks and smoke | Shooting and punching feel heavy, on both kinds of controls |
| **4. Insects** | One kind of insect and its nest. They swarm, climb the ground and attack. Your armour, with damage outside and inside the cockpit | 40 insects at once hold the target speed on Jyve's computer |
| **5. The mission** | Briefing in the cockpit, launch, drop, goal, the fight back, extraction, small scrap, and a result screen. At zero armour you eject, and the mission starts again | It can be played from start to end, and Jyve says whether it is fun |

## After version one

The order can change once version one has been played.

| Stage | What gets built |
| --- | --- |
| **6. The hangar** | Repairs, upgrades and weapon swaps paid with scrap, a second and third gun, and a saved campaign. Built; its prices are in `game/hangar/upgrades/` and `game/weapons/` |
| **7. Big salvage** | Tagging for the sky crane and holding the spot, and big parts carried by a crane arm |
| **8. Enemy mechs** | The first enemy mech, and the insects and mechs fighting each other. Shields |
| **9. Losing your mech** | Ejecting for real, the backup mech, and the race back to your wreck |
| **10. The campaign** | The other mission types, more drop points, fuel depots, a valley that remembers, and more mechs, also with two arms |
| **11. Multiplayer** | Co-op first |

## What the other repos give us

Read on 30 December 2026, NoisyRacer too. Nothing was run for this plan: it rests on their code and notes.

### NoisyTerrain: the valley

**We use:** the ground from a fixed seed, canyons and mesas, clouds with shadows, and `is_ready_around()` to know when the drop can start.

**To solve:**

- **Standing on it works through `get_height()`,** which gives the ground's height anywhere, and not through physics. NoisyRacer rides that way: its
  `MotorbikeController` asks for the height under each wheel, works out the slope from the two, and does its own gravity, take-off and landing. The mech
  does the same with its feet, and so do the insects. It is cheap, needs no loading, and nothing can fall through the ground.
- **What that doesn't cover,** as NoisyTerrain has no physics collision shapes, for ground or for trees:
  - *Cliffs.* A road is smooth, a canyon wall isn't. The mech has to check how steep it is ahead, and slide or stop.
  - *Shots, and lines of sight.* Physics rays don't meet the ground, so these step along their line and compare heights.
  - *Wreckage that tumbles.* It bounces off the height as well, or gets a small patch of real collision, if we ever need it.
- **What is drawn differs from `get_height()`:** the ground is drawn with a point every 2.7 m, and straight in between. Stage 1 measured it: 0.01 m
  on average on gentle ground, but up to 8.7 m at the edge of a cliff. So the game asks its own `Ground` (`game/valley/ground.gd`), which takes
  the height from the same triangles and is within 0.004 m of the picture. It also answers how steep it is and where a shot hits.
- **Enemies, buildings and props** use ordinary physics shapes, as NoisyRacer's barriers do.
- **Hand-made cells are too coarse for a flat pad.** One covers a whole 4096 m cell. Instead, the game gets its own version of
  `NoiseTerrainSettings` that flattens the ground at listed places. The addon is made to be extended like that, and `tree_moisture()` keeps trees off the
  pads the same way.
- **Moving the world's origin** happens past 8192 m. The valley can be chosen near the middle and is much smaller than that, so we switch it off
  (`shift_distance` 0) and avoid a whole class of physics bugs.
- **Canyons only form in dry land,** so there are few trees in them. That helps the speed.

### ModelOverride: your models

**We use:** `ModelSlot` nodes in scenes and `ModelOverride.instantiate(id)` from code, with the Models dock to choose files.

**What it means for us:**

- **A mech is several slots, not one.** The red mech's pieces are separate already, so they fit this: body,
  legs, each arm, each weapon. The game's code moves the joints and the models only hang on them, so any model works without
  the code knowing its skeleton.
- **`dicAttach` puts a node on a marker once, and it doesn't follow** a marker that moves on its own afterwards. So the points where shots and smoke start are kept
  inside the arm's slot, and read with `get_marker()`.
- **Models are expected** in metres, facing -Z, with their origin at the base. For an arm, the "base" is its joint. The dock can correct scale, place and turn.
- **Exported games contain your models** unless `user_models/*` is filtered out in the export preset. A public test build should filter them out.

First ids: `mech/junker/body`, `mech/junker/legs`, `mech/junker/arm_left`, `mech/junker/arm_right`,
`mech/junker/crane_left_upper`, `..._lower` and `..._fist`, the same for `crane_right`, `mech/junker/cockpit`, `weapon/autocannon`, `insect/swarmer`, `insect/nest`, `prop/fuel_drum`, `prop/extraction_pad`.

### The others

| Repo | Use | When |
| --- | --- | --- |
| NoisyRacer | An example to learn from: moving over this terrain, and a game with both addons in it | Stages 1 and 2 |
| WebSDFCloud | Its moving dust wall as a storm that crosses the valley and hides you, and its smoke for smoke screens. Tested by its author only in Compatibility | After version one |
| NoisyServer | Live rooms for co-op | Stage 11 |
| NoisyWater | Nothing yet: canyon floors are always dry. A flooded valley could use it | Maybe later |

## How the code is set up

- Godot 4.8 stable. The coding rules are the ones from the other repos: camelCase with a type prefix, types always written out, no `:=`, British spelling, and
  `CODEMAP.md` kept up to date. Stage 0 writes them into `CLAUDE.md`.
- The other repos' addons are copied in at the same paths and not changed here. A fix goes to their own repo first.
- The WorldEnvironment is a scene node that Jyve sets up. Code never makes or changes it.
- Numbers to tune (speeds, fuel, damage) are in resources, so they can be changed in the inspector without touching code.
- Damage goes through one place. What the player presses is kept apart from what the mech does. Both make multiplayer and VR easier later.
- Heavy graphics effects each have a switch, in one settings script from stage 1 on, and are measured on and off when they go in.
- Slow work, such as building the valley, shows what it is doing and how far it is.
- Tests are scripts in `tools/`, run without a display where possible.

## First numbers to try

Guesses to start tuning from.

| | |
| --- | --- |
| Height of the mech | 10 m |
| Walk, jog | 7 m/s, 14 m/s |
| Full tank | 6 seconds of flight |
| Short hop or dash | 10% of the tank |
| Tank refills on the ground | in 25 seconds |
| Energy refills | in 5 seconds, starting 1 second after its last use |
| Punch reach | 12 m |
| Powered punch | twice the damage, for a third of the energy bar |
| Insects at once | 40 |

Stage 2 added the numbers that this table lacks, such as how fast the mech gets going, the hop and the dash. They are in `game/mech/junker.tres`, and that file counts from then on.
Stage 4 put the insect's numbers in `game/insects/swarmer.tres`, the mech's armour in `junker.tres`, and how many insects there are on the nests and the `Swarm`.
Stage 5 put the mission's numbers and texts in `game/mission/mission_one.tres`: the drop's height, how many insects come on the way back, and how long the carrier takes.
Stage 3 did the same for energy, aim and punches, and put the gun's numbers in `game/weapons/autocannon.tres`.

## What could go wrong

| Risk | What we do about it |
| --- | --- |
| Feet or shots don't match the ground you see, on cliffs above all | Stage 1 measures it, before anything is built on it |
| The jetpack isn't fun | Stage 2 is only about moving, and Jyve decides when it is right |
| Swarms are too slow | Insects follow the ground without physics, and are measured in stage 4 with 40 at once |
| Licensed models reach GitHub | The folder is ignored by git from stage 0, scenes use ids only, and pictures show placeholders |
| Web or VR gets closed off unnoticed | From stage 2 on, each stage is also opened in Compatibility on the desktop. That needs no web export |
