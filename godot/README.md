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
| `scripts/finger_scroll.gd` | Drags a card's list 1:1 with the finger. `_keep_fitted` in `main.gd` gives one to Looks, Settings, Credits, Privacy, Licences and the Story list. |
| `tools/check_saves.gd` | Plays wins, chests, Bombs, Shockwaves, story scenes and Back with saving turned off, keeps each save the game would have written, and opens a new game from each one. It fails if a chest pays twice, a power-up is spent twice, or a scene or the ending is lost or played early. It also plays the ad consent steps on a fake SDK and opens hostile and damaged saves. Run it with `godot --headless --path godot --script tools/check_saves.gd` after any change to saving or to what happens after a win. |
| `tools/check_taps.gd` | Presses and lets go through the viewport with a room under the finger, from the real title, which every test option skips: the title, a new player's hero picker and intro, every sheet, the egg and story pages. Also a slider's drags, the map's Back, the advice's room on a short phone, the fake ads, a view that holds still from the title on at 4 phone sizes, a tap on a new level's first frame, a tap aimed at the press, no tap carried across a level change, a card or a title, a tap through the map's fade, and the egg's words over a new level. Run it with `godot --headless --path godot --script tools/check_taps.gd` after any change to a full-screen layer or to input. |
| `tools/check_best.gd` | Plays every level's `best_order` from `data/levels.json` and expects a win at exactly its `best` power, then runs its own search over every order and door and expects nothing higher. Run it with `godot --headless --path godot --script tools/check_best.gd` after `node scripts/export-godot.mjs`. |
| `tools/saves-v1/`, `tools/make_v1_saves.gd` | Ten real saves from 1.0 and 1.1 (a new player, one in the middle of level 33, a ready egg, out of hearts, and a second climb), written on 2026-10-29 by the old games' own `main.gd`. `check_saves.gd` opens each one in 2.0. |
| `tools/time_rooms.gd` | Plays levels with the Hint's moves and prints how long each room holds the game before the next tap can play: `godot --headless --path godot --script tools/time_rooms.gd -- --levels=10,33 [--fast]`. |
| `tools/check_numbers.gd` | Walks every position a player can reach on all 100 levels and reads the hero's number against each fight, mirror and curse as the screen shows them. It fails if a fight he loses shows him the bigger number, a fight he wins does not, or two different numbers read the same. Run it with `godot --headless --path godot --script tools/check_numbers.gd` after any change to how numbers are written. |
| `scripts/story.gd` | The story scenes as motion manga: the panels stack down a paper page, one tap at a time, with speech balloons, a Skip button and a slow drift on each picture. |
| `story/scenes.json`, `story/panels/` | The 17 story scenes' words and their panel pictures. A scene plays once: the intro before level 1, and the others after winning levels 8, 16, 24, 25, 32, 41, 49, 50, 57, 66, 74, 75, 82, 91, 99 and 100. Settings > Story plays the seen ones again. The pictures come from `art/story/` in the folder above, see Story beats. |
| `tools/add_story_beats.py` | Writes the 8 scenes of 2.0 into `story/scenes.json` and copies their pictures from `art/story/overhaul/` into `story/panels/`. `art/tools/story_plan.py` and `story_export.py` know only the first 9, so run this after either. `--preview DIR` draws rough pages for placing balloons. |
| `scripts/boss_bar.gd` | The power bar of a story boss's level, see Boss shows. |
| `scripts/climb_map.gd` | The climb map with its 100 stones, see Climb map and replays. |
| `baked/arenas/` | The four boss arenas: each one's tower shell, top room and marks, see Rooms and arenas. |
| `scripts/world_label.gd` | A number pinned to a point in the world but drawn flat on top, so it stays sharp. |
| `baked/LIGHT/` | The world, baked in Blender for one chapter's light: a tower shell for 1 to 6 rooms with see-through openings, the five rooms, the fork room with its two gates, the walled-up room, and the far layer for phones and wide screens. `towers.json` says where the feet lines and openings fall in each picture. All four chapters' light is baked: `morning`, `golden`, `sunset` and `night`. |
| `sprites/chars/` | The drawn hero, his attack pose, the enemies (skeleton, wisp, dark knight, goblin, sorcerer) and the six pickups, with no added outline since 2026-10-01, plus the glow behind the pickups. Since 2.0 also the twelve enemies of chapters 2 to 4, see Chapter casts. |
| `tools/add_casts.py` | Copies the twelve approved chapter enemies from `art/overhaul/` into `sprites/chars/` and adds them to `chars.json`. `python art/tools/godot_assets.py chars` writes `chars.json` from scratch and leaves them out, so run this after it. |
| `tools/add_overhaul_art.py` | Copies the outfits, slash colours, crown and climb map from `art/overhaul/` into `sprites/`. Rerun it for the artist's fixes; see Adding the art. |
| `sprites/fx/` | The effects in chunky pixels, drawn by `art/tools/pixel_effects.py` in the folder above: the sword cut, the victory rays, the ring of light, the Hint's oval, the shadow every character stands on and the sparkles in the air. Also each chapter's light over the screen, with its dark edges. |
| `data/levels.json` | All 100 levels, written by `node scripts/export-godot.mjs` in the folder above. Each level has `best`, the highest power it can be won with and no power-up, and `best_order`, one order of `[tower, floor, door]` taps that reaches it (`scripts/best-power.mjs`). A crown is for a win at `best`. The twelve named levels also have `name` and `hint`, see Named levels. |
| `data/sprites.json`, `sprites/` | Placeholder sprites, now unused except as a fallback. They are the web game's 3D models drawn as 32-pixel art by `tools/bake-sprites.html`. |
| `fonts/jersey-10-spire-ui.ttf` | The font of every interface word since 2026-10-30, written by `tools/make_ui_font.py` from `jersey-10-spire.ttf`. It changes the em from 1400 to 1500 units, so sizes 60, 40, 30 and 20 draw the kit's 56, 37.33, 28 and 18.67. Godot's font sizes are whole numbers. |
| `scripts/ui_kit.gd` | The warm UI kit's sizes, colours, plates and word styles, shared by `main.gd`, `climb_map.gd` and `story.gd`. See The warm UI. |
| `fonts/bubble-sans.otf`, `fonts/bangers.ttf` | The story's lettering: Bubble Sans for speech and Bangers for shouts, both under the SIL Open Font License. |
| `fonts/jersey-10-spire.ttf` | The pixel font for the numbers in the world and on the map, Jersey 10 from Google Fonts with one change by the artist: the 1 is one font pixel wider, so "11" does not run together at small sizes (`art/overhaul/ui/README.md`). Under the SIL Open Font License in `fonts/OFL-Jersey10.txt`. |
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
in `user://settings.cfg`. It is save version 2 since 2.0, as `design/crowns-and-outfits-v1.md`
in the folder above sets out. Version 2 adds the crowns, the highest level opened, the climbs
finished and the hero's looks, and keeps each opened chest as `"LEVEL:INDEX"`, since level 45
will have two. A version 1 save from 1.0 or 1.1 is copied to `settings-v1.cfg` once, moved
on and written as version 2 the moment the game opens, with every version 1 key as it was.
The level id that tells a remade level leaves out `best` and `best_order`, so a 1.x player in
the middle of a level comes back to the same room. The game saves the level after every move, Rewind, Bomb and
Shockwave, and after a Hint, so a phone that closes the game puts the hero back in the same
room on return, with the same power and any Hint already paid for. A move cut off halfway
is played again from before it. A death costs its heart the moment the rules call it,
before it plays, so closing the game cannot dodge it. If the level has been made again
since the save, it starts over.

Since 2.0.1 `scripts/save_guard.gd` reads the save, its temporary copy and its backup. Godot's
ConfigFile parser can build objects and load resources from values such as `Object(...)` or
`Resource("res://...")`, so the guard checks the text before the parser sees it. It lets
through only sections, simple keys, strings, StringNames, numbers, `true`, `false`, `null`,
`nan`, `inf`, arrays and dictionaries, which is all the game writes. It refuses any other
word, any call such as `Object (` or `load(`, any `://` path, and any file over 256 KB, then
hands the parser the text it checked. The game treats a refused file like a damaged one: it
keeps a copy as `FILE.bad`, then tries the next copy, then starts a new game. Every save the
game writes is read back through the same check before it replaces the old one.

Each field of the level in progress is checked too: the level number, the id, the Hint, the
power-ups spent, and the snapshot's power, open tower, rooms, doors and the hero's room, with
their types, counts and ranges, and then against the level as it is built. A bad field starts
that level fresh, keeps the rest of the save and a copy of the file as `.bad`. A bad level
number opens the highest level reached. Lists are cut to a length no real save reaches, and
numbers are held in range.

The save stays a ConfigFile rather than moving to JSON. With the text check, the parser never
sees anything but plain data, and that was the whole of the audit's concern. Every 1.0, 1.1
and 2.0 save on a phone would still need the checked ConfigFile path to move on, so JSON would
add a second format and a second backup chain to code that real saves depend on, in a security
patch, with no further protection. `tools/check_saves.gd` opens saves with an object, a
resource, a file path, a typed array and a 256 KB pad, and 21 with a wrong field inside the
level in progress, and checks that each opens a working game.

Out of hearts, when an ad is ready, offers "Watch ad" for three hearts on the same level or
"Back to level N" with one heart; on level 1 the second choice is "Try again". The ad is a
Google AdMob rewarded video, on the iPhone only, from `scripts/ads.gd` and the Poing Studios
plugin in `addons/admob` (version 1.1, 2026-10-29). On an iPhone with no ad ready, offline or
after closing the ad early, only the step back shows, with "Look for an ad" to ask again. The
web and Windows have no ads, so there the card gives three hearts free from one "Get 3
hearts" button, as in 1.0.0. The test option `ad=ready` fakes a loaded ad with a two-second
stand-in, `ad=close` one closed early, `ad=fail` one that cannot show and `ad=none` a phone
with no ad loaded. Every build shows Google's test ads until `USE_TEST_ADS` in `scripts/ads.gd`
is set to false for the release build. `overhaul` keeps it false, and `overhaul-tf` is the same
game with one commit setting it true, for the TestFlight builds Tuan plays. `ad=close` and `ad=fail` use up the fake ad, so the card
after them says why and offers only the step back. The hearts
stay at nothing in the save until the player taps, so closing the game brings the card back.

Since 2.0.1 the ad SDK starts, and an ad loads, only when Google's consent tool allows ad
requests: the consent status is OBTAINED or NOT_REQUIRED, the test Google's
`canRequestAds()` makes (the plugin exposes the status but not that call). `Ads.may_request`
holds the test. The game checks the status the SDK kept from the last session at start, then
again after the consent update, after Google's form closes, and after an update error, which
leaves the kept status in place. So a returning player who consented gets an ad offline, and a
new player whose check fails gets none. With no consent the card acts as it does offline: "No
ad is ready right now" and the free step back. When the player closes the form from "Ad privacy
choices", the ad loaded under the old answer is destroyed, and a new one loads only if the new
answer still allows ads. The SDK calls sit in `Ads.GoogleSdk`; `tools/check_saves.gd` plays each
of these paths on a fake SDK. What a real iPhone must still show: the form, the tracking prompt,
and an ad after consent.

The egg sits in the top bar beside the hearts. Each level won cracks it. Running out of
hearts mends it, unless the player watches the ad or the egg is ready (Tuan, 2026-10-29;
until then only a level won without losing a heart cracked it, and any lost heart mended it). At three cracks it glows and
shakes until the player taps it. It holds one power-up 6 times in 10, two 3 times in 10
and three once in 10, each a Hint, Rewind or Bomb 3 times in 10 or a Wave once in 10.
The first three eggs a player opens hold 2, 1 and 3 prizes, so a new player sees the
jackpot by the 9th win. The save counts the eggs opened in `egg/opened`; a save from before
2026-10-30 reads as 0.

Since 2026-10-30 the egg follows `design/egg-opening-v1.md`, after Tuan found the opening
"too fast" on his phone and asked for it to be "addictive". `_play_crack` plays a win's
crack 1.70 s into the win, after the fanfare: a copy of the top-bar egg grows, winds up,
takes its crack with chips and sparks and "1/3" or "2/3", and goes back in 0.85 s. The
third crack takes 1.45 s and ends with "Egg ready!", a glow and a gold ring that pulses
every 2.4 s. The save has the crack at the win; only the picture waits.

`_egg_opening` plays the opening: the egg flies to the middle, holds a breath, and shakes at
0.60, 1.05 and 1.50 s, and a fourth time with gold rain when it holds three. The tip blows
off, every beam rises at once, and a reel at the top of each beam spins the four power-ups
at 10 a second over a fountain of gold sparks, ticking. Reel k stops after 10 + 4k steps,
hard on its prize, with a white star (`sprites/fx/star.png`), a ring and a higher chime;
the middle of three stops last. The loop of icons is fixed, so a Wave passes every fourth
icon on every reel and no reel slows near one. One prize is back to play at 4.35 s, two at
4.85 s and three at 6.00 s. From the fourth egg a tap brings the next beat forward and
never skips a stop; the first three play at full length. A big light beat less than 0.40 s
after the last loses its light (`_egg_light`), which keeps every area to 3 flashes a second.
Reduce motion keeps every beat's time and sound and cross-fades instead of moving.

`egg-crack`, `egg-tick` and `egg-reel` are not made yet. `_egg_sound` plays each from
`sounds/` once its mp3 is there, and the clicks and chimes the spec names until then.
`--egg=3` makes the egg ready for a test, `--eggprizes=hint,bomb` picks what it gives,
`--eggopened=3` sets the eggs opened, and `--eggtimes` prints each beat as `egg BEAT MS`.
Its pictures come from `art/egg/egg-sheet.png` in the folder above, drawn by an image model
in the items' style, cut up by `art/tools/egg_frames.py`.

Since 2026-10-30 the chests follow `design/mystery-chests-v1.md`, after Tuan's note "I don't
want the chest to show what's in it". A closed chest shows a gold "?" where its prize's name
was, and a white glint on its lid every 2.4 s. Its prize stays the one in `data/levels.json`.
When the hero lands in its room, the "?" pops, the chest rattles at 0.08 and 0.19 s and locks
in at 0.30 s: the open picture, a white star, a ring in the prize's colour, turning rays and
the prize's icon rising out of it, "+BOMB" above at 0.38 s. The move gives input back at
0.55 s, and a room tapped meanwhile plays then. The icon flies to its button and lands at
0.90 s, and only then does the button count it. A Wave adds a second purple ring, "Rare!" and
the Wave's boom, frees input at 0.75 s and lands at 1.10 s. With Fast play there is one
rattle and every beat after it comes 0.15 s sooner. A Bomb or the Wave locks a chest in when
the blast reaches it, two chests in one blast at least 0.25 s apart. The hero's number fades
while the prize rises over it, and the advice box fades if the words would cover it. An open
chest has no label; it said EMPTY until then. `--chesttimes` prints each beat as `chest BEAT
MS`, and `--chestitem=shockwave` puts that prize in every closed chest.

Four smaller reward moments come from `research/2026-10-30-reward-moments/report.md`. A boss
level's card title names the boss, "Troll Chief beaten!". The card counts the power up from 0
over 0.5 s with rising ticks; a crowned win stamps the crown at 0.65 s with the white star
and adds "Crown!" at 0.80 s, and a missed crown shows "Best is" when the count ends. After the
ad or the free refill the hearts pop back 0.15 s apart, and when the ad kept a cracked egg,
the egg hops and "Egg kept" shows under it for 1.0 s. An outfit or slash card shows the new
look dark, lifts it to colour at 0.30 s under the star, pops the name with the crown sting at
0.70 s and takes taps from 1.00 s. `--cardtimes` prints these beats as `card BEAT MS`.

The egg's dim fades over the whole 0.55 s flight home. The advice box fades out while the egg
opens. On a screen under 731 layout units tall (600 points on a 320-point phone), the crack's
"2/3" waits until VICTORY! has gone.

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

The gear beside the hearts opens the settings card: Screen shake, Vibration, Reduce motion
and Fast play, all saved. `--noshake` starts with the shake off, `--calm` with Reduce motion on, and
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

## Crowns

A level's crown is for a win at its `best` power with no Bomb or Wave used in that try. A try
starts when the level opens and again after a death, a restart or a Rewind; a Hint is
allowed. The clear card's second line says "Power 15. Crown!" with a crown. The power counts
up first and the crown stamps on after it (see the chests above). A lower win says "Power 546." and "Best
is 576.", and the first such card adds "Win with the best power, and no Bomb or Wave, for a
crown." once. A win with a Bomb or Wave says the crown needs a win without them. The two
numbers get as many digits as it takes to tell them apart. The crown is art's icon,
`sprites/ui/crown.png`, shown 45 points tall, 3 points an art pixel. The first crown on a level plays the crown sting,
`sounds/crown.mp3`, take 1 of `audio/overhaul/crown` in the folder above, cut to 1.0 second
at level 2 loudness by `audio/tools/apply_sound_rules.py`. The ending card
adds the same line. Every win with no Bomb or Wave keeps its power, the level's highest, for
the climb map.

## Chapter casts

Each chapter has its own three plain enemies and its own guard boss, from
`design/chapter-casts-v1.md` in the folder above. They take the slime's, goblin's, skeleton's
and dark knight's places, with the same numbers and rules: the weakest third of a level's
enemies draw as the first, the middle third as the second, the rest as the third, and the
guard stands on every boss room but the story bosses'.

| Chapter | Levels | Weakest | Middle | Strongest | Guard boss |
| --- | --- | --- | --- | --- | --- |
| 1 | 1 to 25 | slime | goblin | skeleton | red dark knight |
| 2 | 26 to 50 | wolf | bandit | berserker | bandit lord |
| 3 | 51 to 75 | imp | spellbook | living armour | basilisk |
| 4 | 76 to 100 | bat | gargoyle | shadow knight | black wyvern |

`CASTS` in `main.gd` holds the table, `DRAWN` each one's height as a share of the boy hero's 39
art pixels (the wolf is 26 pixels, so 0.67) and how high it floats (the imp, spellbook and bat
hover). Each new enemy falls the way one of the first cast does, in its own colour
(`FALL_STYLE`, `FALL_BURST`), with one of the old cries (`FALL_SOUND`). Only the red dark knight
is tinted. The troll and the sorcerer look the same in every chapter, since their looks are
their rules. `--cast=3` draws chapter 3's cast on any level, so `--level=0 --cast=3` shows
every one of its enemies. All twelve were approved on 2026-10-29; the shadow knight's plate
lines and the basilisk's sparkle are polish for week 5.

## Named levels

Twelve levels have a name and a theme, from `design/named-levels-v1.md` in the folder above,
made only from rules the player already knows. `NAMED_LEVELS` in `src/game/generator.js`
holds each theme, and `NAMED_SALTS` the run of the generator each one comes from, picked on
2026-10-29 by `node scripts/pick-named-levels.mjs` as the run inside the level's difficulty
window nearest its aim. Level 60 keeps its 2026-10-07 layout. Level 95 needed the spec's first
loosening step, so one of its five towers has no mirror; no other level needed one.

| Level | Name | What it bends |
| --- | --- | --- |
| 30 | The gem vault | 3 or 4 gems, 2 of them ×2, one behind a fork door |
| 35 | The hall of mirrors | A mirror in every tower, 3 or more going up or down by timing |
| 40 | The troll pen | Three trolls: the pair, and one alone in another tower. Salt 22 since the producer's call of 2026-10-29, between levels 39 and 41 |
| 45 | Treasure tower | Two chests, a Rewind and a Bomb, in two towers |
| 55 | The crossroads | One middle tower with a fork on all 4 floors, 5 forks in all |
| 60 | The silver mirror | Unchanged, with its 16M mirror |
| 65 | The sprint | 3 towers of 4 rooms, easier than its neighbours on purpose |
| 70 | The thieves' den | Two sorcerers in one tower, so a move there costs 19 percent |
| 80 | The cursed stair | 5 or more traps and crystals, 7 plain enemies at most |
| 85 | The great vault | 3 or 4 gems, one in the sorcerer's tower |
| 90 | The war camp | Three trolls, five towers |
| 95 | The mirror maze | A mirror in four of the five towers |

As a named level opens, the boss banner shows its name under "Level 30" in gold, once per
visit as a boss's does, and the advice line is the level's `hint`. The clear card of the level
before it says "Next: The gem vault." `npm run check-levels` fails a named level that breaks
its theme (`namedFaults`). The id that tells a remade level leaves out `name` and `hint`, so
level 60 keeps its 1.x id and a player in the middle of it keeps their place; a player in the
middle of any other named level starts it again, with no heart lost.

## Fights that show the power gain

From 2A of `design/overhaul-plan-v1.md`:

- When the hero beats an enemy, its number breaks into 8 to 24 green pixels, more for a bigger
  gain, that fly into his number as it counts up and swells.
- A close fight, against an enemy with 70 percent of his power or more (`FINISHER_SHARE`), gets
  a finisher. The view leans in by a tenth, a second cut crosses the first, gold pixels fly,
  the shake is harder and the hit sound plays lower and louder. Then the game runs at 0.3 speed
  for 0.25 seconds (0.125 on Fast play) while the enemy falls, and the view comes back. A hero
  of 10,000 against 8,000 gets it; against 2,000 he gets the quick hit.
- The first time on a climb his number passes 1K, 1M, 1B or 1T (`TIERS`), "Power: 1M!" shows in
  a slim band under the top bar, with the gem sound pitched up. The band fades in over 0.25
  seconds, holds 0.9 and fades out over 0.4, so it is on screen about 1.5 seconds, as QA
  measured on 2026-10-29. From then on,
  while his power is past a tier, a faint glow in its colour stays behind him: copper for 1K,
  silver for 1M, gold for 1B and rose for 1T. The tier passed is saved as `climb/tier` and goes
  back to 0 when a new climb starts, so each banner shows once a climb. Only a passing counts,
  so a 1.x player moved on at level 60, already past 1M, first sees 1B.

Reduce motion keeps the pixels home, drops the lean, the second cut and the slow motion, and
stills the glow; the finisher's heavier sound stays. None of it flashes the screen, so the
limit of three flashes a second is untouched. The finisher's sound, the four pitch steps for
kills in a row and each pickup's own effect wait for the audio and art of week 3; the glow is
drawn from the pickups' orb until the art comes.

## Faster play

Every part of a move into a room plays at 0.67 of its 1.x length (`ROOM_PACE`): the jump,
the blow, the fall, the count-up, the theft. Measured with `tools/time_rooms.gd` on levels
10, 33, 45 and 60, a room held the game 1.39 seconds on average before and 0.92 now, and the
four levels went from 112 to 79 seconds. The Fast switch in Settings halves it again
(`FAST_PACE`), to 0.46 seconds a room and 46 seconds for the four levels. The words that
float up beside the hero keep their length, so they can be read. A fight's white hit comes
at most about twice a second on Fast, under the limit of three. The level's opening, the
win and the boss's last blow are not sped up. `--fast` turns Fast on for a test.

A room tapped while a move plays is played as soon as the move ends, and its number swells
once to say so. A later tap takes its place. The fork's door is the one tapped. A death or
a win drops the tap, and a room no longer open, such as the one just taken, is skipped.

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
folder above. It works out each level's best power as well, in about a tenth of a second,
and `tools/check_best.gd` checks it. To redraw the placeholder sprites, open `/tools/bake-sprites.html` on the web
dev server, save `window.__bake` as JSON, and pass its path to the same script.

## Boss shows

The four story bosses, on levels 25, 50, 75 and 100, get the show of
`design/boss-shows-v1.md` in the folder above. Their rules and numbers do not change.

- The entrance plays once a visit, after the boss's story scene and the title: the camera
  pans from tower 1 to the boss's room over 1.4 seconds, he strikes his pose with his pose
  sound and a shake, his name banner holds 1.3 seconds, and his entrance line pops from him
  in a speech balloon. He stands again, the camera pans back over 1.4 seconds, and at 5.8 seconds the power
  bar slides down and taps work. Skip, Back or a tap on the world ends it at once, and that
  tap does not enter a room. A retry after a death does not play it again; another level
  and back does. Under Reduce motion the camera cuts there and back with 0.15-second fades,
  in 4.0 seconds, with no shake. The room numbers hide while the camera is on the boss.
- The power bar sits 6 points under the top bar, with the hero's head at the left and the
  boss's at the right, and the advice line moves down 26 points while it shows. It fills
  gold from the level's start power to the boss's on a log scale, so level 25 is half full
  at 25,981, and moves over 0.3 seconds with the hero's number, both ways. The boss's number
  sits in it, red until the hero's power is over it. The first time in a try the hero passes
  the boss, the bar and the number turn green, the boss's head shakes and `bar-full` plays.
- The boss speaks in the story's lettering (`BOSS_LINES` in `main.gd`): after towers 1 to 4,
  when the hero first passes him in a try (in place of a tower line at the same move), and
  0.5 seconds after a retry. A line stays 2.2 seconds, 0.05 more for each letter over 30, up
  to 3.5. Its balloon hangs from the boss's head on the bar, as far right as it can sit clear
  of the room numbers, on a layer under them, so it never hides one. It moves only when the
  camera brings a number under it, and then glides, with Reduce motion too. Lines take
  turns: a balloon shows at least 1.0 second (`LINE_LEAST`), fades out over 0.15
  (`BALLOON_FADE`), and 0.35 seconds (`LINE_GAP`) pass before the next fades in. A line asked
  for while another waits takes its place, so a player who taps ahead skips lines.
- The final blow keeps the 2026-10-02 hit, then pushes in 12 percent over 0.25 seconds. The
  boss turns to his hurt drawing in the flash and the second of slow motion, goes white with
  the screen's flash and fades back over 0.3 seconds with it, then falls his
  own way over 0.6 seconds with his fall sound: the Troll Chief topples with dust and a shake,
  the Archmage thins and rises in teal and gold shards, the Champion drops to one knee, and
  black smoke bursts up from the Dark Lord as she fades. The view eases back and the bar
  flashes and slides away. Under Reduce motion there is no push, no flash on the boss, and
  he fades over 0.3 seconds; the slow motion stays.

The art is not drawn yet, so each part has a hook that picks it up when it lands:

| Art | Where it goes | Until then |
| --- | --- | --- |
| The pose and hurt drawings | `sprites/chars/trollchief-pose.png` and `trollchief-hurt.png` with rows in `chars.json`, at the boss's art pixel size | He grows a tenth and brightens for the pose, and leans back reddened when hurt |
| The heads on the bar | `sprites/ui/head-trollchief.png` and the others, `head-hero.png`, `head-heroine.png` | The top of the character's own drawing |

The arena rooms came in week 4, see Rooms and arenas. All four bosses now stand at full size.

The sounds are the producer's picks from `audio/overhaul/` in the folder above, levelled by
`audio/tools/apply_sound_rules.py`: `boss-pan` (level 3, 0.69 s), the four `pose-` sounds
(level 1, 1.28 to 2.0 s), `balloon` (level 3, 0.12 s), `bar-full` (level 2, 0.92 s) and the
four `fall-` sounds (level 1, 0.89 to 1.48 s). `tools/check_saves.gd` plays level 25's
entrance with and without Reduce motion, its Skip, a retry and its best order.

## Story beats

Eight short scenes from `design/story-beats-v1.md` play after the first win of levels 8, 16,
32, 41, 57, 66, 82 and 91, two or three panels each, with Skip, as the other scenes do. The
pages after 16 and 66 are dark, for the Dark Lord. A wide shot sits on top and the hero's
panel under it, bled off both sides; each shows about 70 percent of its picture's width, and
the page ends a little above the tap hint. No picture is bigger than the biggest already in
the game, 1217 pixels on its long side: the 25 add 6.5 MB to the build, 254 KB each, where
the 55 before take 8.8 MB. A 1.x save moving to version 2 marks the new scenes before its
highest level as seen, so none is forced on a player in the middle of the climb.

## Rooms and arenas

The golden, sunset and night rooms are the chapter rooms of `art/overhaul/rooms/` in the folder
above, approved on 2026-10-29: hay and claw marks in chapter 2, teal runes and candles in
chapter 3, chains, red glass and bones in chapter 4. They replace the old files of the same
names and sizes in `baked/LIGHT/`, so `towers.json` and the code did not change for them.
Chapter 1 keeps its rooms.

On levels 25, 50, 75 and 100 the boss's tower, tower 5, is an arena baked whole in that
chapter's light: `baked/arenas/shell-arena-BOSS.png`, the room `room-arena-BOSS.png` behind its
top opening, and `arena-BOSS.json` with the shell's marks (`"shell"`, in the format of
`towers.json` `"shells"`) and the room's offset (`"room"`). `_arena()` in `main.gd` reads the
json, and `_build_tower()` takes every feet line and opening from it, never from `towers.json`.
The bottom three floors line up with the other towers. The top opening is 2.99 metres from the
feet line to its top, against 2.2 in other rooms, so `_set_boss()` no longer shrinks the Troll
Chief (2.55 m) or the Dark Lord (2.52 m). The grass reads the arena shell itself as its mask.
The Champion's and the Dark Lord's arenas are open roofs, and the far layer shows above their
battlements. `--noarena` builds the old tower for before-and-after pictures. The export presets
include `baked/arenas/*.json`. `tools/check_saves.gd` checks each arena's pictures, floors,
opening and boss size.

## Climb map and replays

From 3A of `design/overhaul-plan-v1.md` and `design/crowns-and-outfits-v1.md`. A tap on the
level box in the top bar opens the map, four screens high, with 100 stones from the meadow at
the bottom to the Dark Lord's keep at the top. Its top bar has the crown count in the Level box,
the next reward in the hearts box, such as "Next: Green slash at 20 crowns.", and Back across the
egg's and the gear's. The climb's stone has a gold edge and the hero stands on it at 2 points an
art pixel, facing the next stone. A beaten stone carries an empty crown and
a crowned one a gold crown. A named level's stone has a blue pennant and a boss level's a red
flag, with the boss's head in gold on it once he is beaten. The map writes no names on the
land, since they covered the art and the hero; a named level's card gives its name. Each stone
has its number in the pixel font, dark brown when open and grey when locked. The header, the
card and their buttons are in the warm frame and the gold and dark plates. A tap within 24 map
pixels of a stone opens the nearest one's card with the level, its name, "Your best 4.1M. Best is 4.29M."
or "Crowned.", and Play, which starts a replay. Back closes the card, then the map.

After a climb's win, Next level fades the map in over 0.4 s as the land settles onto the
hero's stone. The beaten stone's mark stamps in from 1.25 times while he stands still for
0.35 s, he hops three times to the next stone in 2.2 s with the map following him, and he
lands with a squash and a puff of dust in 0.4 s. The next level opens under the map, which
fades out in 0.35 s: 3.7 s in all. It was 1.45 s until Tuan found it "too fast" on his phone,
2026-10-30. Opening the map from the top bar fades it in the same way, closing it fades it
out, and a stone's card pops in and fades out in 0.35 s. `--maptimes` prints each beat of the
walk as `map BEAT MS`.

The map drags itself in `_land_input`, not through its ScrollContainer, whose touch drag
moved the map about twice as far as the finger in the web build. The point under the
finger stays under it, a flick glides on and slows, and the mouse wheel moves it 60 points
a notch. A tap anywhere on the map, or Back, skips the
rest of the walk and opens the next level at once, under the map's fade (`skip_walk()` in
`climb_map.gd`), Tuan's week 4 answer. A story scene owed plays first. Reduce motion leaves the walk out.

A replay follows the spec's rules:

- Any level below `climb/highest` can be replayed, or all 100 after a finished climb, except
  the level the climb is on. That stone's card says "Your climb is here." and goes back to it.
- It has its own 3 hearts. Out of hearts, the card offers a free "Try again" with 3 hearts, or
  "Back to map". There is no ad and no step back.
- A win never cracks the egg, owes no story scene and moves nothing of the climb. It keeps the
  crown and the best power. The clear card offers "Next level" while that level can also be
  replayed, and "Back to map".
- Power-ups are spent for real. A chest still full can be taken, and then counts as opened for
  the climb. The tier banner does not show.
- The save keeps the climb's level and hearts all through (`climb_return` in `main.gd`), so
  closing the game in a replay comes back to the climb.
- The top bar says REPLAY over the level, and the advice line says "Crown: win with 2321, and
  no Bomb or Wave." or "Crowned. Play for fun."

The map is art's, from `art/overhaul/map/` in the folder above, and its README says how it
fits together:

| File | What `climb_map.gd` does with it |
| --- | --- |
| `sprites/map/map-1.png` to `map-4.png` | Draws the four 390 x 844 screens one above the other, `map-4.png` at the top, with hard pixels. One map pixel is one point; a wider screen scales the map to the column's width. |
| `sprites/map/map.json` | Puts each stone at its `at`, in map pixels, and takes its kind: `level`, `named` or `boss`. |
| `sprites/map/markers/*.png`, `sprites/map/markers.json` | Draws each stone, crown and badge with its anchor on the stone's middle. A crown's bottom middle goes 8 map pixels above the stone's middle, 9 on a boss stone. |

The boss badges are not drawn yet. `markers/badge-25.png` and the rest, with their anchors in
`markers.json`, take the place of the gold head the map draws on the flag for now.

`map.png`, the whole map in one picture, stays out of the game: the four screens are the same
picture, and both would add 1.9 MB.

## Looks

From 3B of `design/crowns-and-outfits-v1.md`. Crowns unlock outfits and slash colours for both
heroes (`OUTFITS` and `SLASHES` in `main.gd`):

| Crowns | Reward |
| --- | --- |
| 5 | Gold slash |
| 12 | Forest outfit |
| 20 | Green slash |
| 30 | Night outfit |
| 45 | Red slash |
| 60 | Royal outfit |
| 80 | White slash |
| 100 | Gold armour |

When a win's crown unlocks one, a card shows after the clear card, once: "New outfit: Forest"
with "Wear it" and "Later", or "New slash: Gold" with "Use it" and "Later". `looks/announced`
in the save keeps the ids shown. Settings > Looks shows the crown count and every outfit on the
chosen hero and every slash, with the crowns a locked one needs. A tap wears an unlocked one,
and the game saves it at once. A save with an outfit or slash its crowns do not cover opens
with the knight and the blue slash. The outfit shows everywhere the hero does, the map and the
hero picker included. The slash colour colours every cut, the boss's final blow included.

The outfits and slashes are art's, from `art/overhaul/outfits/` in the folder above. Each
outfit is 22 frames in `sprites/outfits/OUTFIT/`, with the names and sizes of
`sprites/chars/hero*.png`, so `chars.json`'s numbers fit every outfit; the knight is the frames
in `sprites/chars/`. Each slash colour is `sprites/fx/slash-COLOUR.png`, the blue one
`sprites/fx/slash.png`. `_slash()` draws each with its own light, `SLASH_LIGHT`, over 1.2 so the
screen's glow picks it up:

| Slash | Light |
| --- | --- |
| Blue | 1.5, 2.2, 3.4 |
| Gold | 3.2, 2.5, 1.2 |
| Green | 1.4, 3.2, 1.5 |
| Red | 3.4, 1.5, 1.3 |
| White | 2.6, 2.7, 2.9 |

Until 2026-10-29 every slash had the blue's light, which would have turned every colour blue.
In the week 5 screenshots each colour reads as itself mid-cut, the white as pale steel.

The Looks card is in the brick frame of every other card. Each tile has the frame too, and the
look worn has the same frame lit up, with a brighter bevel round warm bricks (`_brick()`).

## Adding the art

`tools/add_overhaul_art.py` copies the outfits, the slash colours, the crown and the map from
`art/overhaul/` into the paths above, and gives each new picture the hero frames' import
settings. Rerun it after the artist fixes a picture, then import and run the checks:

```
python godot/tools/add_overhaul_art.py
python godot/tools/add_overhaul_art.py --from <private-repo>
godot --headless --path godot --import
```

`--from` reads the art from another checkout, such as the main folder before the artist's
fixes are committed. It stops if a frame or slash is not the size of the drawing it replaces,
or if `map.json` does not have 100 stones. It removes a map picture or marker that the art no
longer has, so a renamed file does not ship twice.

`check_saves.gd` checks that every hook loads art's file at the right size, that each reward
shows its art in a fight, on its Looks tile and on the map once its crowns unlock it, that the
Looks card and the map are in the brick frame, and that a tap skips the map walk.

## What ships

Every export preset leaves out `build/`. Before 2026-10-29 the icon pictures that an earlier
export wrote into `build/web/` and `build/web-test/` shipped inside the next export, 0.77 MB of
the Web pack. `check_saves.gd` checks the five presets.

On 2026-10-29, with the week 5 art, the Web export's `index.pck` is 35.08 MB (35,080,488 bytes)
and the iOS export's `SpireEater.pck` is 35.08 MB too. The new art takes 1.79 MB of it: the map
1.57 MB, the outfits 0.20 MB, the slashes, the crown and the map's data 0.02 MB. The iOS Xcode
project the export writes is 425 MB, 364 MB of it the engine's `SpireEater.xcframework` with
every device and simulator slice; Xcode keeps only the phone's slice in the app, so the App
Store size shows only after a Codemagic build.

## Fixes from the week 2 QA

From `research/2026-10-29-week2-qa/report.md` in the folder above:

- A number that a banner's edge would cut in half fades out while the banner shows and comes
  back after it (`_clear_band_edges`). A number wholly under the band is covered whole.
- A room's number stays inside its opening. The troll's sat over the opening, on the floor
  line of the room above, in 1.x too. Now "3700" on level 30 sits in the troll's own room. A
  boss keeps his number over his head.
- The first fight after a page load froze the game for 0.17 to 0.27 seconds while the browser
  readied each effect. `_warm_up()` draws one of each, too small or faint to see, as the first
  level opens. `--nowarm` leaves it out, to time the difference.
- Story pages whose last panel stopped short of the page's foot left a strip of empty paper:
  the eight 2.0 scenes and the one after level 66. `story.gd` now draws such a page's panels
  and balloons up to 1.09 times taller, so the last panel reaches the foot.
- An advice line shown just after another was hidden could vanish when the old fade ended.

## Fixes from the 2.0 audit

From `research/2026-10-29-full-audit/report.md` in the folder above:

- The flash limit (minor 1). WCAG allows 3 flashes, 6 changes of 0.1 in
  relative luminance, in any second over any 145-point square. Level 100 with Reduce motion
  reached 8 and level 25 with Fast play 8. The causes were a boss's white balloon switching
  on and off and jumping sideways, a banner switching on at once, the boss's two white
  flickers at the final blow, the camera shake jumping every frame and the 1.0-second pan
  back from the arena. The balloons and banners fade, take turns and glide; the boss goes
  white once with the screen and fades back; the shake drifts to a new place every 0.08
  seconds (`SHAKE_STEP`); the pan back takes 1.4 seconds, so the bar comes at 5.8. Measured
  as the audit did (`scratch/2026-10-29-fixes/tools/` in the folder above), the worst square
  before and after, in changes a second:

  | Level | Normal | Fast play | Reduce motion | Both |
  | --- | --- | --- | --- | --- |
  | 25 | 6, now 6 | 8, now 6 | 7, now 5 | 6, now 4 |
  | 50 | 6, now 5 | 6, now 5 | 5, now 4 | 5, now 3 |
  | 75 | 4, now 5 | 6, now 4 | 5, now 4 | 6, now 4 |
  | 100 | 6, now 4 | 6, now 5 | 8, now 4 | 6, now 5 |
- One banner at a time (minor 2). A banner asked for while another shows waits until that one
  has gone, then 0.3 seconds more (`BANNER_GAP`), so level 80's name and "Power: 1B!" no longer
  show together. A banner still waiting when the player opens another level is dropped. Skip
  fades the boss's name out over 0.2 seconds.
- A fork room's two numbers step apart, half each, when they would touch (`_unpile_labels`,
  minor 3). On level 83, "39B" and "18B" ran together.
- The map follows the finger (minor 4), see Climb map and replays.
- Levels 70 and 85 call the sorcerer a sorcerer: "The sorcerers' den", "Two sorcerers share a
  tower." and "Gems and a sorcerer." (minor 5). The level ids leave out names, so no player
  loses a place.
- The farmer's line after level 41 points at the farmer, not the hero (minor 6).

`tools/check_saves.gd` checks each: two banners asked for together on level 80, four boss
lines asked for 0.1 seconds apart, the fork rooms of levels 81 to 99, and a 200-point drag
on the map.

The QA re-check of 2026-10-29 found the same fault in every card with a list: in the web build
Looks, Settings, Credits, Privacy, Licences and the Story list moved twice as far as the finger
(bug 1). `scripts/finger_scroll.gd` now drags each of them. It reads the press in `_input`,
before the engine's own drag, and only when the control under the finger is inside its list, so
a card opened over another keeps its own drags. A press on a button still presses it. Once the
finger moves 10 points up or down, the button lets go without firing and the list follows the
finger from where it first pressed. A press on a slider or the scroll bar is left to them, a
flick glides on, and the mouse wheel still scrolls through the ScrollContainer. In the web build
a 40-point touch drag now moves Settings, Credits, Licences, Looks and the Story list 40 points
at 390x844 and 320x568, and a 120-point drag moves Credits 120. `tools/check_saves.gd` sends
presses through the viewport at 320x568: a 40-point drag on Credits, on Settings from the
Screen shake switch, and on Looks over Settings, a tap on the switch, and that the drag leaves
the switch alone and Settings still.

## The warm UI

From `art/overhaul/ui/README.md` and "The UI direction" in `research/2026-10-30-art-direction/report.md`. Every word of the interface is Jersey 10 Spire with hard edges. Every card and bar box is `frame-warm.png`. A card's main button is the gold plate and its second button the dark plate, both from `UiKit` in `scripts/ui_kit.gd`. Count badges are `badge.png`, and `badge-dim.png` at 0. Settings has `toggle-on` and `toggle-off`, and warm knobs on the sliders. Green and red stay on the world's win and lose numbers only.

| `UiKit` size | Kit's size | Font pixel | Line step | Use |
| --- | --- | --- | --- | --- |
| `DISPLAY`, 60 | 56 | 3 points | 48 | The boss name, the level clear power number |
| `TITLE`, 40 | 37.33 | 2 points | 32 | Titles, main button words, Skip, the egg's single prize name |
| `BODY`, 30 | 28 | 1.5 points | 24 | Body, advice, second button words, toggles, badges |
| `SMALL`, 20 | 18.67 | 1 point | 16 | Power-up names, the Level label, Looks tile names, the version line, licences |

- Baloo 2 fills in Vietnamese letters on the credits only, through `font_vietnamese`. A label's line grows to its tallest fallback, so with Baloo on `font` every line in the game was 49 points tall at size 30. A translation needs the same font on its labels and a line step to match.
- A win's card keeps its whole line in `card_body`, hidden, as the count and the checks read it. `_card_words` shows it as the word Power, the big number and what follows.
- Nine-patches tile plainly, not with tile fit as the kit's README says. Fitting whole tiles scales them, and with hard pixels that dropped a column about every 50 points, which showed as seams down the bricks on the full-width boss card.
- The top bar is 370 points wide and sits 10 points from each side of a 390 point phone. At 12 from the left it was 2 points off centre.
- The map's header is the bar's boxes at the bar's sizes. The next unlock breaks before "at" and drops to the small size when a line is wider than its box, such as "Next: Forest outfit".
- `haze.png` lies over the map, fixed to the screen, in the chapter's tint from `map.json`, blending over 200 map pixels round each chapter's line. A scroll test found no seam at the three screen joins.
- `tools/make_ui_font.py` writes the font again, and `add_overhaul_art.py` copies the haze.

## Test options for 2.0

`--map` opens the map, and `--mapcard=30` also opens level 30's card. `--looks` opens Settings >
Looks. `--crowns=30` crowns levels 1 to 30, `--highest=40` opens the climb to level 40, and
`--outfit=forest` and `--slash=gold` wear one if the crowns allow. `--replay=8` starts a replay
of level 8. `--nowalk` leaves out the map walk after a win. `--mapy=844` holds the map at that
scroll and `--nohaze` leaves out its mist. `--uirects` prints each button, box and label's
rectangle every second, for alignment crops.

The version is 2.0.1 in `project.godot`, the iOS preset's short version and the Windows preset's file and product versions. Settings shows it. Codemagic writes the iOS build number into the preset's `application/version` at build time.
