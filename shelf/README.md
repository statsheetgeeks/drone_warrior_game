# Set aside, for later

Lockdown and Face-off are finished prototypes that were taken out of the game in version 1.9, before its first release, because their rules are close to old arcade games. Godot doesn't read this folder, so nothing in it ends up in the app. The last version that had both is 1.8 (commit `42d90df`).

## To bring one back

These steps are for Lockdown. For Face-off, use `faceoff` in place of `lockdown`, `FACEOFF` in place of `LOCKDOWN`, and "Arena: Face-off" on the button.

1. Move `shelf/scripts/lockdown` to `scripts`, and `shelf/tests/*lockdown*` to `tests`.
2. In `scripts/screens.gd`, add `signal lockdown` at the top, and this in `_title()`, above the Settings button:
   ```
   low.add_child(_button("Lockdown", func() -> void: lockdown.emit(), false))
   ```
3. In `scripts/main.gd`, add `LOCKDOWN` to the end of the `State` list, this next to the other variables:
   ```
   var lockdown: Node2D = preload("res://scripts/lockdown/mode.gd").new()
   ```
   and this in `_ready()`, above `screens.story.connect(open_story)`:
   ```
   add_child(lockdown)
   lockdown.setup(screens, sound, view)
   lockdown.closed.connect(func() -> void: _show(State.TITLE))
   screens.lockdown.connect(func() -> void:
       _show(State.LOCKDOWN)
       lockdown.open())
   ```

Their best scores stay on phones that played them.

## Lockdown

An experiment in the style of early-1980s maze shooters. You fly through a robot base, one screen at a time.

- **The walls burn.** One touch of a wall, a sentry or a bullet costs a drone. You start with 3, and get another for every 5,000 points.
- **You fly like in the other modes**, in any direction and with the same speeds, so the drone takes a moment to stop. The left thumb flies, and the right thumb aims and fires in any direction, also while you fly.
- **Sentries aren't clever.** They only walk and fire in eight directions, walk into walls and each other, and shoot each other. All of it counts for you: 100 points each, and more when a room is swept.
- **Three doors are open** in every room, and the one you came through is shut. You can leave without clearing the room.
- **The Warden** comes when you stay too long. It goes through walls and can't be destroyed, and it gets faster as the sentries run out.
- Later rooms have more and faster sentries, which fire more. In the first room they don't fire.

On a computer: arrow keys or WASD fly, and **Space** fires at the nearest sentry in sight.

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

## Where to change them

| To change | Open |
| --- | --- |
| Lockdown's speeds, scores, doors and how hard each room is | the top of `scripts/lockdown/rules.gd` |
| Face-off's games, fields, speeds and clock | the top of `scripts/faceoff/rules.gd` |
| How good each Face-off pilot is | `LEVELS` in `scripts/faceoff/pilot.gd` |
