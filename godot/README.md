# Tower Climb in Godot

A test of moving Tower Climb from the web to Godot 4.7, for the Android and iOS apps and
the HD-2D art style. It plays the climb from level 1 to 100: a new player picks the boy or
the girl hero and starts at level 1, each win opens the next level, and after level 100 the
climb starts again at 1. The save keeps the level in progress. The web game in the folder
above is still the real game.

## What is here

| Path | What it holds |
| --- | --- |
| `project.godot` | Settings. Portrait, 390 by 844, the Mobile renderer. |
| `main.tscn` | One node. `scripts/main.gd` builds everything else in code. |
| `scripts/rules.gd` | The rules a level needs to play, ported from `src/game/rules.js`: entering rooms, brutes, sorcerers, forks, labels, chests and the four power-ups (Hint, Rewind, Bomb, Shockwave). No coins or shop yet. `tools/check_rules.gd` and `scripts/check-godot-rules.mjs` in the folder above print the same lines from both games, to compare. |
| `scripts/main.gd` | Lays out the baked towers and rooms, and runs the characters, labels, camera, taps, fights and the test options. |
| `tools/check_saves.gd` | Plays wins, chests, Bombs, Shockwaves, story scenes and Back with saving turned off, keeps each save the game would have written, and opens a new game from each one. It fails if a chest pays twice, a power-up is spent twice, or a scene or the ending is lost or played early. Run it with `godot --headless --path godot --script tools/check_saves.gd` after any change to saving or to what happens after a win. |
| `tools/check_numbers.gd` | Walks every position a player can reach on all 100 levels and reads the hero's number against each fight, mirror and curse as the screen shows them. It fails if a fight he loses shows him the bigger number, a fight he wins does not, or two different numbers read the same. Run it with `godot --headless --path godot --script tools/check_numbers.gd` after any change to how numbers are written. |
| `scripts/story.gd` | The story scenes as motion manga: the panels stack down a paper page, one tap at a time, with speech balloons, a Skip button and a slow drift on each picture. |
| `story/scenes.json`, `story/panels/` | The nine story scenes' words and their panel pictures. A scene plays once: the intro before level 1, and the others after winning levels 24, 25, 49, 50, 74, 75, 99 and 100. Settings > Story plays the seen ones again. The pictures come from `art/story/` in the folder above. |
| `scripts/world_label.gd` | A number pinned to a point in the world but drawn flat on top, so it stays sharp. |
| `baked/LIGHT/` | The world, baked in Blender for one chapter's light: a tower shell for 1 to 6 rooms with see-through openings, the five rooms, the fork room with its two gates, the walled-up room, and the far layer for phones and wide screens. `towers.json` says where the feet lines and openings fall in each picture. All four chapters' light is baked: `morning`, `golden`, `sunset` and `night`. |
| `sprites/chars/` | The drawn hero, his attack pose, the enemies (skeleton, wisp, dark knight, goblin, sorcerer) and the six pickups, with no added outline since 2026-10-01, plus the glow behind the pickups. |
| `sprites/fx/` | The effects in chunky pixels, drawn by `art/tools/pixel_effects.py` in the folder above: the sword cut, the victory rays, the ring of light, the Hint's oval, the shadow every character stands on and the sparkles in the air. Also each chapter's light over the screen, with its dark edges. |
| `data/levels.json` | All 100 levels, written by `node scripts/export-godot.mjs` in the folder above. |
| `data/sprites.json`, `sprites/` | Placeholder sprites, now unused except as a fallback. They are the web game's 3D models drawn as 32-pixel art by `tools/bake-sprites.html`. |
| `fonts/lilita-one.woff2` | The game's font, from `@fontsource/lilita-one`. |
| `fonts/bubble-sans.otf`, `fonts/bangers.ttf` | The story's lettering: Bubble Sans for speech and Bangers for shouts, both under the SIL Open Font License. |
| `fonts/jersey-10.ttf` | The pixel font for the numbers in the world, Jersey 10 from Google Fonts, under the SIL Open Font License in `fonts/OFL-Jersey10.txt`. |
| `sprites/grass/`, `shaders/grass.gdshader` | The swaying grass over the baked ground. The blade pictures and the wind code are Dylearn's, under CC BY 4.0 and MIT; see `LICENSES.md` in the folder above. `main.gd`'s `_build_grass` scatters about 55 blades a square metre (for 0.6-metre blades; more for smaller) where the golden bake's ground is green, as one MultiMesh. |

## Run it

Open the folder in the Godot 4.7 editor and press Play, or from Git Bash:

```sh
./run.sh 390x844                  # phone size
./run.sh 1280x800 --level=50      # wide, another level
```

Options after the size are for automated runs. `--moves=0,1,0;0,2,0` taps rooms as tower,
floor and door. `--shots=3:E:/tmp/a.png` saves a screenshot 3 seconds in. `--quit` exits
after the last screenshot. The shot path must be a Windows path.

The options work only in test builds, so a player cannot type `?level=60` or
`?items=bomb:99` into the address and keep it: debug runs (the editor, `./run.sh`, the
headless tools, `--export-debug`) and the "Web test" export preset. The "Web" preset, the
one to publish, ignores them. A test web build:
`godot --headless --path . --export-release "Web test" build/web-test/index.html`. There
the page's address takes the same options: `index.html?level=60` opens another level, and
`index.html?level=60&fps` adds a frame counter. `--touch` acts as a touch screen on the
desktop, and `--tapsizes` prints every button's size on screen in points. To try the web
build on a phone, export it, run `python ../../tools/serve_web.py` from `build/web/`, and open port 8060
through a tunnel such as `cloudflared tunnel --url http://127.0.0.1:8060`. The server sends
the files compressed, which takes the download from 58 MB to 28 MB.

The web build draws at no more than twice the page's size, even on a phone screen with three
pixels to the point, and goes without the glow (`--noglow` turns it off elsewhere). Neither
build smooths edges any more (`--msaa=2` brings it back). On a software GPU standing in for a
weak phone, the three took level 30 from 5.3 to 14.3 frames a second, and the game looks
the same. `--scale=0.6` draws the 3D at 60% of the screen's pixels, for tests.

No tower has more than four rooms, a chest's room included (`MAX_ROOMS` in
`src/game/generator.js`), so the close view never has to step back far. Levels are bigger by
having more towers, up to five.

Level 0 is a test level with every kind of enemy and pickup, in `data/test-level.json`. Open
it with `--level=0` or `?level=0`. Clearing each tower from the bottom up, left door at both
forks, wins it.

The four power-up buttons at the bottom work as in the web game, except Rewind. Here Rewind
starts the whole level over and costs no heart. In the web game it goes back to the start
of the open tower, which cannot undo a mistake made in an earlier tower.

The game says so the moment a level can no longer be won. With a Rewind to hand, the line
above the buttons points at it. Without one, or on a boss level, a card offers to start
over for a heart. The check is the Hint's search, which takes at most about 1 ms here.

The player's power-ups, opened chests, hearts, settings and the level in progress are saved
in `user://settings.cfg`. The game saves the level after every move, Rewind, Bomb and
Shockwave, and after a Hint, so a phone that closes the game puts the hero back in the same
room on return, with the same power and any Hint already paid for. A move cut off halfway
is played again from before it. A death costs its heart the moment the rules call it,
before it plays, so closing the game cannot dodge it. If the level has been made again
since the save, it starts over.

Out of hearts gives three new hearts on the same level, free, from one "Get 3 hearts"
button. Until 2026-10-06 it offered "Watch ad", a three-second stand-in for an ad, or a step
back a level with one heart; App Review rejects placeholder ads, so Tuan chose the free
refill for the first release. A level won after a refill does not crack the egg. The hearts
stay at nothing in the save until the player taps, so closing the game brings the card back.

The egg sits in the top bar beside the hearts. Each level won without losing a heart
cracks it, and a lost heart mends it, unless it is ready. At three cracks it glows and
shakes until the player taps it. It holds one power-up 6 times in 10, two 3 times in 10
and three once in 10, each a Hint, Rewind or Bomb 3 times in 10 or a Wave once in 10.
The egg flies to the middle and grows to about three fifths of the screen's width. It
shakes three times, harder each time, as light flares out of its cracks and chips fly off.
Then the tip blows off, light pours up out of the open egg, and the prizes pop out one at a
time with a rising ding, each on a gold beam. Three prizes are the jackpot: a gold flash
and JACKPOT! Then each prize flies to its button. A tap skips to the prizes. `--egg=3`
makes it ready for a test and `--eggprizes=hint,bomb` picks what it gives. Its pictures
come from `art/egg/egg-sheet.png` in the folder above, drawn by an image model in the
items' style, cut up by `art/tools/egg_frames.py`.

`--nosave` starts as a new player and saves nothing, and `--items=hint:2,bomb:1` sets the
power-ups. In `--moves`, a power-up's name uses it and `card` presses the button on the
card that is showing, as in `--moves="0,0,0;bomb;hint;card"`. `tools/make_icons.gd` draws
the sword and skull label icons to `sprites/ui/`. The power-up icons are drawn pictures in
`art/ui/power-icons/`, cut out with `art/tools/qwen_cutout.py` and fitted to the buttons with
`art/tools/power_icons.py`.

An enemy's number carries a sword when the hero can beat it and a skull when it would kill
him, so safe and deadly do not depend on green and red alone. `--labels=plates` adds a dark
plate behind every number, and `--labels=plain` shows the old colour-only numbers. The bars
keep clear of the phone's notch and gesture bar, and `--safe=59,34` fakes those on the
desktop. Buttons are at least 52 units, as `research/2026-10-01-mobile-ux-ui-accessibility/report.md`
in the folder above asks.

The game opens on a title screen with the logo over the level, and a tap goes on to the
hero picker or the level. `--moves`, `--shots`, `--picker`, `--settings`, `--credits` and
`--privacy` skip it so automated runs work as before. `--title` shows it anyway, and with
it the first `card` in `--moves` taps it away. `python art/tools/ui_art.py` in the folder
above draws the logo, `splash.png`, which shows while the game loads, and the app icon
`icon.png`.

A chapter boss's name shows across the screen for about two seconds as the level opens.
A retry after a death does not show it again. After level 100 the ending has its own
screen: THE LAND IS SAVED over the hero, with gold confetti, above the card.

The gear beside the hearts opens the settings card: Screen shake, Vibration and Reduce
motion, all saved. `--noshake` starts with the shake off, `--calm` with Reduce motion on, and
`--settings` opens the card at the start.

Each chapter's light is pushed by tinting the baked pictures and adding one picture over the
screen, which warms the sky and darkens the edges. Sparkles drift in the air in the chapter's
colour, and stop with Reduce motion. `--noair` leaves out the sparkles and the dark edges,
for before-and-after pictures.

`--story=24` plays that story scene at the start, and `--storyauto=0.6` turns its pages by
itself, stopping on the last one, for screenshots. `--storygrid` draws a grid over the page in page units
and leaves out the balloons, for placing them in `art/tools/story_plan.py`. `--moves="solve;card"` wins the level
with the Hint's moves and taps Next level.

`--watch=1,0,4.5` holds the view on one room, given as tower, floor and metres across, for
close-up recordings of a fight.

`--bands` shades the top and bottom of the screen, which are kept for the UI. `--start=A` or
`--start=C` tries the other two places the hero can start: his own tower as tall as the
first one, walled up above his room, or no tower and the grass. The default, B, is Tuan's
pick: his one-room tower at the left edge, with the first tower near the middle.

`./run.sh 390x844 --moves="0,1,0;0,2,0;0,0,0;0,3,0;1,1,0;1,3,0;1,0,0;1,2,0;2,1,0;2,0,0;2,2,0;2,3,0"`
plays level 33 to the end. It finishes on 4.5M, the same 4,503,200 the web rules give.

## To update

To bake the world again after a change to the Blender scripts, run
`art/rooms/blender/bake_godot.sh golden` from the folder above. Leave out the light to bake
all four chapters. Each light takes about two and a half minutes on the RTX 5080. Then open
the editor, or run Godot with `--headless --import`, so it picks up the new pictures. The
baked pictures import as lossy WebP with mipmaps: see any `baked/*/*.png.import`. A new
picture gets Godot's default import settings, so copy those four lines into its `.import`.

To redo the characters after a new drawing, run `python art/tools/godot_assets.py chars`.
The two heroes' frames come from their pose sheets: the boy's in `art/characters/knight/frames-v5/`, the girl's in `art/characters/heroine/frames/`. After a new sheet, cut it first, for example with
`python art/tools/cut_sheet.py --join 15 art/characters/heroine/sheets/heroine-pose-sheet.png art/characters/heroine/frames idle breathe crouch air land windup lunge follow hurt defeated`,
and cut the victory pose with `art/tools/cutout.py`.
A new picture needs the same import lines as the others: copy the `[params]` block of
`sprites/chars/hero.png.import` into its `.import`.

After a change to the levels in the web game, run `node scripts/export-godot.mjs` from the
folder above. To redraw the placeholder sprites, open `/tools/bake-sprites.html` on the web
dev server, save `window.__bake` as JSON, and pass its path to the same script.
