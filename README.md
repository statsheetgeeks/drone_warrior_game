# Drone Warrior

A drone shooter for phones, made with [Godot](https://godotengine.org) 4.8. You fly in every direction over an open map and fight other drones and walking war robots. Android comes first.

It has four ways to play so far: **head-to-head battles** against eleven computer opponents in ten arenas, **Face-off**, the first version of Arena mode, **Lockdown**, a room-by-room maze shooter, and a **story** of 106 levels. Where it goes next (puzzle levels, drone add-ons, battle royales, collecting and upgrading drones) is in [PLAN.md](PLAN.md).

## Story

Twenty areas with five levels each, from 1.1 to 20.5, and a last area with six, 21.1 to 21.6. Every fifth level ends with a boss. In areas 1 to 10 the bosses are the head-to-head opponents, and from area 6 on two of them share an area. From area 11 on every boss is a robot, and from area 16 on there are two again. All levels are open from the start, so you can jump to any of them.

The Story page has a tab for each difficulty. Normal is the story as it was made. **Difficult** has 25% more enemies with 25% more health that fire 25% faster, and **Impossible** has 50% more of each. Bosses get the health and the faster fire, but there are never more of them. Each difficulty remembers which levels you have beaten on it. In the base, Difficult has five gun posts and Impossible has six.

| Area | Boss | Its army |
| --- | --- | --- |
| 1 Maple Street (suburban) | Gnat | **Midge**, a tiny copy that comes in swarms. **Hive**, a slow carrier that launches Midges. **Runner**, a quick light robot |
| 2 Downtown (urban) | Bulwark | **Buckler**, whose front plate stops half your bullets. **Mender**, which repairs the others. **Crusher**, a heavy robot with a scatter gun |
| 3 Deepwood (forest) | Mantis | **Nymph**, a young ambusher. **Sower**, which leaves mines. **Stalker**, a robot that hides under trees |
| 4 Red Mesa (desert) | Longbow | **Dart**, a light sniper. **Hound**, which flies into you. **Ranger**, a walking sniper |
| 5 The Grid (maze) | Viper | **Adder**, a young ace. **Cobra**, a heavy drone that lobs slow, wide shots over the walls. **Boa**, which hugs a friend and shields it for a while. **Warden**, the Grid's own robot |

In the second half you return to the same places, and the robots work together. The levels mix both bosses' armies.

| Area | Bosses |
| --- | --- |
| 6 Red Mesa | Gnat, then Bulwark |
| 7 The Grid | Mantis, then Gnat |
| 8 Downtown | Longbow, then Mantis |
| 9 Deepwood | Bulwark, then Longbow |
| 10 Maple Street | Viper, then the **Overseer**, a quick war robot on two legs. It tramples fences and cars, but it turns slowly and only fires within a quarter circle in front of its face. A red light on the ground shows where |

From area 11 on you are in the robots' own land. Robots no longer just patrol: they come in waves and hunt you, with a drone or two among them.

| Area | Boss | New robot |
| --- | --- | --- |
| 11 Scrapyard | **Dozer**: its blade stops every bullet from the front, and it charges. When it runs into a wall it's dazed for a moment | Tusk, a small ram that you can sidestep |
| 12 Harbor | **Broadside**: a walking warship that only fires from its two sides. A red light on the ground shows where | Scuttler, which circles you in any direction while the gun on its back follows you |
| 13 Frostline | **Hailstorm**: lobs three shells at a time over the walls, and is helpless up close | Thumper, which lobs one shell at a time |
| 14 Foundry | **Assembler**: slow and heavy, and it keeps building Mites | Mite, a little spider that comes in numbers |
| 15 Citadel | **Warlord**: guns, a sweeping red beam that walls stop, and shells. It gets faster at half its health | Lancer, with a thin red line first and then a beam that turns after you |

In areas 16 to 20 you go back to the robots' places, where two bosses wait in each. The second one joins when the first is at half health, and they never start an attack at the same moment. The small robots fight side by side, and the Overseer walks in on some of the levels before the bosses.

| Area | Bosses |
| --- | --- |
| 16 Harbor | Dozer, then Hailstorm |
| 17 Foundry | Broadside, then Dozer |
| 18 Scrapyard | Hailstorm, then Assembler |
| 19 Frostline | Assembler, then Broadside |
| 20 Citadel | Warlord, then Dozer |

Area 21, The Last Stand, is levels 101 to 106. In the first five, the small enemies of two bosses come with two Overseers. Then a drone boss and a robot boss attack at the same moment, from opposite sides of the map.

| Level | Bosses | Why these two |
| --- | --- | --- |
| 21.1 | Gnat and Broadside | Broadside can't fire forward, and Gnat drives you out of that safe place |
| 21.2 | Bulwark and Hailstorm | Bulwark blocks the way to Hailstorm, which is helpless up close |
| 21.3 | Longbow and Dozer | Dozer chases you out of cover, into Longbow's beam |
| 21.4 | Viper and Assembler | The Assembler's Mites keep you busy while Viper lines up |
| 21.5 | Mantis and Warlord | You have to watch the Warlord, so Mantis can ambush you |

**21.6, The Base,** is the last level. Four gun posts shield the walls. When one falls, a robot climbs out to defend the place, and a worker rebuilds the gun post, one at a time. Shoot the worker to stop it, or be quick. With all four down at once nobody rebuilds them, and the walls can be hurt: point at one and break it. Inside are five workers. When they are gone, Warlord and Viper come out together. Earlier drones and robots keep coming the whole time. There are only two repairs before the bosses, one for the gun posts and one for the workers, and one more for the first boss.

- You have 100 health, as in head-to-head, and cover and radar work the same way.
- Enemies come in waves. A beaten wave or robot leaves a repair, worth 45 health.
- Enemies fight in turns. Two or three attack at a time, or only one in the first levels, while the rest keep their distance or wait out of sight. A robot that has you in its sights uses up one of the turns.
- An enemy fires a burst and then pauses to reload. Hit it during the pause. Darts and Longbow show a red beam while they aim, and a red circle marks where a Cobra's shot will land.
- Badly hurt enemies break off to hide, or go to a Mender for repairs. From area 3 on, one attacker keeps you busy while the next comes in from the side.
- Every enemy drone is slower than you when you fly nose first. The bosses have their own numbers here, apart from head-to-head.
- The levels get harder from area to area. The first level after each boss eases off a little, and so does area 6 after area 5.
- The boss comes when the waves and the robots are beaten. At half its health it calls for help. Where there are two bosses, that is when the second one joins, and the first of them to fall leaves a repair.
- Six **comic pages** tell the story, before levels 1.1, 6.1, 11.1, 16.1, 21.1 and 21.6. Each opens by itself the first time, and you can read it again from the level's briefing. A **closing page** comes after every win of 21.6.
- **Proving Ground**, the first level that was made, is at the bottom of the story list as training.

## Head-to-head

Pick an opponent, pick an arena, and the first to two kills wins. The arena is whole again and both sides are repaired for each round, and the two sides swap ends.

| Opponent | Level | Strong | Weak |
| --- | --- | --- | --- |
| Gnat, the pest | Easy | Always moving, so it's hard to hit | Thin armor, and it pauses to reload |
| Bulwark, the wall | Easy | Heavy armor, deadly up close | Slow to move and slow to turn |
| Mantis, the ambusher | Medium | Hides under cover and behind corners | Long pause between bursts |
| Longbow, the sniper | Medium | Hits from across the arena | Helpless when you get close |
| Viper, the ace | Hard | Good at everything | No tricks: outfly it |

The bosses of the robots can be picked too, with their own health and pace here:

| Robot | Level | Strong | Weak |
| --- | --- | --- | --- |
| Overseer, the walker | Easy | The fastest robot | Turns slowly and only fires forward |
| Dozer, the breaker | Easy | Can't be hurt from the front | Its back, while it's dazed |
| Hailstorm, the big gun | Medium | Walls don't stop its shells | Helpless when you get close |
| Assembler, the factory | Medium | Never fights alone | Slow, with hot vents at its back |
| Broadside, the crab | Medium | A wall of bullets to its left and right | No guns in front or behind |
| Warlord, the machine king | Hard | Every weapon the robots have | Walls stop its beam, and its back is weak |

| Arena | What is different |
| --- | --- |
| Downtown (urban) | Towers, long streets, cars that break, and steam to hide in |
| Deepwood (forest) | Thick trees to hide under |
| Red Mesa (desert) | Open sand, tall rocks, and two dust storms that move and hide you |
| Maple Street (suburban) | Houses and yards, with fences and cars that break |
| The Grid (maze) | Narrow halls, and gates that open and shut |
| Scrapyard (wasteland) | Piles with wide lanes between them, and cars that break |
| Harbor (docks) | Long lanes between rows of containers |
| Frostline (snow) | Blocks of ice, logs, and pines to hide under |
| Foundry (factory) | Glowing walls, towers and hot steam |
| Citadel (fortress) | Black halls, red gates and a guarded middle |

Any opponent can be fought in any arena, though some arenas suit an opponent better than others.

The level is a promise about whole matches, the same for drones and robots: you should win 5 or 6 of 10 against an easy opponent, 3 or 4 against a medium one, and about 2 against a hard one. It is measured with a clumsy stand-in player over all ten arenas.

- **Hiding:** under trees, steam or dust a drone can't be seen from farther than about three drone lengths, until it fires. Your guns fire on their own, except while you're hidden: then they wait for your right thumb.
- **Radar:** every 5 seconds, a red arrow shows where your opponent is, unless it's hidden. After 45 seconds nobody can hide. The robots are too big to hide.
- Opponents play fair: they only know what they can see and what the radar shows them.

## Lockdown

An experiment in the style of early-1980s maze shooters. You fly through a robot base, one screen at a time.

- **The walls burn.** One touch of a wall, a sentry or a bullet costs a drone. You start with 3, and get another for every 5,000 points.
- **You fly like in the other modes**, in any direction and with the same speeds, so the drone takes a moment to stop. The left thumb flies, and the right thumb aims and fires in any direction, also while you fly.
- **Sentries aren't clever.** They only walk and fire in eight directions, walk into walls and each other, and shoot each other. All of it counts for you: 100 points each, and more when a room is swept.
- **Three doors are open** in every room, and the one you came through is shut. You can leave without clearing the room.
- **The Warden** comes when you stay too long. It goes through walls and can't be destroyed, and it gets faster as the sentries run out.
- Later rooms have more and faster sentries, which fire more. In the first room they don't fire.

On a computer: arrow keys or WASD fly, and **Space** fires at the nearest sentry in sight.

**To take it out of the game:** delete `scripts/lockdown`, `tests/lockdown_pilot.gd` and `tests/check_lockdown*`, then every line with `lockdown` in it, in any case, from `scripts/main.gd` and `scripts/screens.gd` (in `main.gd`, only the word `LOCKDOWN` from the `State` list), and this section. Nothing else uses it.

## Arena: Face-off

An experiment in the style of late-1970s two-player tank and plane games, against a computer pilot. The whole field is on one screen, a game lasts two minutes, and the most hits wins.

- **You shoot where the nose points**, and have one shell in the air at a time. The left thumb flies in any direction, and the drone has to turn before it gets going. A small push turns it without moving. The right thumb fires.
- **A hit doesn't destroy anything.** It scores a point and sends the other drone spinning. Nobody can fire until the spin ends.
- **Walls don't hurt.** You slide along them.

| Game | What is different |
| --- | --- |
| Straight shot | Shells fly straight and stop at walls |
| Steered shot | Your shell turns when you turn |
| Ricochet | Shells bounce off walls |
| Bank shot | A shell only counts after a bounce |
| Ghosts | Nobody can be seen until they fire, get hit or bump into something |
| Dogfight | Open sky: nobody can stop, and the edges lead to the other side |
| Wingmen | Dogfight with two drones flying in step on each side |

The first five are played on an open field, one with blocks, or a maze. The last two are played in a clear sky, or one with clouds to hide in. The computer pilot has three levels: Rookie, Regular and Ace. It flies the same drone as you, at the same speed, and can't see ghosts or into clouds either.

On a computer: arrow keys or WASD fly, **Space** fires, and **Shift** with a direction turns without moving.

**To take it out of the game:** delete `scripts/faceoff` and `tests/check_faceoff*`, then every line with `faceoff` in it, in any case, from `scripts/main.gd` and `scripts/screens.gd` (in `main.gd`, only the word `FACEOFF` from the `State` list), and this section. Nothing else uses it.

## The story level

- **Left thumb** flies. You're fastest nose first, slower sideways and slowest backward.
- **Right thumb** aims. The guns fire on their own when an enemy is close, wherever the nose points. Lift the thumb and the nose follows your flight.
- **War robots** patrol the roads. Red beams mean one is about to fire, so slide sideways or behind a building. The glowing vents at the back take double damage.
- **Enemy drones** circle and shoot. They also come when you attack a robot.
- Your drone takes 4 hits. Each robot you destroy leaves a full repair, except the last.
- Destroy all 3 robots to win. If you're shot down, the ones you destroyed stay destroyed.

On a computer: arrow keys or WASD fly, hold **Space** to face the nearest enemy, **P** pauses. You can also drag with the mouse.

## Open it on your computer

1. Get [Godot](https://godotengine.org/download) 4.8 or newer, the standard version rather than the .NET one.
2. In Godot's Project Manager, click **Import**, choose the `project.godot` file in this folder, and open it. The first time takes a minute.
3. Press **F5** (**Cmd+B** on a Mac).

## Change the game

| To change | Open |
| --- | --- |
| A drone's speed, hits, guns and rate of fire, or add a new drone | `scripts/drones.gd` |
| Who is in a story level, its waves, layout and boss | its file in `maps/levels`, such as `2-3.json` |
| The enemies of the story: what the briefing says, how they think, and the robots' numbers | `scripts/troops.gd` |
| How story enemies take turns, keep their distance and break off | `scripts/raider.gd` |
| The bosses as they are in the story | `BOSSES` in `scripts/troops.gd` |
| How the Overseer walks, turns and fires | `scripts/walker.gd`, and its numbers in `scripts/troops.gd` |
| How the robots from area 11 on move and attack | `scripts/machine.gd`, and their numbers in `scripts/troops.gd` |
| The words on a comic page, its panels, or the level it comes before | `scripts/comics.gd` |
| The pictures on a comic page | `tools/art-source/comics.js`, then `node render.mjs comics` |
| Which bosses a level has | `boss` and `boss2` in its file, and `AREAS` in `scripts/story.gd`. With `together` both come at once |
| The base in the last level | `scripts/siege.gd`, and `base` in `maps/levels/21-6.json` |
| How much of its health a robot boss has when it shares a level | `boss_hp` in its file: 0.65 is 65 percent |
| How many enemies attack at once in a level, and whether they work together | `attackers` and `roles` in its file |
| How hard a level is | `pace` in its file: above 1, enemies attack more often, and below 1, less often |
| What Hives, Menders, Sowers and Hounds do | `scripts/crew.gd` |
| How the red drones of Proving Ground think | `scripts/brain.gd` |
| The head-to-head opponents: their words on the list, and how they fight. For a robot, what is different from its story numbers | `scripts/rivals.gd` |
| How head-to-head opponents think | `scripts/duelist.gd` |
| How many kills win a battle | `KILLS` in `scripts/duel.gd` |
| An arena | its file in `maps/arenas`. Write one half, and the other half is the same turned around |
| How hard Difficult and Impossible are | `DIFFICULTIES` in `scripts/story.gd`. One number sets all of it |
| Lockdown's speeds, scores, doors and how hard each room is | the top of `scripts/lockdown/rules.gd` |
| Face-off's games, fields, speeds and clock | the top of `scripts/faceoff/rules.gd` |
| How good each Face-off pilot is | `LEVELS` in `scripts/faceoff/pilot.gd` |
| The war robot | the top of `scripts/robot.gd` |
| Buildings, robot routes, where you start, how often enemies come | `maps/proving_ground.json` |

If you move a building or a block in an arena or a level, repaint the ground too, so that its concrete pad moves with it (see `tools/art-source/render.mjs`).

## How it fits together

- `scripts/world.gd` holds the rules. It doesn't draw anything or know about the screen, so the same file could run on an online server later.
- Every drone, yours or not, is a `Craft` with a team. Thumbs, a `Brain`, or later another player over the internet can work its controls. Bullets hurt anyone on another team.
- A map with `duel` set is an arena, where drones have health and can hide. `scripts/duel.gd` keeps the score, and each round is a new `World`.
- A map with `waves` as well is a story level. `world.gd` brings in the waves and the boss, and `scripts/story.gd` lists the areas.
- `scripts/comic_page.gd` shows a comic page. The pictures in `art/comics` have no words in them; the game writes those on top.
- `scripts/view.gd` draws the map, `scripts/screens.gd` the menus, and `scripts/sound.gd` plays the sounds.
- `scripts/main.gd` connects them and handles touch, pausing and saving.
- `scripts/lockdown` is a game of its own, with its own rules, drawing and touches. It only borrows the menus, sounds and pictures.
- `scripts/faceoff` is another game of its own, built the same way, with its computer pilot in `pilot.gd`.
- `tools/art-source` has the 3D models and the code that draws every picture and sound. It is only needed to redraw them.

The flying numbers are the ones from US Air's Open Sky mission.

To check the rules, and that a simple pilot can still win:

```
godot --headless --path . --script res://tests/check_game.gd
```

To check the arenas and the duel rules, and that every opponent can be beaten:

```
godot --headless --path . --script res://tests/check_duel.gd
```

Add `-- rules` to skip the battles, or `-- gnat` for one opponent.

To check that every opponent is as hard as its level says, with a clumsy player who is close to a person on a phone (add `-- gnat` for one opponent, `20` for that many matches in every arena, or `reload=1.5` to try another number):

```
godot --headless --path . --script res://tests/check_balance.gd
```

To check the 106 story levels and their rules, and that a stand-in player can win each one (add `-- rules` to skip the playing, `-- 3` for one area or `-- 2-3` for one level). Add `newcomer` at the end, such as `-- 1-5 newcomer`, for a slow, clumsy player who is closer to a person on a phone. `difficulty=1` plays Difficult and `difficulty=2` Impossible, `expert` plays as the best stand-in there is, to see whether a hard level can be won at all, `runs=40` plays more runs, and `pace=1.5` tries another pace:

```
godot --headless --path . --script res://tests/check_story.gd
```

To check Lockdown's rooms and rules, and that a stand-in player gets a fair game:

```
godot --headless --path . --script res://tests/check_lockdown.gd
```

To check Face-off's fields and rules, and that its better pilots win (add `-- rules` to skip the games, which take a minute or two):

```
godot --headless --path . --script res://tests/check_faceoff.gd
```

To play the real game with simulated thumbs and save pictures of it:

```
godot --path . --resolution 720x1560 --script res://tests/check_screens.gd -- /folder/for/pictures
godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_duel_screens.gd -- /folder/for/pictures
godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_story_screens.gd -- /folder/for/pictures
godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_comic_screens.gd -- /folder/for/pictures
godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_lockdown_screens.gd -- /folder/for/pictures
godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_faceoff_screens.gd -- /folder/for/pictures
```

## Android

- The app's ID is `com.statsheetgeeks.dronewarrior`, so it installs beside US Air. It can't be changed after the first release in a store.
- To build the app without opening Godot, you need Godot's export templates, a Java kit and Android build-tools 36.1.0, with their folders and the key below set in Godot's editor settings. Then run `godot --headless --path . --export-debug Android build/drone-warrior.apk`.
- `debug.keystore` signs test copies (user `androiddebugkey`, password `android`). Phones only update an app signed with the same key, so keep using this one or uninstall the old copy first. It is not in git, because `.gitignore` skips key files, so keep a copy. **Never use it for a store release**, which needs a new private key.

Fonts: Chakra Petch, and Bangers and Comic Neue on the comic pages, all under the SIL Open Font License (in `fonts`).
