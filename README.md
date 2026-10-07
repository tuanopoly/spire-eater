# Spire Eater

A 100-level tower puzzle game for phones, the web and Windows, made in Godot 4.7 by Tuan
Nguyen.

Tap an enemy weaker than you, beat it and take its power. Then pick the next one. Pick wrong
and the next enemy is too strong.

**[Play it in the browser](https://towerclimb.tuanopoly.com)** ·
[itch.io page](https://tuanopoly.itch.io/spire-eater)

<p align="center">
  <img src="media/01-fight.jpg" width="200" alt="The hero fights an enemy in a tower room">
  <img src="media/02-egg-jackpot.jpg" width="200" alt="The egg cracks open and pays out three power-ups">
  <img src="media/03-story-dark-lord.jpg" width="200" alt="A comic page from the story with the Dark Lord">
</p>
<p align="center">
  <img src="media/04-wave-victory.jpg" width="200" alt="The Wave power-up clears a tower">
  <img src="media/05-story-archmage.jpg" width="200" alt="A comic page from the story with the Archmage">
  <img src="media/06-title-boss-level.jpg" width="200" alt="The title screen over a boss level">
</p>

## The game

The puzzle comes from the fake tower-climb ads on mobile. Those ads show a game that does not
exist, so this project builds a real one and makes it worth solving.

- 100 levels in four chapters. Each tower opens only when the one before it is clear.
- Potions add power, traps take it away, gold gems multiply it, crystals halve it, and a
  mirror sets your power to its number. The order you take them in decides the level.
- Forked floors make you pick one of two doors and lose the other for good.
- Trolls double every time a room in their tower is cleared. Feed them and they pay more,
  until they outgrow you. Sorcerers steal a tenth of your power for every move made in their
  tower.
- Every 25 levels a boss waits at the top: the Troll Chief, the Archmage, the Champion and
  the Dark Lord. Between chapters, the story plays as motion comic pages.
- Four power-ups help when you are stuck: Hint, Rewind, Bomb and Wave. Clear levels without
  losing a heart to crack the egg, which holds one to three more.
- Play as a boy or a girl hero. Progress saves on the device. No account and no tracking.

## How it is built

The whole game is about 7,200 lines of GDScript. `main.tscn` has one node, and
`scripts/main.gd` builds everything else in code.

| Part | Where | How |
| --- | --- | --- |
| Rules | `godot/scripts/rules.gd` | Rooms, forks, brutes, sorcerers, chests and the power-ups, kept apart from the drawing code so the checks can run them headless |
| Levels | `godot/data/levels.json` | 100 levels. The early ones and the bosses are hand-made. A generator wrote the rest and a solver checked each one has a way to win |
| World | `godot/baked/` | Towers and rooms modelled in Blender and baked to pictures, once for each chapter's light: morning, golden, sunset and night. The game lays them out as 2D sprites in a 3D scene, in the HD-2D style |
| Characters | `godot/sprites/chars/` | Drawn pose sheets, cut into frames for idle, jump, attack, hurt and victory |
| Grass | `godot/shaders/grass.gdshader` | About 55 blades a square metre as one MultiMesh, swaying in pixel-stepped wind, based on Dylearn's demo |
| Story | `godot/scripts/story.gd`, `godot/story/` | Nine scenes. Panels stack down a page one tap at a time, with speech balloons and a slow drift on each picture |
| Sound | `godot/sounds/`, `godot/music/` | 28 sound effects and 5 orchestral tracks |
| Checks | `godot/tools/` | `check_rules.gd`, `check_saves.gd` and `check_numbers.gd` play the rules, the saves and every number on screen headless, and fail on a mismatch |

`godot/README.md` has the developer notes: every command-line option, the test levels and
how to rebuild the art.

## Run it

1. Install [Godot 4.7](https://godotengine.org/download).
2. Open `godot/project.godot` in the editor.
3. Press Play.

The headless checks run from the command line:

```sh
godot --headless --path godot --script tools/check_rules.gd
godot --headless --path godot --script tools/check_saves.gd
godot --headless --path godot --script tools/check_numbers.gd
```

## How it was made

Tuan made the game with AI tools and is recording the process for a YouTube video. Claude
Code wrote most of the code. The characters, story pages and the egg were drawn with GPT
Image models and then cut and fitted by scripts. The sound effects come from ElevenLabs. The
music is human-made, by Cristian Escalona.

## Licence

This repository is here to show the work. You may read the code and run the game for
yourself. You may not copy, change, publish or sell the game, its code or its art. See
`LICENSE`.

The fonts, textures, grass, music and engine come from other people under their own
licences. `LICENSES.md` lists each one with its source and terms.
