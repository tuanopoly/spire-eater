# Spire Eater

A 100-level tower puzzle game for iPhone, the web and Windows, made in Godot 4.7 by Tuan
Nguyen. This is version 2.0.1, the last release.

Tap an enemy weaker than you, beat it and take its power. Then pick the next one. Pick wrong
and the next enemy is too strong.

**[Get it on the App Store](https://apps.apple.com/us/app/spire-eater/id6820155927)** ·
[Play it in the browser](https://towerclimb.tuanopoly.com) ·
[itch.io page](https://tuanopoly.itch.io/spire-eater)

<p align="center">
  <img src="media/01-troll-chief-entrance.jpg" width="200" alt="The Troll Chief makes his entrance on level 25">
  <img src="media/02-chapter-2-finisher.jpg" width="200" alt="The hero lands the last blow in a chapter 2 fight">
  <img src="media/03-named-level.jpg" width="200" alt="The title card of a named level">
</p>
<p align="center">
  <img src="media/04-crown-card.jpg" width="200" alt="The card for a crown, won at the best possible power">
  <img src="media/05-climb-map.jpg" width="200" alt="The climb map with the levels already beaten">
  <img src="media/06-looks.jpg" width="200" alt="The Looks card with outfits and slash colours">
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
- Each chapter has its own enemies and rooms. Wolves and bandits roam the trolls' land,
  spellbooks and imps haunt the Archmage's towers, and bats and shadow knights guard the Dark
  Lord's castle.
- Every 25 levels a boss waits at the top: the Troll Chief, the Archmage, the Champion and
  the Dark Lord. Each has an arena, an entrance and a power bar to fill before the last blow.
  The story plays between them as 17 motion comic scenes.
- Finish a level at its best possible power, without a Bomb or a Wave, to win its crown.
  Crowns unlock outfits and slash colours.
- A climb map shows every level you have beaten and replays any of them.
- Four power-ups help when you are stuck: Hint, Rewind, Bomb and Wave. Every level you win
  cracks the egg. At three cracks you can open it for one to three more.
- Play as a boy or a girl hero. Progress saves on the device, with no account.

The iPhone app has one optional rewarded ad from Google AdMob, offered only when you run out
of hearts. The web and Windows builds have no ads.

## How it is built

The game is about 12,000 lines of GDScript in 10 scripts. `main.tscn` has one node, and
`scripts/main.gd` builds everything else in code.

| Part | Where | How |
| --- | --- | --- |
| Rules | `godot/scripts/rules.gd` | Rooms, forks, brutes, sorcerers, chests and the power-ups, kept apart from the drawing code so the checks can run them headless |
| Levels | `godot/data/levels.json` | 100 levels. The early ones, the named ones and the bosses are hand-made. A generator wrote the rest and a solver checked each one has a way to win. Each level stores the best power it can be won with, which is the crown's target |
| World | `godot/baked/` | Towers, rooms and boss arenas modelled in Blender and baked to pictures, once for each chapter's light: morning, golden, sunset and night. The game lays them out as 2D sprites in a 3D scene, in the HD-2D style |
| Characters | `godot/sprites/chars/` | Drawn pose sheets, cut into frames for idle, jump, attack, hurt and victory |
| Grass | `godot/shaders/grass.gdshader` | About 55 blades a square metre as one MultiMesh, swaying in pixel-stepped wind, based on Dylearn's demo |
| Story | `godot/scripts/story.gd`, `godot/story/` | 17 scenes. Panels stack down a page one tap at a time, with speech balloons and a slow drift on each picture |
| Climb map | `godot/scripts/climb_map.gd`, `godot/sprites/map/` | One stone for each level on a map baked in Blender, with the hero's token on the level in play |
| Saves | `godot/scripts/save_guard.gd` | Reads a save as text first and refuses anything but plain numbers, words and lists, so a crafted file cannot run code |
| Ads | `godot/scripts/ads.gd`, `godot/addons/admob/` | The rewarded ad on iPhone. The ad code starts only after Google's consent check allows it |
| Sound | `godot/sounds/`, `godot/music/` | 43 sound effects and 5 orchestral tracks |
| Checks | `godot/tools/` | Five headless scripts play the rules, the saves, every number on screen, the taps and each level's best power, and fail on a mismatch |

`godot/README.md` has the developer notes: every command-line option, the test levels and
how to rebuild the art. The notes name folders such as `research/`, `design/` and `art/`.
Those are in the private working repository and not in this copy.

This copy uses Google's public test ad IDs in place of the game's own, so a build from it
shows only test ads.

## Run it

1. Install [Godot 4.7](https://godotengine.org/download).
2. Open `godot/project.godot` in the editor.
3. Press Play.

The headless checks run from the command line:

```sh
godot --headless --path godot --script tools/check_rules.gd
godot --headless --path godot --script tools/check_saves.gd
godot --headless --path godot --script tools/check_numbers.gd
godot --headless --path godot --script tools/check_taps.gd
godot --headless --path godot --script tools/check_best.gd
```

## How it was made

Tuan made the game with AI tools in two months, from the first commit on 2026-09-28 to
version 2.0.1 on the App Store on 2026-11-27. Claude Code wrote most of the code. The first
characters, the story pages and the egg were drawn with GPT Image models. The chapter
2 to 4 enemies came from the Qwen Image model, run on Tuan's own PC, and were then cut out
and pixel-edited by scripts. The sound effects come from ElevenLabs. The music is human-made,
by Cristian Escalona.

## Licence

This repository is here to show the work. You may read the code and run the game for
yourself. You may not copy, change, publish or sell the game, its code or its art. See
`LICENSE`.

The fonts, textures, grass, music, ad plugin and engine come from other people under their
own licences. `LICENSES.md` lists each one with its source and terms.
