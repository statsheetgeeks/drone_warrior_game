# Drone Warrior

A drone shooter for phones, made with [Godot](https://godotengine.org) 4.8. You fly in every direction over an open map and fight other drones and walking war robots. Android comes first.

This is a **starter version**: the flying, the two-thumb controls, one enemy drone, one war robot and one test map. Where it goes next (quests, head-to-head battles, battle royales, collecting and upgrading drones) is in [PLAN.md](PLAN.md).

## How it plays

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
| How enemy drones think | `scripts/brain.gd` |
| The war robot | the top of `scripts/robot.gd` |
| Buildings, robot routes, where you start, how often enemies come | `maps/proving_ground.json` |

If you move a building, repaint the ground too, so that its concrete pad moves with it (see `tools/art-source/render.mjs`).

## How it fits together

- `scripts/world.gd` holds the rules. It doesn't draw anything or know about the screen, so the same file could run on an online server later.
- Every drone, yours or not, is a `Craft` with a team. Thumbs, a `Brain`, or later another player over the internet can work its controls. Bullets hurt anyone on another team.
- `scripts/view.gd` draws the map, `scripts/screens.gd` the menus, and `scripts/sound.gd` plays the sounds.
- `scripts/main.gd` connects them and handles touch, pausing and saving.
- `tools/art-source` has the 3D models and the code that draws every picture and sound. It is only needed to redraw them.

The flying numbers are the ones from US Air's Open Sky mission.

To check the rules, and that a simple pilot can still win:

```
godot --headless --path . --script res://tests/check_game.gd
```

To play the real game with simulated thumbs and save pictures of it:

```
godot --path . --resolution 720x1560 --script res://tests/check_screens.gd -- /folder/for/pictures
```

## Android

- The app's ID is `com.statsheetgeeks.dronewarrior`, so it installs beside US Air. It can't be changed after the first release in a store.
- To build the app without opening Godot, you need Godot's export templates, a Java kit and Android build-tools 36.1.0, with their folders and the key below set in Godot's editor settings. Then run `godot --headless --path . --export-debug Android build/drone-warrior.apk`.
- `debug.keystore` signs test copies (user `androiddebugkey`, password `android`). Phones only update an app signed with the same key, so keep using this one or uninstall the old copy first. It is not in git, because `.gitignore` skips key files, so keep a copy. **Never use it for a store release**, which needs a new private key.

Font: Chakra Petch, under the SIL Open Font License (in `fonts`).
