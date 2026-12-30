# MechTime

- Read [CODEMAP.md](CODEMAP.md) first to find the right files. The game is in [DESIGN.md](DESIGN.md), what gets built when in [PLAN.md](PLAN.md).
- Any PR that adds, moves, renames or repurposes a script must update CODEMAP.md.
- Never push to `main`. One branch and pull request per stage; Jyve plays it and merges.
- Godot 4.8 stable.

## Models and licences

- This repo is public. Licensed models live in `user_models/` on Jyve's computer, which git ignores. Never commit anything from it, or a picture that
  shows one.
- Scenes and scripts use ModelOverride ids and never a path in `user_models/`. Every id has a placeholder of simple shapes in the repo.
- Anything made by others that comes in goes in [CREDITS.md](CREDITS.md).

## Code

- camelCase with a type prefix: `intSlot`, `fltSpeed`, `bolReady`, `strName`, `vc2Corner`, `vc3Position`, `dicSlots`, `colTint`, `nodTerrain`,
  `resLayer`, `objBaker`. Arrays end in `Array` (`intSlotArray`). Private ones start with an underscore (`_dicSlots`).
- Functions and signals keep Godot's style (`snake_case`).
- Types are always written out, never `:=`. No integer divisions.
- British spelling, tabs, and `##` comments on scripts and exports.
- `addons/` holds copies from other repos. Don't change them here: a fix goes to its own repo first, and is then copied in again.

## The game

- Never create or change the WorldEnvironment, in code or in a scene file. It is a scene node that Jyve sets up.
- Slow work shows its stage and how far it is, on screen and in the console.
- Ask Jyve before making a web export.

## Before a pull request

`godot --headless --path . --import`, then `godot --headless --path . -s tools/check_scripts.gd`, then run the game and read its output for errors.
