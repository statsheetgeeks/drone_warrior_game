# Drone Warrior: the plan

You fly a combat drone over maps that spread in every direction, fight other drones and walking war robots, and collect and upgrade drones as you go. There are three ways to play: a story of quests, head-to-head battles, and battle royales.

Everything marked *suggestion* is a starting point, not a decision.

## What the starter already has

- The Open Sky flying and two-thumb controls, with the same speeds.
- One drone to fly (Kestrel), one enemy drone (Stinger) and one war robot.
- One test map with buildings that block bullets.
- Each drone is a short list of numbers in one file, which is what collecting and upgrading need.
- Every drone has a team and can be flown by a person or the computer, which is what battles need.

Version 0.2 added head-to-head battles against the computer: five opponents, five arenas and best of three.

Version 0.3 added Lockdown, an experiment in the style of early-1980s maze shooters. It may be changed or taken out before the game is shared, if it comes too close to the games that inspired it.

Version 0.5 added Face-off, the first version of Arena mode: seven small one-screen games against a computer pilot, in the style of late-1970s two-player tank and plane games. It is a prototype to find out which style of play is fun. Its look, name and fields are our own, and it should be checked again for likeness before the game is shared.

Version 0.6 added the story's first 25 levels: five areas of five, each ending with a head-to-head opponent as its boss. They are all fighting levels, made to find out how the story feels.

Version 0.7 made the story's enemies smarter and fairer after the first playtest: they take turns, keep their distance, warn before they fire and pause after it, and break off when they are hurt. Head-to-head is unchanged, and its difficulty is still to be discussed. A quick dash for the player was considered and left out for now.

Version 0.8 sets a steady climb in difficulty, measured with a clumsy stand-in player. It should win about 7 to 8 of 10 tries in area 1, 5 to 6 in area 3, and 3 to 4 at the end of area 5. Enemies no longer glow before they fire, Bucklers push forward, and area 5 has its own drones, Cobra and Boa.

Version 0.9 adds levels 26 to 50: areas 6 to 10, which return to the first five places with two bosses each. The second boss joins when the first is at half health, and the first to fall drops a repair. The clumsy stand-in player should win about 5 to 6 of 10 tries in area 6, and 3 to 4 at the end of area 10.

The last boss is the first on land: the Overseer, a quick two-legged walker that turns slowly and only shoots within a quarter circle in front of its face.

Version 1.0 adds levels 51 to 75: areas 11 to 15, in five new places that belong to the robots. Each area has one boss, and all five are robots. Smaller robots hunt you in waves next to a few drones. The clumsy stand-in player should win about 6 of 10 tries in area 11, and 4 to 5 in area 15.

Version 1.1 fixes how the new robots move after the first playtest: legs no longer stretch, Scuttlers and Mites walk in any direction and look where they are going, a Scuttler's gun swivels, and Mites get attack turns of their own.

Version 1.2 adds the six robot bosses and five new arenas (Scrapyard, Harbor, Frostline, Foundry and Citadel) to head-to-head. The clumsy stand-in player should win about 8 of 10 rounds against Overseer and Dozer, 5 to 7 against Hailstorm, Assembler and Broadside, and 3 against Warlord. The five drones are unchanged.

Version 1.3 adds levels 76 to 100: areas 16 to 20, which return to the robots' places with two robot bosses each. The Overseer is a guest in eleven of the levels before the bosses. The clumsy stand-in player should win about 6 of 10 tries in area 16, and 4 to 6 in area 20.

Version 1.4 adds the end of the story, levels 101 to 106: area 21. Five levels each pair a drone boss with a robot boss, both at the same time, and the last one is an attack on the robots' base. The clumsy stand-in player should win 3 to 5 of 10 tries on the first five and 1 to 2 on the base.

Version 1.5 reworks the base after the first playtest: only two repairs before the bosses, workers that rebuild the turrets, and defenders that never stop coming.

Version 1.6 adds six comic pages that tell the story, before levels 1.1, 6.1, 11.1, 16.1, 21.1 and 21.6.

Version 1.7 adds the closing comic after the base, and two harder difficulties for the whole story: Difficult (25% more enemies, health and firing rate) and Impossible (50%). The numbers are the owner's and aren't tuned level by level.

Version 1.8 balances head-to-head after a playtest in which every drone was too hard and the robots were too easy. The levels are now a promise about whole matches, for drones and robots alike: the clumsy stand-in player wins 5 or 6 of 10 against an easy opponent, 3 or 4 against a medium one, and about 2 against a hard one. The drones fire in bursts and pause to reload, and the robots turn and attack faster. The stand-in player for this is its own (`tests/phone_pilot.gd`), because the one from the story beat drones that a person couldn't.

Version 1.9 sets Lockdown and Face-off aside before the first release. They are kept in [shelf](shelf/README.md), with the steps to bring them back. It also adds a settings page with switches for sound and vibration, and the credits.

Version 1.10 adds ads: a full-screen one after every area, and one that you may watch to be revived in a level, once per try. The game is for ages 13 and up.

Version 1.11 has the real AdMob IDs.

**This is version 1.** 1.11 went to Google Play on December 31, 2026, and the owner counts from there. All the numbers above are the old ones, from before the first release. The next version is 1.1.

It doesn't have puzzle levels, add-ons, battle royales, collecting, upgrades or anything online yet.

## Decided

- The game is for ages 13 and up.
- The story is people using drones to fight back against robot oppressors.
- The story mixes fighting levels, like Proving Ground, with puzzle levels that you solve with the drone.
- The drone gets add-ons, such as hooks to move things and different weapons.
- Head-to-head is in the spirit of the old Atari game Berzerk: arenas with their own layouts, hiding places and ways to win.
- The story has areas with five levels each. In the first ten, every area is one of the head-to-head arenas and its bosses are the opponents. After that the story moves from drones to robots: new places, one robot boss each, and mostly robots around it.
- Proving Ground stays, as training.

## The three ways to play

### 1. Story quests

Each quest is a map with a problem to solve, not only things to shoot. *Suggestions:*

- **Blackout:** a robot guards the power station. Cut its power by hitting three relays in the right order.
- **Convoy:** choose which of two roads to clear, because there isn't time for both.
- **Lost signal:** find a downed drone from the direction and strength of its signal, then carry its memory home while you're hunted.
- **Turned:** steer an enemy robot's fire into a wall that your own guns can't break.

A quest is also the natural place to win a new drone, because you've just seen what it's good for.

### 2. Head-to-head battles

**Built in 0.2**, against computer pilots. You pick an opponent, each with its own strengths, then an arena, and the first to two kills wins. See the [README](README.md#head-to-head).

*Suggestions for later:* flying a drone other than Kestrel, and a neutral war robot in the middle of an arena.

### 3. Battle royales

Many drones on one large map, and the last one flying wins. A storm wall pushes everyone together, and war robots guard the best pickups. *Suggestion:* 12 drones and about 4 minutes, which suits a phone and is easier to fill than 100.

## Collecting and upgrading

*Suggestions:*

- Start with 5 drones that fly differently, not only stronger ones: an all-rounder, a fast fragile one, a slow armored one, a long-range one, and one that repairs itself.
- Three upgrades each: flight, guns and body, in small steps.
- In battles against people, even out the upgrades or match players of similar strength. Otherwise whoever has played or paid most wins, and new players leave.
- If you ever sell a random drone, Google Play requires you to [show the odds before the purchase](https://support.google.com/googleplay/android-developer/answer/9858738). Letting players choose their drone avoids this.

## Playing against real people

This is the largest decision in the game, because it adds a running cost and a lot of work.

**What it takes.** Two phones can't be trusted to agree on who hit whom, and one could cheat. So a computer you rent runs each match, and the phones send it their thumbs and draw what it reports. You also need player accounts, a way to match players, name filtering, and a way to report people.

**What it costs.** One service, Edgegap, [lists](https://edgegap.com/pricing) $0.00115 per minute for one processor, plus $0.10 per GB of data (checked December 2026). If one processor can run a match, a 4-minute battle royale would cost about half a cent, plus data. That is a rough estimate until we measure it. Accounts and matching cost extra.

**The harder problem is people.** A battle royale needs 12 players online at the same moment, and a new game rarely has them.

**Recommendation: build both battle modes against computer pilots first.** They work without internet and cost nothing to run, and you find out if they're fun. When you go online, computer pilots fill the empty places. The rules are already kept apart from the screen so that a server can run them later. Making the flying feel smooth over a slow connection will still be real work.

## Order of building

1. **Head-to-head against computer pilots**: five opponents and five arenas. Built in 0.2.
2. **Feel.** Play it and adjust the flying, the opponents and the difficulty until it's fun.
3. **Add-ons**, starting with the hook, and a hangar screen to choose drones and weapons.
4. **Puzzle levels** between the 50 fighting levels, with a first one built around the hook.
5. **Battle royale against 11 computer pilots.**
6. **Test with real players**, then decide about going online, starting with head-to-head because it needs only two people.

## Questions for you

1. Is the name free? "Drone Warrior" is also the title of a 2017 book about military drones. Search the app stores and [US trademarks](https://www.uspto.gov/trademarks/search) before you spend money on it.
