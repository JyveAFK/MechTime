# MechTime: design

A first-person mech game. You sit in the cockpit of a dieselpunk junk mech, drop into a valley, jetpack into a fight, shoot and
punch, jetpack out again, and haul home whatever you can salvage.

How and in what order it gets built: [PLAN.md](PLAN.md).

**How to read this:** everything under **Decided** is Jyve's (30 December 2026). Everything under **Suggested** is Claude's, and is not
agreed until Jyve says so. All numbers are suggestions, to be tuned by playing.

## The game in short

**Decided**

- First person, in the cockpit. Medium-paced arcade: mechs jog at a reasonable speed. Not anime-fast, not slow and lumbering
  (slow heavy ones may come later, as enemies).
- The rhythm of a fight: jetpack in, shoot and punch, jetpack out.
- It is all about the salvage. Style: dieselpunk junk mechs.
- Solo campaign first. Multiplayer later.

**Suggested**

- The test for every feature: does it make diving in, getting out, or hauling salvage home more interesting? If not, it waits.

## A mission from start to end

**Decided**

1. You start in the mech, pull up the briefing, read it, accept, and hit launch.
2. You are dropped into the valley from a carrier: a land carrier, a flying carrier or a rocket drop pod.
3. You fight insects and enemy mechs to reach the goal.
4. Missions are one of: reach a place, kill one particular enemy, kill a number of enemies, defend a place for some time, or fetch an item
   and fight back to the extraction point.

**Suggested**

- Every type ends at an extraction point, and reaching the goal stirs up the valley. So the way back is always a fight, with salvage at stake.
- The briefing shows on the cockpit's own screens, not on a menu over the picture.
- A mission takes 10 to 15 minutes. The first one is shorter: a simple test pilot that never stops takes about six.
- The first mission (stage 5): you hang in a flying carrier 220 m above the drop, and see the valley through its open front. The briefing folds down from the cockpit's
  roof, with a map. Launch lets go of the mech, and the jetpack brakes the fall. A hard landing does no damage.
- The goal is the wreck of another carrier. Reaching it wakes its beacon, and from then on groups of insects come out of the ground ahead of you.
- Stepping on the extraction pad calls the carrier, which takes 18 seconds. It waits for you, and pulls you up once you are on the pad.
- The compass points along the valley and not through the cliffs, and says how far it is that way.

## The mech

**Decided**

- Jetpack **fuel** and **energy** are two separate bars.
- Fuel is limited. It comes back slowly on the ground, and drums and wrecks top it up. Certain places give a full refill before a big fight.
- Energy is used by attacks and shields, and rebuilds by itself.
- The punch has two strengths: without energy, and powered, which uses energy and does more damage.
- Tap for a plain punch, hold for a powered one. If the arm holds a weapon, a tap may be a light tap with the fist, and a hold a powered swing or shot with
  the held weapon.
- **Armour** is one simple bar; parts don't break off. Damage shows as decals on areas of the mech, with smoke and fire, and inside the
  cockpit too.
- Some mechs have four arms, others don't. One option is a red, scrap-built walker with two normal arms, plus two long yellow crane arms from
  its back that end in fists of scrap.

**Suggested**

- A short hop or dash costs little fuel and a long flight empties the tank, so the jetpack is fun at any fuel level.
- Landing on insects squashes them (built in stage 4).
- Going in has to pay, or backing away while shooting is the best way to fight, as it was when Jyve first played the mission. So a dash in the air while looking down is a **dive** to
  the place under the crosshair, and every insect crushed by feet or fists gives back 15% of the tank and leaves 3 pieces of scrap, not 1. Diving kills faster than backing away, and
  costs more armour.
- With the energy bar empty you can always still punch.
- The first gun, the autocannon, uses a little energy for each shot. When the bar is empty the guns wait until a fifth of it is back.
- A powered punch waits for as long as the button is held, so you can fly in with it ready. The fist glows blue when it has its energy.
- Some guns use ammunition instead of energy, so the choice of weapon changes how you use the bars. Each arm can hold another gun:

| Gun | Price | Good at | Uses |
| --- | --- | --- | --- |
| Autocannon | comes with the mech | every distance | energy |
| Scattergun | 60 | close by, so after a dive | energy |
| Rockets | 90 | groups and nests | 16 rounds for each arm and mission |

- A red light in the cockpit shows which side a hit came from.
- Inside the cockpit: cracked glass at 60% armour, sparks at 40%, flickering screens and smoke at 20%.
- Upgrades can be seen on the mech: bolted-on plates, and weapons taken from what you killed.

### Controls

**Decided:** mouse and keyboard, and gamepad, both from the start. Guns on the triggers, crane punches on the shoulder buttons.

| | Gamepad | Mouse and keyboard |
| --- | --- | --- |
| Left and right gun (decided) | Left and right trigger | Left and right mouse button |
| Left and right crane punch (decided) | Left and right shoulder button | Q and E |
| Jog, and look or aim (suggested) | Left stick, right stick | WASD, mouse |
| Walk slowly (suggested) | Left stick part of the way | Ctrl |
| Jetpack: hold to fly (suggested) | A | Space |
| Dash, or dive when in the air and looking down (suggested) | B | Shift |
| Shield (suggested) | X | F |
| Grab, tag or use (suggested) | Y | R |
| Briefing and map screen (suggested) | View button | Tab |
| Accept the briefing (suggested) | Y | R |
| Launch (suggested) | A | Space |

**Suggested**

- The arms aim on their own and follow the crosshair a little late, while the cockpit and the view stay steady. It gives a feel of
  weight, and VR needs it.
- On a mech with two arms, the shoulder buttons punch with the arms that hold the guns.

## Enemies

**Decided:** alien insects and enemy mechs. They fight each other as well as you.

**Suggested**

- **Insects** come in swarms and punish standing still. They come from nests, which can be destroyed. The first kind is as tall as a mech's shin. It runs a little
  faster than a mech jogs, also down cliffs. It circles, turns red and rears up, and then leaps at where you are standing: whoever moves gets away. It can't
  reach a mech that is more than 8 m up. Only four attack at once.
- A nest has six guards. Come within 150 m or shoot it, and it sends more until it is destroyed.
- **Mechs** duel. They use cover, back off when hurt, and drop the best salvage.
- You can lure one side into the other, and pick over what is left.

## Salvage

**Decided**

| Size | How you get it |
| --- | --- |
| Small | Collected by itself |
| Medium | You tag it, and a sky crane fetches it |
| Big | You carry it with a crane arm, which costs you that punch |

- The sky crane always gets away once it is loaded. The risk is in holding the spot until then.
- Between missions, salvage pays for repairs, upgrades and weapon swaps.

**Suggested**

- Small scrap comes to the mech from 17 m away. It lies in heaps, a little off the shortest way, and is left by every insect (1 piece) and nest (12): insects eat metal.
- The hangar (stage 6) is a page on the cockpit's own screen while you hang in the carrier, as a menu over the picture doesn't work in VR.
- Damage stays from one mission to the next. A repair costs half a scrap for each point of armour. The crew mends the mech up to half its armour for free, so nobody gets stuck.
- Bringing a mission home pays 40 scrap on top of what you collected. Losing the mech costs that reward and the repair; the scrap you collected is kept.
- Five upgrades in steps: armour plates, a bigger tank, a faster fuel pump, a faster dynamo, and heavier feet for diving. A gun is bought once, for both arms. All of it together costs 920 scrap.
- The sky crane is loud and draws enemies for about 30 seconds. You get three tags per mission, so you have to choose.
- Big parts count only when you bring them to extraction, and they make the jetpack burn more fuel.
- A mech without crane arms can drag a big part, slowly, with both guns lowered.

## When you lose

**Decided:** at zero armour you eject, and the campaign goes on. You come back in a cheap backup mech; you never play on foot. Repairs are
costly, but your own mech can be salvaged if you reach it quickly enough.

**Suggested**

- You see the ejection: you are thrown up out of the cockpit, over your burning mech. Until stage 9 you then hang in the carrier again, with half your armour and the hangar open, and the
  mission starts over, without the briefing.
- Enemies strip the wreck while you are away. A clock shows how long is left, and the repair gets dearer as it runs.
- If you are too late, you may meet an enemy who carries your parts.
- The backup mech is slow, ugly and barely armed. It has one crane arm, so that it can haul parts home. It is free, so you can never be stuck
  without a mech.
- Small scrap you had collected is kept. Big parts you were carrying lie where you fell.

## The valley

**Decided:** made with NoisyTerrain from a fixed seed. Several missions share one valley, so it can be tuned, and things are placed by hand in
certain areas once the ground is made. It remembers what happened between missions if that costs little speed and storage.

**Suggested**

- Use NoisyTerrain's **canyons** as the valley: winding, dry, with stepped cliffs, which suits the wasteland look. Its default floor is
  110 m wide, which is tight for a jetpack fight. The first valley (stage 1) is about 480 m wide and can be followed for 5.6 km.
- A mech is about 10 m tall and jogs at 14 m/s (50 km/h). From the drop to the goal is 4.4 km, a bit over five minutes without a fight, and from there back to
  the extraction 1.4 km.
- Each mission has its own drop point, so the same ground feels new.
- What is remembered is a short list, not the ground: which nests are gone, and at most 40 big wrecks with their places. That is a few
  kilobytes per campaign.
- A replay mode with random seeds can come later.

## Speed and looks

**Decided**

- This game pushes its graphics further than Jyve's other projects, which go for speed first.
- 60 frames a second if possible. A stable 30 is acceptable if it buys better graphics.
- Heavy effects can be switched on and off.

**Suggested**

- Measure on a GTX 1070 at 1080p, as NoisyTerrain does.
- Every heavy effect has its own switch, and the game plays the same and stays readable with all of them off. That is also the VR setting, as
  headsets often run at 90 frames a second or more.
- Good candidates, on Forward+: volumetric dust and smoke in the canyon with light shafts, screen-space reflections and ambient shade on metal and
  cockpit glass, long real shadows, and NoisyTerrain's detailed ground.
- A steady 30 is better than a 60 that stutters, so each effect is measured when it goes in.

## Models and licences

**Decided:** this repo is public. Licensed models stay on Jyve's computer and never go to GitHub. ModelOverride swaps them in.
The arms and body of the red mech are separate pieces.

**Suggested**

- Every model has a stable id, and a placeholder of simple shapes in the repo, so that the game runs for anyone.
- No scene or script in the repo points at `user_models/` directly; they only use the ids.
- Pictures in the repo and in pull requests show placeholders only.

## Web or VR

**Decided:** not chosen yet. No web export is made without asking Jyve first.

These choices keep both open:

| Choice | Why |
| --- | --- |
| The cockpit is a real 3D room at true size, and the gauges and briefing are screens in it | A flat overlay on the picture doesn't work in VR |
| The game never shakes or turns the view by itself; the cockpit moves round it | It makes people sick in VR |
| Forward+ on the desktop. Whatever only Forward+ can do, such as volumetric fog or screen-space reflections, has a switch, and the game never depends on it | The web has only Compatibility. For VR, Godot's guide recommends Mobile on a PC and Compatibility on a headset of its own |
| At most 8 decals on any one surface | That is the fixed limit for decals in Compatibility, which are new in Godot 4.8 |
| Effects over the whole screen have a switch too | Many don't work in VR |

These would close something off, or cost work later:

- **The view range on the web.** Compatibility's depth is less precise, and NoisyTerrain advises a near plane of about 3 m there. A cockpit is much
  closer than that. The way out is a shorter view, which canyon walls help to hide, or drawing the cockpit separately. The second is hard in VR.
- **Clouds from WebSDFCloud.** They are worked out for one camera, so they are not ready for two eyes. NoisyTerrain's own cloud ceiling is
  part of the sky, so it is the safer choice.
- **Threads on the web.** Without them NoisyTerrain builds land more slowly, so loading takes longer.

None of the repos has been tested in VR.

## Multiplayer, later

**Decided:** it comes after the solo campaign.

**Suggested**

- Start with co-op for 2 to 4 players in the campaign's valley.
- NoisyServer's live rooms can carry it: up to 8 players by default, and all it needs for a new game is a name in its settings. It only passes
  messages on, so one player's computer has to run the enemies. That is fine between friends, but not safe against cheating in versus.
- Two habits from the start make it easier: damage always goes through one place, and what a player presses is kept apart from what the mech does.

## Answered

Jyve's answers of 30 December 2026 to the four questions that stood here are worked in above: the mech is separate pieces, 60 or a stable 30 frames a
second, a punch with and without power, and version one as in [PLAN.md](PLAN.md#version-one).
