## The level test: one level of Tower Climb in the HD-2D style. The towers, rooms and the
## world behind them are pictures baked in Blender (art/rooms/blender/bake_godot.sh), laid
## straight on like the phone screen Tuan approved. The characters are his drawn sprites
## standing on top, and the numbers stay sharp above everything. Rules live in rules.gd;
## this file draws them and runs the taps.
##
## Command-line options after `--`, for automated runs:
##   --level=33          which level to load. 0 is the test level with every kind of enemy
##                       and pickup, in data/test-level.json
##   --noshake           start with the screen shake off
##   --calm              start with Reduce motion on
##   --settings          open the settings card at the start, for screenshots
##   --title             show the title screen even with --moves, --shots, --picker,
##                       --settings, --credits or --privacy, which skip it
##   --nosave            start as a new player and save nothing, for tests and recordings
##   --labels=icons      how room numbers are drawn: plain (colour alone), icons (a sword or
##                       a skull beside each enemy's number, the default) or plates (icons
##                       on a dark plate)
##   --safe=59,34        pretend the screen has a notch and a gesture bar this many units
##                       tall, top and bottom, to test the layout
##   --items=hint:2      how many of each power-up to start with, comma separated
##   --touch             treat the window as a phone's touch screen, so a wide, short window
##                       shows the Turn your phone upright screen
##   --tapsizes          print every button's size and middle in points after each screenshot
##   --uirects           print every button, box and label's rectangle each second
## In --moves, a power-up's name in place of a room uses it: 0,1,0;bomb;hint, and `card`
## presses the button on the card that is showing
##   --moves=0,1,0;0,2,0 taps to play by themselves, as tower,floor,door
##   --shots=2.5:a.png   screenshots to save, as seconds:path, comma separated
##   --egg=3             the egg's cracks, 3 to have it ready, and `egg` in --moves taps it
##   --eggprizes=hint,bomb  what the egg gives, up to three
##   --eggopened=3       how many eggs the player has opened: the first three play at full
##                       length and hold 2, 1 and 3 prizes, and taps hurry the fourth on
##   --eggtimes          print each beat of the egg's crack and opening as `egg BEAT MS`,
##                       for the times in design/egg-opening-v1.md
##   --maptimes          print each beat of the map walk after a win as `map BEAT MS`
##   --chesttimes        print each beat of a chest's opening as `chest BEAT MS`, MS since
##                       the hero landed or the blast reached the room, for the times in
##                       design/mystery-chests-v1.md
##   --chestitem=bomb    every closed chest holds this power-up, so any level tests any prize
##   --cardtimes         print the beats of a win card's count and crown, an unlock card's
##                       reveal and the hearts popping back as `card BEAT MS`
##   --quit              quit after the last screenshot
##   --bands             shade where the top and bottom UI will go, for mockups
##   --grass=0.35        the size of a grass blade in metres, to try others
##   --nograss           the baked ground alone, for before-and-after pictures
##   --noair             no sparkles in the air and no dark screen edges, for the same
##   --watch=1,0,4.5     hold the view on one room, as tower,floor and metres across, for
##                       close-up recordings
##   --start=B           where the hero starts. B (default, Tuan's pick on 2026-09-30): his
##                       one-room tower at the screen's left edge, the first tower near the
##                       middle. A: his own tower as tall as the first one, its upper floors
##                       walled up. C: no tower, on the grass left of the first tower.
extends Node3D

## Tower centre to centre, in metres. The towers slimmed from 4.7 to 4 metres across and
## lost their stairs, 2026-09-30, so they stand closer than on the first phone screen.
const SPACING := 5.2
## How much of the world a phone shows across: the hero's tower and most of the next one.
## It was 11 metres, both towers whole, until Tuan found the rooms "a little bit small for
## your thumb" on his phone, 2026-10-01: swiping is there to see the rest.
const VIEW_W := 9.0
## On a wide screen, how many heroes tall the victory close-up is at least
const VICTORY_H := 3.6
## Where the view's middle sits between the hero's tower and the next, from 0 to 1
const VIEW_LEAN := 0.42
## The hero's height. It was 2.1 metres until Tuan found some characters did not fit their
## rooms, 2026-09-30.
const CHARACTER_H := 1.85
## Where characters stand across a room, from its middle.
const HERO_X := -0.35
const ENEMY_X := 0.3
## In a fork room the two choices stand in the two alcoves, turned toward the pillar
## between them, and the hero lands in front of the pillar facing the one he picked.
const FORK_OUT := 0.15
const FORK_HERO_X := 0.3
const FORK_SCALE := 0.8
## Each drawn enemy's height as a share of the hero's, and how high it floats. The same
## numbers as ENEMY_SIZE in build_tower.py.
## Since 2026-10-02 the characters are small pixel sprites, and each share is its height in
## art pixels over the boy hero's 39, so one art pixel is the same size on all of them.
const DRAWN := {
	"skeleton": [1.0, 0.0], "wisp": [0.6, 0.4], "darkknight": [1.15, 0.0], "goblin": [0.82, 0.0],
	"slime": [0.46, 0.0], "troll": [1.23, 0.0],
	"wolf": [0.67, 0.0], "bandit": [0.82, 0.0], "berserker": [1.03, 0.0], "banditlord": [1.18, 0.0],
	"imp": [0.46, 0.4], "spellbook": [0.77, 0.3], "armour": [1.0, 0.0], "basilisk": [1.18, 0.0],
	"bat": [0.41, 0.5], "gargoyle": [0.79, 0.0], "shadowknight": [1.03, 0.0], "wyvern": [1.23, 0.0],
}
## Each chapter's cast, design/chapter-casts-v1.md: the weakest, middle and strongest plain
## enemy and the guard boss, in the same rule roles and with the same numbers. The troll and
## the sorcerer stay the same in every chapter, since their looks are their rules. Chapter 1
## keeps the 2026-10-02 cast. `tools/add_casts.py` copies the drawings into sprites/chars/.
const CASTS := [
	["slime", "goblin", "skeleton", "darkknight"],
	["wolf", "bandit", "berserker", "banditlord"],
	["imp", "spellbook", "armour", "basilisk"],
	["bat", "gargoyle", "shadowknight", "wyvern"],
]
## How each new kind falls, as one of the branches in _falls() ("" is the arc spin), and the
## colour of the pixels it bursts into. The 2026-10-02 cast keeps its own.
const FALL_STYLE := {
	"wolf": "", "bandit": "", "berserker": "troll", "banditlord": "troll",
	"imp": "wisp", "spellbook": "wisp", "armour": "skeleton", "basilisk": "troll",
	"bat": "", "gargoyle": "skeleton", "shadowknight": "sorcerer", "wyvern": "troll",
}
const FALL_BURST := {
	"wolf": Color("8a7a66"), "bandit": Color("b0482e"), "berserker": Color("d8c8a8"), "banditlord": Color("ffd23f"),
	"imp": Color("ff8a3d"), "spellbook": Color("f2e6c8"), "armour": Color("6fa38a"), "basilisk": Color("3fbf6f"),
	"bat": Color("3a3040"), "gargoyle": Color("6a6a72"), "shadowknight": Color("2a3a5a"), "wyvern": Color("8a1a2a"),
}
const SORCERER_SHARE := 0.87
## The boss is the dark knight, bigger and tinted red, Tuan's call on 2026-09-30. On
## 2026-10-01 he asked that the boss not look like "the small ones", so no ordinary enemy is
## a dark knight any more: they are slimes, goblins and skeletons, weakest first.
## The dark knight's drawing is already 45 art pixels to the skeleton's 39, so he stands
## bigger at the same pixel size. BOSS_SHARE was 1.1 until 2026-10-05, which drew his pixels
## a tenth bigger than everyone else's.
const BOSS_SHARE := 1.0
## Softened from 0.72 on 2026-10-02, when Tuan found him too dark. On 2026-10-05 the QA
## still found him a dark shape in a dark room, so the tint lifts him a little as it reddens.
const BOSS_TINT := Color(1.2, 0.98, 0.98)
## A boss's room is lit brighter than the others, and a soft warm light glows behind him,
## so the dark knight and the Dark Lord stand out from their rooms (QA, 2026-10-03).
const BOSS_ROOM_LIGHT := 1.4
const BOSS_BACKLIGHT := Color(1.0, 0.75, 0.45, 0.5)
## How far a boss's head may reach above his room's opening, in metres. The Archmage's hat
## and the Champion's plume touch the top; the Troll Chief and the Dark Lord broke out of
## their rooms (QA, 2026-10-03), so a boss taller than this is drawn smaller to fit. Since
## the arenas of 2026-10-29 (_arena) all four stand at full size in their 2.99 m halls.
const BOSS_HEADROOM := 0.08
## How far into an enemy's picture the hero may stand, in metres, so a sword tip or a cape
## can cross but the bodies do not. Until 2026-10-05 he stood at HERO_X in every room, inside
## the troll and the bosses.
const STAND_OFF := 0.2
## The story's bosses, one at the top of each chapter's last level, Tuan's call on
## 2026-10-02. They fight like any boss; each one brings in what the next chapter adds. The
## Troll Chief sends the trolls of chapter 2, the Archmage the sorcerers of chapter 3, and
## the Champion leads both through chapter 4. The Dark Lord, a woman, waits at level 100.
## Each one's drawing, height as a share of the hero's, and name.
const LIEUTENANTS := {
	25: ["trollchief", 1.38, "The Troll Chief"], 50: ["archmage", 1.21, "The Archmage"],
	75: ["champion", 1.23, "The Champion"], 100: ["darklord", 1.36, "The Dark Lord"],
}
## The boss shows, design/boss-shows-v1.md: each story boss's lines in speech balloons, as
## [kind, words], for the entrance, the hero clearing towers 1 to 4, his power passing the
## boss's, and the retry after a death. The kinds are story.gd's lettering: "say", "shout"
## and "weak". The lines say "child", "tiny knight" and "little hero", so they fit both heroes.
const BOSS_LINES := {
	25: {
		"entrance": ["shout", "Still coming? Good. I'm hungry!"],
		"towers": [["say", "Lucky swing."], ["say", "My goblins were soft anyway."],
			["shout", "Stop growing, you little pest!"], ["shout", "Fine. Come and get flattened!"]],
		"pass": ["weak", "Wait. How big are you now?"],
		"retry": ["say", "Ha! Try again, tiny knight."],
	},
	50: {
		"entrance": ["say", "Climb, child. Every step makes you a better meal."],
		"towers": [["say", "Interesting."], ["say", "You've grown. Good. More for me."],
			["say", "My wards should have held you."], ["shout", "Come, then. I will take it all!"]],
		"pass": ["weak", "That power... it can't be yours."],
		"retry": ["say", "Back so soon? Your power stays here."],
	},
	75: {
		"entrance": ["say", "Show me how you fight."],
		"towers": [["say", "Good. Again."], ["say", "You learn fast."],
			["say", "At last, a real fight."], ["shout", "Come. Face me!"]],
		"pass": ["say", "So strong. Then use all of it!"],
		"retry": ["say", "Get up. Try again."],
	},
	100: {
		"entrance": ["say", "Every tower. Every monster. All for this?"],
		"towers": [["say", "Cute."], ["say", "Still climbing? How tiresome."],
			["shout", "Enough! My darkness will swallow you!"], ["say", "Then come. Let's end this."]],
		"pass": ["weak", "No... that power can't be real."],
		"retry": ["say", "Fall again, little hero. I'll wait."],
	},
}
## The entrance's beats in seconds from its start, the spec's guesses: the pan to the arena,
## the pose, the banner, the balloon, the boss standing again, the pan back, and the bar
## with taps working again. Reduce motion cuts with fades instead of panning, in about 4 s.
## The pan back takes 1.4 s like the pan out, and the bar comes at 5.8 s: in 1.0 s, the dark
## towers and the bright sky between them swept past 7 times in a second, over the flash
## limit (2026-10-29, after the full audit's minor 1).
const ENTRANCE := { "pan": 0.3, "pan_for": 1.4, "pose": 1.7, "banner": 1.8, "balloon": 2.0,
	"close": 4.2, "stand": 4.3, "back": 4.4, "back_for": 1.4, "bar": 5.8 }
const ENTRANCE_CALM := { "fade": 0.3, "pose": 0.6, "banner": 0.7, "balloon": 0.9, "close": 3.4,
	"stand": 3.5, "back": 3.7, "bar": 4.0 }
const ENTRANCE_FADE := 0.15
## The name banner's hold in the entrance, cut from the 1.9 s it holds elsewhere
const ENTRANCE_BANNER := 1.3
## How long a boss's line stays: 2.2 s, and 0.05 s more for each letter over 30, up to 3.5
const LINE_HOLD := 2.2
## A boss's line shows at least LINE_LEAST seconds before the next takes its place, with
## LINE_GAP seconds of no balloon between them, and each balloon fades in and out over
## BALLOON_FADE. A white balloon on the night sky blinking on and off with every tap went
## over the flash limit (full audit 2026-10-29, minor 1).
const LINE_LEAST := 1.0
const LINE_GAP := 0.35
const BALLOON_FADE := 0.15
## The time between two banners, with no band on screen
const BANNER_GAP := 0.3
## How often the camera shake picks a new place to drift to
const SHAKE_STEP := 0.08
const LINE_MOST := 3.5
const BAR_GAP := 6.0
## A line's balloon in the level, as a share of the story's size
const LINE_SCALE := 0.85
## How far the advice line moves down while the bar shows: the bar and its gap
const BAR_ROOM := 26.0
## The final blow's push-in, and how long it and the boss's fall take
const BLOW_PUSH := 0.88
const BLOW_FALL := 0.6
## The grower, the brute, is the stone troll: "I wanted the brute to be the troll", Tuan,
## 2026-10-01. He stands further from the hero than other enemies because he is wide, and
## he is bigger each time a room in his tower is cleared, up to his full size at the third.
const BRUTE_X := 0.45
const BRUTE_GROWTH := [0.75, 0.87, 1.0]
## Enemies move at 6 frames a second, each on its own beat, like the grass, so the motion
## reads as pixel art.
const IDLE_FPS := 6.0
## The sound each kind of enemy makes as it falls, and each pickup as it is taken
const FALL_SOUND := {
	"slime": "slime", "wisp": "slime", "skeleton": "skeleton", "goblin": "goblin",
	"troll": "troll", "darkknight": "troll", "sorcerer": "sorcerer",
	"wolf": "goblin", "bandit": "goblin", "berserker": "troll", "banditlord": "troll",
	"imp": "slime", "spellbook": "goblin", "armour": "skeleton", "basilisk": "troll",
	"bat": "slime", "gargoyle": "skeleton", "shadowknight": "sorcerer", "wyvern": "troll",
}
## How much each sound matters, from audio/SOUND_RULES.md. Level 1 is what the player must
## hear: the hit, the blasts, the boss's fall, a win, a loss. Level 2, the default, is what
## happens to things in the rooms. Level 3 is the hero's own small moves and the buttons.
## Each file already plays at its level's loudness: audio/tools/apply_sound_rules.py reads
## this table and sets level 2 files 6 dB and level 3 files 12 dB under level 1. Until
## 2026-10-05 the files had one peak and the game stepped them down here, which left sounds
## of one level up to 12 dB apart.
const SOUND_LEVEL := {
	"hit": 1, "bomb": 1, "shockwave": 1, "boss": 1, "win": 1, "lose": 1, "hurt": 1,
	"jump": 3, "land": 3, "swing": 3, "click": 3, "refuse": 3,
	# The boss shows, design/boss-shows-v1.md: each boss's pose and fall are level 1, the
	# camera's whoosh and the balloon's pop level 3, and the bar's sting level 2
	"pose-trollchief": 1, "pose-archmage": 1, "pose-champion": 1, "pose-darklord": 1,
	"fall-trollchief": 1, "fall-archmage": 1, "fall-champion": 1, "fall-darklord": 1,
	"boss-pan": 3, "balloon": 3, "bar-full": 2,
	# design/egg-opening-v1.md: the egg's crack and the reel's bed are level 2, its tick 3
	"egg-crack": 2, "egg-reel": 2, "egg-tick": 3,
}
## A level 1 sound holds the others this far down for this long
const SOUND_DUCK_DB := 8.0
const SOUND_DUCK_MS := 300
## The same sound cannot start again inside this many milliseconds
const SOUND_REPEAT_MS := 80
# At most this many quieter sounds start together; a Wave took every room in one frame and
# started 8 at once, louder than its own boom (full audit 2026-10-06, AU2)
const SOUND_BURST := 3
const SOUND_BURST_MS := 40
const SOUND_PLAYERS := 12
const PICKUP_SOUND := { "potion": "potion", "mult": "gem", "curse": "curse", "halve": "halve", "mirror": "mirror" }
## The drawn pickups, by the kind of room they stand in, and how tall each is in metres.
## They float in a soft glow of their label colour, as the art plan asks, except the chest
## and the mirror, which stand on the floor. Tuan asked for a big standing mirror instead of
## a hand mirror, and for halving to be easier to read than a split crystal, 2026-09-30.
## The flaming skull was redrawn facing left, one art pixel taller, 2026-10-02.
## Each height is the picture's art pixels over the boy hero's 39, times his 1.85 metres, so
## an art pixel is the same size on all of them. The mirror and the chests were 1.5, 1.1 and
## 1.38 until 2026-10-05, which drew their pixels 1.16 to 1.22 times bigger than the rest.
const PICKUPS := {
	"potion": ["potion", 1.09], "mult": ["gem", 0.95], "curse": ["curse", 1.47],
	"halve": ["halve-shield", 1.14], "mirror": ["mirror", 1.233], "chest": ["chest", 0.949],
	"chest-open": ["chest-open", 1.186],
}
## The highest a pickup's number stands above the floor, before its gap, in metres: a goblin's
const PICKUP_LABEL_TOP := 1.52
## How tall Jersey 10's digits stand, as a share of its font size
const PIXEL_CAP := 0.54
## Placeholder sprites for what is not drawn yet, blown up from the old 32-pixel art.
const OLD_PX := 0.05
const ROOM_KINDS := ["armoury", "library", "chapel", "storeroom", "bedroom"]
const LIGHTS := ["morning", "golden", "sunset", "night"]
const HEARTS := 3
## The egg cracks once for each level cleared, and at three it is ready: it shakes in the
## top bar until the player taps it open for one to three free power-ups. Until 2026-10-29
## only a level won without losing a heart cracked it, and any lost heart started it over.
## Now only running out of hearts starts it over, and watching the ad keeps it, because Tuan
## wants players to get a lot of power-ups: "they only lose progression if they lose all
## hearts, not just one heart... and the ad will keep the progress".
## Tuan's idea on 2026-09-29 for the web game; on 2026-10-05 he asked for it here, opened
## by the player's tap rather than by itself, with an opening like Vampire Survivors' and
## Megabonk's chests.
const EGG_CRACKS := 3
## What the egg holds, out of 10: as the web game's egg
const EGG_ODDS := { "hint": 3, "rewind": 3, "bomb": 3, "shockwave": 1 }
## How many power-ups it holds, out of 10: one 6 times, two 3 times, three once. Tuan,
## 2026-10-05: "You can have multiple rewards from the egg... Max 3".
const EGG_COUNT := [6, 3, 1]
## The prize's colour, from its icon, and the word that pops up under it
const EGG_COLOURS := { "hint": Color("ffd23f"), "rewind": Color("4aa8ff"), "bomb": Color("ff8a3d"), "shockwave": Color("b77dff") }
## The big egg's canvas, from art/tools/egg_frames.py: its size, the width of the egg in it,
## and the row its tip breaks off along
const EGG_BIG := Vector2(296, 446)
const EGG_BODY_W := 240.0
const EGG_CRACK_Y := 222.0
const EGG_NAMES := { "hint": "Hint!", "rewind": "Rewind!", "bomb": "Bomb!", "shockwave": "Wave!" }
## design/mystery-chests-v1.md. A closed chest's glint comes every CHEST_GLINT_EVERY seconds,
## about 0.5 metres across, on the lid's top right corner, art pixel CHEST_GLINT_PX of
## chest.png. The lid is the picture's rows above CHEST_LID_ROWS.
const CHEST_GLINT_EVERY := 2.4
const CHEST_GLINT_M := 0.5
const CHEST_GLINT_PX := Vector2(25, 2)
const CHEST_LID_ROWS := 9
## The prize's icon over the chest, in points, and how far it rises out of it
const CHEST_ICON := 56.0
const CHEST_RISE := 70.0
## Two chests one blast opens lock in at least this far apart, in milliseconds
const CHEST_LOCK_GAP_MS := 250
## design/egg-opening-v1.md, the producer's answers of 2026-10-30. The first three eggs a
## player opens hold 2, 1 and 3 prizes, so the jackpot shows by the 9th win, and play at full
## length. Taps hurry an opening from the fourth egg on, and never skip a stop.
const EGG_BEGINNER := [2, 1, 3]
## A won level's crack starts this long into the win, after the fanfare
const EGG_CRACK_AT := 1.70
## The reel's icons, in a fixed loop, so a Wave passes once every four icons on every reel
const EGG_LOOP := ["hint", "rewind", "bomb", "shockwave"]
## Two big light beats of the egg less than this far apart: the second keeps its motion and
## sound and loses its light, so no area flashes more than 3 times a second
const EGG_LIGHT_GAP_MS := 400
const SWIPE_TIP := "Swipe sideways to look at the towers ahead."
const SETTINGS := "user://settings.cfg"
## Version 2 is 2.0's, with crowns, the climb, looks and chests by place. _load_save moves
## a version 1 save on, from 1.0 and 1.1.
const SAVE_VERSION := 2
## Where the save is: SETTINGS, except in tools/check_saves.gd, which opens copies of old saves
var save_path := SETTINGS
## The file _load_save read: the save, or the temporary copy or backup it fell back to
var save_source := ""
## The outfits and slash colours, each with the crowns it needs (crowns-and-outfits-v1.md).
## An id the save holds that is not unlocked falls back to the default. Art's drawings are in
## sprites/outfits/OUTFIT/ and sprites/fx/slash-COLOUR.png, copied by tools/add_overhaul_art.py.
const OUTFITS := { "knight": 0, "forest": 12, "night": 30, "royal": 60, "gold": 100 }
const SLASHES := { "blue": 0, "gold": 5, "green": 20, "red": 45, "white": 80 }
const OUTFIT_NAMES := { "knight": "Knight", "forest": "Forest", "night": "Night", "royal": "Royal", "gold": "Gold armour" }
const SLASH_NAMES := { "blue": "Blue", "gold": "Gold", "green": "Green", "red": "Red", "white": "White" }
## The light each slash colour is drawn with, over 1.2 so the screen's glow picks it up. The
## blue's (1.5, 2.2, 3.4) was every slash's until 2026-10-29, and would turn the others blue.
## Each is about 2.4 times its drawing's main colour, art's numbers in
## art/overhaul/outfits/README.md. The white keeps a little blue so it reads as steel.
const SLASH_LIGHT := {
	"blue": Color(1.5, 2.2, 3.4), "gold": Color(3.2, 2.5, 1.2), "green": Color(1.4, 3.2, 1.5),
	"red": Color(3.4, 1.5, 1.3), "white": Color(2.6, 2.7, 2.9),
}
## Fast play (design/overhaul-plan-v1.md, 2B). Every part of a move into a room plays at
## ROOM_PACE of its 1.x length, a third faster: an enemy's room took 1.47 seconds before
## the next tap could play and takes about 1.0. The Fast switch halves that again.
const ROOM_PACE := 0.67
const FAST_PACE := 0.5
const SWIPE_PX := 12.0
## How far towers the hero has not reached are dimmed. It was (0.5, 0.47, 0.6) until
## 2026-10-02, which left the dark knight and the skeleton near black, and the night
## towers black.
const DIM := Color(0.72, 0.7, 0.8)
## Each chapter's colour pushed a little by tinting the baked pictures, the towers, rooms,
## ground and grass, and the sky behind them: a warm morning in place of a grey overcast, a
## more golden afternoon and a more orange sunset. A tint can only darken, so it takes some
## blue out, and the screen light (_build_screen_light) adds the warm light.
const GRADE := {
	"morning": Color(1.0, 0.96, 0.86), "golden": Color(1.0, 0.97, 0.88),
	"sunset": Color(1.0, 0.93, 0.86), "night": Color(1.0, 1.0, 1.0),
}
const SKY_GRADE := {
	"morning": Color(1.0, 0.99, 0.95), "golden": Color(1.0, 0.96, 0.86),
	"sunset": Color(1.0, 0.95, 0.9), "night": Color(1.0, 1.0, 1.0),
}
## The night rooms were baked as bright as the afternoon ones, so against the dark blue
## towers a lit room turned pale cream. Candlelight is warmer and dimmer.
const ROOM_GRADE := { "night": Color(0.86, 0.72, 0.58) }
## The drawn characters and pickups are lit the same in every chapter, so each takes a
## little of its chapter's light: warm in the evening, cool at night. Kept slight, so the
## hero's red, silver and gold stay his own.
const SPRITE_TINT := {
	"morning": Color(1.0, 0.99, 0.96), "golden": Color(1.0, 0.96, 0.88),
	"sunset": Color(1.0, 0.9, 0.82), "night": Color(0.8, 0.84, 0.98),
}
## The colour of the sparkles drifting in the air, by chapter: pale gold in the morning,
## gold in the afternoon, orange at sunset and green-gold fireflies at night
const AIR := {
	"morning": Color(1.0, 0.86, 0.5), "golden": Color(1.0, 0.78, 0.32),
	"sunset": Color(1.0, 0.55, 0.25), "night": Color(0.75, 1.0, 0.45),
}
const GOLD := Color("e0b04a")
## How much bigger than the screen the far layer is drawn, for room to slide as the view pans.
## Bigger crops more of the approved picture away.
const BACK_SPARE := 1.06
## Shares of the screen's height kept clear for the UI, on phones and on wide screens. The
## web game's top bar and its bottom bar with a one-line hint take about these on an iPhone
## in full screen. The towers stand between them.
const UI_TOP := { "phone": 0.14, "wide": 0.1 }
const UI_BOTTOM := { "phone": 0.12, "wide": 0.1 }
## The smallest button, in the layout's own units of 390 across. A 360-unit Android phone
## shrinks the layout by 0.92, so 52 here is still the 48 that Android asks for there.
const TAP_MIN := 52.0
## The layout is 390 units across and at least this many tall. Until 2026-10-05 it was at
## least 844 tall, the iPhone 14's screen, so any shorter screen shrank everything: an
## iPhone SE at 375 by 667 drew a 52-unit button 41 points tall, and a phone browser with
## its address bar showing did the same to every phone. At 640 the layout keeps its width
## on every phone held upright, and a shorter screen gets fewer units tall instead, with
## the cards scrolling. The SE draws 52 units as 50 points.
const LAYOUT_H := 640
## A touch screen held sideways whose short side is under this many points is a phone, and
## gets the Turn your phone upright screen. A tablet held sideways plays as it is.
const PHONE_SHORT_SIDE := 500.0
const POWER_BUTTON := 68.0
## The power-ups' names, shown under their icons
const POWER_NAMES := { "hint": "Hint", "rewind": "Rewind", "bomb": "Bomb", "shockwave": "Wave" }
## What each power-up does, shown on a card the first time the player taps it. Before
## 2026-10-07 nothing in the game said so, and a first tap used it at once (full audit R7).
const POWER_TIPS := {
	"hint": "A gold disc shows a good next move.
It costs nothing when no move
can win from here.",
	"rewind": "Starts this level over without
losing a heart. You get back
any Bomb or Wave used on it.",
	"bomb": "Clears the tower you are in,
the best way it can.",
	"shockwave": "Hits every tower at once
and wins the level.",
}
## How far behind the towers the ground they stand on is drawn, in metres of depth.
const GROUND_Z := -3.0
## Grass blades a square metre for 0.6-metre blades, and the size of one, in metres. The
## blade picture is 24 pixels across, so 0.6 metres would match the towers' 40 texels a
## metre, but blades that big read as bushes beside the 1.85-metre hero.
const GRASS_DENSITY := 55.0
const GRASS_BLADE := 0.35
## The green the blades lean toward, as a hue from 0 to 1: about 95 degrees
const GRASS_HUE := 0.265
## How tall the numbers stand, in metres.
const NUMBER_H := 0.5

## The deadly red was ff4a4a until 2026-10-05. To a player who cannot tell red from green
## it was the faintest number on the screen (the QA of 2026-10-03), so it is lighter now and
## still plainly red.
const LABEL := {
	"win": Color("4cff6a"), "lose": Color("ff6a6a"), "hero": Color("ffffff"), "potion": Color("7dffb0"),
	"mult": Color("ffd23f"), "curse": Color("d68cff"), "empty": Color("bdb4a6"),
}
## Fights that show the power gain, 2A of design/overhaul-plan-v1.md. A fight against an
## enemy with FINISHER_SHARE of the hero's power or more is a close one: the view pushes in
## by FINISHER_PUSH, a second cut crosses the first, and the game runs at FINISHER_SPEED for
## FINISHER_SLOW seconds (half that on Fast play). A hero of 10,000 against 8,000 gets it,
## against 2,000 the quick hit.
const FINISHER_SHARE := 0.7
const FINISHER_PUSH := 0.9
const FINISHER_SPEED := 0.3
const FINISHER_SLOW := 0.25
## The power tiers. The first time in a climb the hero's number passes one, "Power: 1M!"
## shows under the top bar, and from then on while his power is past it a faint glow in the
## tier's colour stays behind him: copper, silver, gold, then rose.
const TIERS := [
	[1000, "1K", Color("e0a060")], [1000000, "1M", Color("cfe3ff")],
	[1000000000, "1B", Color("ffd23f")], [1000000000000, "1T", Color("ff9cf0")],
]
const TIER_GLOW_A := 0.45
## How wide the words on a card may run, in units. The card is this and its two margins
## of 24 wide, on every card.
const CARD_TEXT_W := 286.0
const BURST := {
	"potion": Color("3dff8a"), "mult": Color("ffd23f"), "curse": Color("9b4dff"), "halve": Color("7a6cff"),
	"mirror": Color("8fe3ff"), "chest": Color("ffd23f"),
}

var font: FontFile
## The numbers in the world, drawn in pixels like the sprites: Tuan's call, 2026-10-02
var number_font: FontFile
## The interface's font with the Vietnamese letters, for the credits' names and a translation later
var font_vietnamese: FontVariation
## How many digits the hero's number and the numbers weighed against it show, from
## Rules.digits_for, so two different numbers never read the same
var label_digits := 3
var sprite_info := {}
var char_info := {}
var baked := {}
## Each story boss's arena marks, read once from baked/arenas/
var arenas := {}
var light := "golden"
var levels := []
var level_number := 33
var state := {}
var hearts := HEARTS
var rooms := []
var towers := {}
var hero: Sprite3D
var hero_shadow: Sprite3D
var hero_label: WorldLabel
var label_layer: CanvasLayer
var hero_tower := -1
var busy := false
## A move into a room is playing. A room tapped meanwhile is kept in `queued`, as
## { t, f, side }, and played as soon as the move ends (2B, tap-ahead).
var moving := false
var queued := {}
## The Fast switch in Settings: a move plays at FAST_PACE of its usual length
var fast_on := false
var hero_frame := "rest"
## Which hero the player is, "boy" or "girl", chosen on the first start and switched in
## settings at any time, Tuan's call on 2026-10-02. Both play the same. Empty until chosen.
var hero_kind := ""
var hero_picker: ColorRect
var settings_panel: PanelContainer
## The credits card and the privacy card, opened from the settings card
var credits_sheet: ColorRect
var privacy_sheet: ColorRect
var licences_sheet: ColorRect
## A short random code made on the first start and saved, which a player can quote when
## asking for help
var player_id := ""
## The picker's two buttons by hero, to mark the one chosen
var hero_buttons := {}
## True while an animation such as a jump or an attack owns his frames, so he stops breathing
var hero_acting := false
var start := "B"
## How far below the bottom floor's feet line the towers' front steps reach, in metres, read
## from the bake.
var steps_bottom := -1.9

var camera: Camera3D
var world_env: WorldEnvironment
var back: Sprite3D
var back_kind := ""
var cam_now := Vector3(0, 8, VIEW_W)
var cam_target := Vector3(0, 8, VIEW_W)
var view := "focus"
var look_x = null
var shake := 0.0
## Tuan asked for a way to turn the shake off, 2026-10-01: "some people won't like the screen
## shake every time". The choice is kept in user://settings.cfg.
var shake_on := true
## Vibration on a hit, and Reduce motion, which stills shake, flashes, zooms and the grass.
## All three switches live on the settings card and are saved.
var vibrate_on := true
var reduce_motion := false
## How loud the sound effects play, 0 to 1, set on the settings card and saved
var sound_volume := 1.0
## The sound effects, loaded on first use, and the players that take turns playing them,
## so a few can sound at once
var sounds := {}
var sound_players: Array[AudioStreamPlayer] = []
var sound_next := 0
var sound_starts: Array[int] = []
## When each sound last started, and until when a level 1 sound holds the others down, in
## milliseconds since the game opened
var sound_last := {}
var sound_duck_until := 0
## How loud the music plays, 0 to 1, saved like the sounds. The music player and the name
## of the track it plays.
var music_volume := 0.7
var music: AudioStreamPlayer
var music_track := ""
## How far under its slider the music sits right now, in decibels: 0, -14 under a fanfare,
## -40 while one track fades into the next. One tween at a time moves it, and the slider
## and this add up, so moving the slider during a dip is kept. The track waiting for the
## fade out is in music_next.
var music_dip := 0.0
var music_tween: Tween
var music_next: AudioStream
## The browser tab is hidden, and the JavaScript function that hears it. The web build gets
## no pause from Godot when a phone locks or the player switches apps, only from the page.
var page_hidden := false
var page_watch: JavaScriptObject
var settings_sheet: ColorRect
## Whether the player has swiped to look around yet. Until then, a level with no advice
## of its own says how.
var swiped := false
var disc_texture: Texture2D
## When the last screen flashes happened, to keep them under three in any second
var flash_times := []
var level_root: Node3D
## The power-ups the player owns, and the chests opened on this climb. Both are saved. A
## chest's key is "LEVEL:INDEX", INDEX counting the level's chests from 0, towers left to
## right and floors bottom to top, since level 45 will have two (save version 2). 1.x kept
## only the level's number.
var items := {}
var opened_chests := {}
## Power-ups a chest has given whose icon is still flying to its button. The power-up is
## the player's, and saved, from the moment the chest opens; its button counts it on landing.
var chest_pending := {}
## When the last chest a blast opened locked in, as a tick count, so the next waits its turn
var chest_lock_at := -100000
## When the hero landed in a chest's room, and when its opening lets the move end
var chest_land := 0
var chest_free_at := 0
## The frame a blast last reached a chest in, and when, for the chests it reaches together
var chest_blast_frame := -1
var chest_blast_start := 0
## The crowns (design/crowns-and-outfits-v1.md): the levels crowned, and the most power each
## level was won with without a Bomb or Wave, by level number as a string. A crown is never
## taken away, and both stay through Climb again.
var crowned := {}
var crown_power := {}
## This level's best power, from levels.json. -1 on the test level, which has no crown.
var level_best := -1
## What the last win earned, for its card: { power, best, blasted, crown, first }
var last_win := {}
## The highest level opened on any climb, and how many times level 100 was won. The climb
## map (3A) reads them.
var climb_highest := 1
var climb_finished := 0
## The highest power tier passed on this climb, 0 for none and 1 to 4 for TIERS, so each
## tier's banner shows once a climb. Saved, and back to 0 when a new climb starts.
var climb_tier := 0
## The faint glow behind the hero for his tier, and the tier it shows
var tier_glow: Sprite3D
var glow_tier := -1
## The hero's outfit, the slash's colour and the rewards whose card has shown
var outfit := "knight"
var slash_colour := "blue"
var looks_announced := []
## The climb map, 3A, and the replay of a beaten level started from it. While a replay plays,
## `climb_return` holds the climb's progress and hearts, which are what the save keeps.
var climb_map: ClimbMap
var replaying := false
var climb_return := {}
var looks_sheet: ColorRect
## A locked look's flat silhouette, made once
var silhouette: ShaderMaterial
## Each Looks tile, by "outfit:forest" or "slash:gold", as [button, picture, name]
var looks_tiles := {}
var looks_refresh := Callable()
## The room the hero is in. Empty while he is still in his own tower.
var hero_at := {}
## The level in progress as it stood after the last move finished, saved so a player whose
## phone closes the game comes back to the same room: { level, id, now, hint }.
## Only the level's number once it is won or lost, so it opens again at its start.
## `level_id` tells this level's data from a remade one.
var progress := {}
var level_id := 0
## The game as last saved whole: power-ups, open chests, the level's progress, hearts and
## the story seen and owed. A move, a blast or a win changes these piece by piece as it
## plays, and only `_commit` takes them, all at once, when it has finished. A save for any
## other reason, such as a slider, writes this copy, so closing the game in the middle of
## a move comes back to before it, never to half of it. Until 2026-10-03 a Bomb that
## opened a chest saved the power-up before the Bomb was spent, and reopening the game
## paid the chest again.
var kept := {}
## The level as it is at its start, before any chest on it was opened
var level_start := {}
var level_hint := ""
## The power-ups whose card has been shown, so each explains itself once
var taught := {}
# On the first levels the rule stays on screen until the first move. It hid after about
# 5 seconds, so a slow reader never saw the only rule (full audit 2026-10-06, P3)
const TEACHING_LEVELS := 3
var hint_marker: Sprite3D
var hint_panel: PanelContainer
## Whether the advice is up, and how tall it was when the view last made room for it
var tip_up := false
## The height the view leaves under the top bar for the advice, in layout units. Set as a level
## opens, from the line it opens with, and again when a move enters another tower. A line that
## comes between those leaves the view where it is.
var tip_reserve := 0.0
## Measures a line of advice before it shows
var advice_ruler: Label
## Holds the advice line under the top bar and sizes it to its text
var tip_holder: VBoxContainer
var hint_text: Label
## Counts the tips shown, so a tip's fade-out timer leaves a newer tip alone
var tip_count := 0
var tip_fade: Tween
var power_buttons := {}
var hud_top: Control
var hud_bottom: Control
## How much of the screen's top and bottom the notch and the gesture bar take, in layout
## units. The bars stay clear of them.
var safe_top := 0.0
var safe_bottom := 0.0
var label_style := "icons"
var label_icons := {}
var ring_texture: Texture2D
var grass_material: ShaderMaterial
## The sparkles in the air, and the chapter's light over the whole screen with its dark
## edges. --noair leaves out the sparkles and the edges.
var air: CPUParticles3D
var screen_light: TextureRect

var press_pos = null
## The place in the world under the press, as the player saw it when the finger came down. A
## tap plays the room there, wherever the view has gone by the time the finger lifts.
var press_world := Vector2.ZERO
var dragged := false
## How far the view has been swiped since the press, in screen pixels
var swipe_run := 0.0

var hud_level: Label
var hud_level_word: Label
var hud_hearts: Control
## How many hearts the bar lights while they pop back one at a time, or -1 for all `hearts`
var hearts_shown := -1
## VICTORY! is on the screen
var victory_up := false
## A screen under 600 points tall on a 320-point phone, in layout units (390 across): the
## producer's "under 600 points" of 2026-10-30. A 375 x 667 iPhone SE, 694 units, counts too.
const SHORT_SCREEN := 731.0
## The egg in the top bar, with its cracks, from 0 to EGG_CRACKS. See _crack_egg.
var hud_egg: Button
## The egg's picture inside its button, which shakes and glows on its own
var egg_picture: TextureRect
## The gear that opens the settings card, at the end of the top bar
var hud_gear: Button
var egg := 0
## How many eggs the player has opened, saved as egg/opened. See EGG_BEGINNER.
var egg_opened := 0
## A won level's crack is saved at once but shown 1.70 s into the win, by _play_crack
var egg_crack_due := false
var egg_cracking := false
## A ready egg's glow and the gold ring that pulses round it every 2.4 s
var egg_glow: TextureRect
var egg_ring: TextureRect
var egg_ring_pulse: Tween
## A tap on the screen during an opening, for the next beat to read
var egg_tapped := false
var egg_light_at := -100000
## The words a win's crack shows while they fade
var crack_words: Label
var egg_shake: Tween
## Starts the level over for a heart, after asking. It sits in the hearts' box.
var restart_button: Button
var card: PanelContainer
var card_title: Label
var card_body: Label
var card_power_box: VBoxContainer
var card_power: Label
var card_after: Label
## Smaller words under the body, such as the warning of a boss level next. Hidden when empty.
var card_note: Label
var card_crown: TextureRect
## The new outfit or slash on its unlock card, and a count of the cards shown, so a card's
## timed reveal stops when another card takes its place
var card_picture: TextureRect
var card_run := 0
var card_button: Button
## A second, quieter button under the first, for a card that asks before it acts
var card_cancel: Button
## What the card's button does: play the level again, unless the card says otherwise
var card_action: Callable
## What the second button does, if more than closing the card
var card_cancel_action := Callable()
## The title screen while it shows, and the boss level whose name banner has shown, so a
## retry does not show it again
var title_layer: CanvasLayer
## The story scenes, from res://story/scenes.json, and the ones this player has seen. Each
## plays once on the climb; Settings has a Story card to watch the seen ones again.
var story_scenes := {}
var story_seen := {}
## What a win still has to show: the scene after the level, and after level 100 the
## ending. It is saved with the win, so a player who closes the game on the card or in
## the scene sees it on the next start. Until 2026-10-03 it was lost for good.
var owed := []
## The scene playing now, which Back skips
var story_player: StoryPlayer
var story_sheet: ColorRect
var boss_banner_for := -1
## The level of this visit. Opening another level starts a new visit, so a boss's entrance
## and a named level's banner show again when the player comes back.
var visit_level := -1
## The boss show: its power bar, whether the entrance is playing and which run of it, its
## Skip button and fade, the balloon showing now, whether the hero's power has passed the
## boss's in this try, and whether the level was just opened again after a death
var boss_bar: BossBar
var show_layer: CanvasLayer
var balloon_layer: CanvasLayer
var entrance_on := false
var entrance_run := 0
var show_skip: Button
var show_fade: ColorRect
var show_balloon: Control
var show_balloons := 0
var show_passed := false
var show_just_passed := false
var show_retry := false
var cam_tween: Tween
## The banner showing now, which Skip takes away
var last_banner: CanvasLayer
## Banners waiting their turn, each [small, colour, big, hold, under_bar, level]: one band
## shows at a time (full audit 2026-10-29, minor 2)
var banner_queue := []
## The camera shake's place now, the place it drifts to and the time left before a new one
var shake_at := Vector3.ZERO
var shake_to := Vector3.ZERO
var shake_wait := 0.0
var banner_on := false
## The boss's next line, waiting for the balloon before it to have had its time, and which
## turn of lines it belongs to; a new try or the final blow starts a new turn and drops it
var line_waiting := []
var line_turn := 0
## When the last balloon opened and began to close, in msec
var balloon_opened := -100000
var balloon_closed := -100000
## Every band showing, so numbers its edges would cut can stand back
var banner_bands := []
## Whether the effects have drawn once since the game opened, see _warm_up
var warmed_up := false
## The Turn your phone upright screen, over everything while a phone is held sideways
var upright_layer: CanvasLayer
## Each card that keeps clear of the top bar, as [holder, scroll], refitted when the screen
## changes size
var fitted_cards := []

var args := {}
## The rewarded ad on the out-of-hearts card, iPhone only. See ads.gd.
var ads: Ads
## Set when the player closes the ad before its reward, so the card can say why only the
## step back is left. Either choice on the card clears it.
var ad_closed_early := false
var clock := 0.0


func _ready() -> void:
	_read_args()
	ads = Ads.new(args.get("ad", ""))
	add_child(ads)
	_fit_window()
	_load_save()
	_watch_page()
	label_style = args.get("labels", label_style)
	for id in ["sword", "skull"]:
		label_icons[id] = load("res://sprites/ui/label-%s.png" % id)
	# Jersey 10 Spire for every word of the interface, with hard edges, in a copy whose sizes
	# land on whole font pixels (tools/make_ui_font.py). It has no Vietnamese letters. Baloo 2
	# ExtraBold fills them in, on `font_vietnamese`, as a label's line grows to its tallest
	# fallback: Baloo's 49 points at the body's size would part every line in the game.
	font = load("res://fonts/jersey-10-spire-ui.ttf")
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font_vietnamese = FontVariation.new()
	font_vietnamese.base_font = font
	font_vietnamese.fallbacks = [load("res://fonts/baloo2-vietnamese-800.woff2"), load("res://fonts/baloo2-latin-ext-800.woff2")]
	# Jersey 10, with hard edges, so the numbers match the pixel sprites. Pixelify Sans was
	# tried first, but its 5 reads as an S. The Spire copy gives the 1 one more font pixel
	# after it, so "11" stays two strokes at small sizes (art/overhaul/ui/README.md).
	number_font = load("res://fonts/jersey-10-spire.ttf")
	number_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	number_font.hinting = TextServer.HINTING_NONE
	number_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	number_font.fallbacks = [font]
	sprite_info = JSON.parse_string(FileAccess.get_file_as_string("res://data/sprites.json"))
	char_info = JSON.parse_string(FileAccess.get_file_as_string("res://sprites/chars/chars.json"))
	levels = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	story_scenes = StoryPlayer.load_scenes()
	# A new player starts the climb at level 1; after that the save holds where they are
	level_number = int(args.get("level", str(progress.get("level", 1))))
	# A level that does not exist, from a test option or a damaged save, starts the saved
	# level, or level 1. Level 0, the test level, is for test options only.
	if level_number < (0 if args.has("level") else 1) or level_number > levels.size():
		level_number = int(progress.get("level", 1)) if typeof(progress.get("level")) in [TYPE_INT, TYPE_FLOAT] else 1
		if level_number < 1 or level_number > levels.size():
			level_number = 1
	start = args.get("start", "B")
	get_tree().root.content_scale_size = Vector2i(390, LAYOUT_H)
	_build_environment()
	_apply_speed_options()
	_build_hud()
	_build_show()
	_build_upright()
	grass_material = _make_grass_material()
	_apply_motion()
	level_root = Node3D.new()
	add_child(level_root)
	hero = _character(_hero_base(), 1.0)
	add_child(hero)
	hero_shadow = hero.get_child(0)
	hero_label = _label(1.1)
	get_viewport().size_changed.connect(_refit_view)
	load_level()
	# The title screen comes first, unless a test option opens a scene of its own or plays
	# by itself, which --title overrides
	if args.has("title") or not ["moves", "picker", "settings", "credits", "privacy", "shots", "story", "map", "looks"].any(func(a): return args.has(a)):
		_open_title()
	# --picker opens it for a test, as Settings does
	elif hero_kind == "" or args.has("picker"):
		_open_hero_picker()
	# --story=24 plays that scene for a test, over the level
	if args.has("story"):
		_story(args.story, true)
	# --map opens the climb map, --looks Settings > Looks, --replay=8 a replay of level 8
	if args.has("replay") and args.replay.is_valid_int():
		_start_replay(int(args.replay))
	if args.has("map"):
		_open_map.call_deferred()
		if args.get("mapcard", "").is_valid_int():
			(func(): climb_map.open_card(int(args.mapcard))).call_deferred()
		# --mapy=844 holds the map at that scroll, for a test, and --nohaze leaves out the mist
		if args.get("mapy", "").is_valid_int():
			get_tree().create_timer(1.0).timeout.connect(func(): climb_map.scroll.scroll_vertical = int(args.mapy))
		if args.has("nohaze"):
			get_tree().create_timer(0.1).timeout.connect(func(): climb_map.haze.visible = false)
	if args.has("uirects"):
		var dump := Timer.new()
		dump.wait_time = 1.0
		dump.autostart = true
		dump.timeout.connect(_print_ui_rects)
		add_child(dump)
	if args.has("looks"):
		_open_looks()
	if args.has("moves"):
		_autoplay(args.moves)
	if args.has("shots"):
		_take_shots(args.shots)


## Test options, such as --level=60 or ?items=bomb:99, work only in a test build, so a
## player cannot skip levels or give themselves power-ups from the page's address, and a
## bad value cannot stop the game (QA 2026-10-03, #13). A test build is either of these:
##   - a debug build: the editor, `./run.sh`, `godot --path godot ...`, the headless
##     checks in tools/, or an export made with --export-debug
##   - an export from the "Web test" preset, which adds the `test_options` feature:
##     `godot --headless --path godot --export-release "Web test"` writes build/web-test/,
##     a release-speed web build that reads the page's address as before
## The "Web" preset exported with --export-release, the build players get, ignores them.
func _read_args() -> void:
	if not (OS.is_debug_build() or OS.has_feature("test_options")):
		return
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	# In a browser, the page's address takes the same options: index.html?level=60&fps
	if OS.has_feature("web"):
		var query = JavaScriptBridge.eval("JSON.stringify(Array.from(new URLSearchParams(location.search)))")
		if query != null:
			for pair in JSON.parse_string(str(query)):
				args[pair[0]] = pair[1]


## Test switches for finding what makes the game slow on a phone: --fps shows the frame
## rate, --noglow turns the glow off, --scale=0.6 draws the 3D at 60% of the screen's
## pixels, and --msaa=2 turns on smoothed edges, which were on until 2026-10-02 but
## changed almost nothing, since every edge in the game is a picture's own.
func _apply_speed_options() -> void:
	var view := get_viewport()
	if args.has("noglow"):
		world_env.environment.glow_enabled = false
	if args.has("scale"):
		view.scaling_3d_scale = clampf(float(args.scale), 0.25, 1.0)
	if args.has("msaa"):
		view.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][clampi(int(args.msaa) / 2, 0, 2)]
	if args.has("fps"):
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		var readout := Label.new()
		readout.position = Vector2(8, 60)
		readout.add_theme_font_size_override("font_size", 16)
		readout.add_theme_color_override("font_color", Color.YELLOW)
		readout.add_theme_color_override("font_outline_color", Color.BLACK)
		readout.add_theme_constant_override("outline_size", 4)
		layer.add_child(readout)
		var timer := Timer.new()
		timer.wait_time = 0.5
		timer.autostart = true
		timer.timeout.connect(func():
			readout.text = "%d fps  %.1f ms
%d draws  %dx%d  %s" % [Engine.get_frames_per_second(),
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				DisplayServer.window_get_size().x, DisplayServer.window_get_size().y,
				RenderingServer.get_current_rendering_method()])
		layer.add_child(timer)


# ---------- world ----------

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a2430")
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	# Everything is baked already lit; the glow only catches the hit flashes. A phone's
	# browser goes without it: it cost about a quarter of the frame on a slow test GPU
	env.glow_enabled = not OS.has_feature("web")
	env.glow_intensity = 0.7
	env.glow_hdr_threshold = 1.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Straight on and orthographic, the same camera the towers were baked with, so they lie
	# side by side and on top of each other with nothing to match up.
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.near = 1.0
	camera.far = 200.0
	add_child(camera)

	# The sky, hills and the Dark Lord's castle ride with the camera, slower than the towers.
	back = Sprite3D.new()
	_flat(back)
	camera.add_child(back)

	_build_screen_light()
	label_layer = CanvasLayer.new()
	label_layer.layer = 1
	add_child(label_layer)
	if args.has("bands"):
		_draw_bands()


## Shaded strips where the top and bottom UI will go, so a mockup shows the space the
## towers have to live in.
func _draw_bands() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var size := get_viewport().get_visible_rect().size
	var kind := "phone" if size.x / size.y <= 1.1 else "wide"
	for band in [[0.0, UI_TOP[kind]], [1.0 - UI_BOTTOM[kind], UI_BOTTOM[kind]]]:
		var rect := ColorRect.new()
		rect.color = Color(0.1, 0.8, 1.0, 0.22)
		rect.position = Vector2(0, band[0] * size.y)
		rect.size = Vector2(size.x, band[1] * size.y)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(rect)
		var text := Label.new()
		text.text = "UI"
		text.add_theme_font_override("font", font)
		text.add_theme_font_size_override("font_size", 28)
		text.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
		text.position = Vector2(size.x - 60, band[0] * size.y + band[1] * size.y / 2 - 18)
		layer.add_child(text)


## The chapter's light over the whole screen, as in the Octopath pictures in
## art/references/: warm light added from the sky at the top, and the edges darkened toward
## the corners so the eye goes to the middle. Tinting the baked pictures can only darken
## them, so this is what lifts the grey morning. One still picture stretched over the
## screen, under the numbers and the bars, whose premultiplied alpha both adds and darkens:
## one layer, no blur, nothing worked out after it is made. art/tools/pixel_effects.py draws
## one for each chapter, and _build_air picks it.
func _build_screen_light() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	screen_light = TextureRect.new()
	screen_light.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen_light.stretch_mode = TextureRect.STRETCH_SCALE
	screen_light.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	screen_light.material = blend
	layer.add_child(screen_light)


## Sparkles drifting slowly up through the air in front of the towers, as the art plan
## asks, in the chapter's colour (AIR), each twinkling as it goes. One set of particles for
## the whole level, worked out on the CPU, which the web build's renderer can draw. Off
## with Reduce motion, and with --noair, which leaves the dark screen edges out too.
func _build_air(from_x: float, to_x: float) -> void:
	screen_light.texture = load("res://sprites/fx/screen-%s%s.png" % [light, "-noair" if args.has("noair") else ""])
	if args.has("noair"):
		return
	var top := 0.0
	for t in towers:
		top = maxf(top, towers[t].top)
	var bottom := steps_bottom - 1.5
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.2, 0.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.albedo_texture = load("res://sprites/fx/mote.png")
	mesh.material = m
	air = CPUParticles3D.new()
	air.mesh = mesh
	# About two for every metre across, some 20 on a phone's screen
	air.amount = maxi(int((to_x - from_x) * 2.0), 8)
	air.lifetime = 7.0
	air.preprocess = 7.0
	air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	air.emission_box_extents = Vector3((to_x - from_x) / 2, (top - bottom) / 2, 0.3)
	air.position = Vector3((from_x + to_x) / 2, (top + bottom) / 2, 1.0)
	air.direction = Vector3(0.3, 1, 0)
	air.spread = 70.0
	air.gravity = Vector3.ZERO
	air.initial_velocity_min = 0.05
	air.initial_velocity_max = 0.25
	air.scale_amount_min = 0.6
	air.scale_amount_max = 1.2
	air.color = AIR.get(light, AIR.golden)
	# Each fades in, twinkles twice and fades out
	var twinkle := Gradient.new()
	twinkle.offsets = PackedFloat32Array([0.0, 0.15, 0.35, 0.5, 0.65, 0.85, 1.0])
	twinkle.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0.25), Color.WHITE,
		Color(1, 1, 1, 0.3), Color.WHITE, Color(1, 1, 1, 0)])
	air.color_ramp = twinkle
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	air.visible = not reduce_motion
	air.emitting = not reduce_motion
	level_root.add_child(air)


func _load_baked() -> void:
	var chapter := clampi((level_number - 1) / 25, 0, LIGHTS.size() - 1)
	light = LIGHTS[chapter]
	# Only some chapters' light may be baked yet; the golden afternoon always is.
	if not FileAccess.file_exists("res://baked/%s/towers.json" % light):
		light = "golden"
	baked = JSON.parse_string(FileAccess.get_file_as_string("res://baked/%s/towers.json" % light))
	back_kind = ""
	var shell: Dictionary = baked.shells["1"]
	steps_bottom = (shell.origin[1] - shell.steps_bottom) / baked.ppm


## The grass the towers stand on: copies of one baked strip laid side by side under the whole
## level, moving with the towers, so they and their ground are one piece in front of the far
## layer.
func _build_ground(from_x: float, to_x: float) -> void:
	var info: Dictionary = baked.ground
	var ppm: float = baked.ppm
	var step: float = info.repeat_px / ppm
	var x := from_x
	while x < to_x + step:
		level_root.add_child(_picture("res://baked/%s/ground.png" % light, Vector2(info.origin[0], info.origin[1]), Vector3(x, 0, GROUND_Z), ppm))
		x += step


## Blades of grass that sway in the wind, over the baked ground: Dylearn's pixel-art grass,
## which Tuan brought in from a creator's guide on 2026-10-01. A blade grows only where the
## ground picture is green, so paths and worn earth stay bare, and it takes the ground's
## colour under its root, so it carries each chapter's light. Where a tower's own picture
## covers the ground, its path and worn ring, blades grow only on its green.
##
## There is no floor to stand them on: the ground is a picture facing the camera. A blade's
## height on the screen stands for how far back it is, and its z only decides what covers
## what. Blades below a tower's front edge are in front of it, the rest behind.
func _build_grass(ground_from: float, from_x: float, to_x: float) -> void:
	var ppm: float = baked.ppm
	var info: Dictionary = baked.ground
	var step: float = info.repeat_px / ppm
	# Every chapter is the same field under a different light. Where grass grows is read
	# from the golden afternoon, where it is plainly green; its colour from this chapter.
	var ground: Image = load("res://baked/%s/ground.png" % light).get_image()
	var ground_mask: Image = load("res://baked/golden/ground.png").get_image()
	var shells := []
	for t in towers:
		var n: int = towers[t].floors.size()
		var arena := _arena(t)
		if not arena.is_empty():
			# The arena is baked in one light only, so it is its own mask
			var image: Image = load(_shell_path(t, n)).get_image()
			shells.append({ "x": _tower_x(t), "z": _tower_z(t), "info": arena.shell, "image": image, "mask": image })
			continue
		shells.append({ "x": _tower_x(t), "z": _tower_z(t), "info": baked.shells[str(n)],
			"image": load(_shell_path(t, n)).get_image(),
			"mask": load("res://baked/golden/shell-%d.png" % n).get_image() })
	var rng := RandomNumberGenerator.new()
	rng.seed = level_number
	var transforms := []
	var colors := []
	var accents := []
	# From just under the hedge, down past the bottom of the screen
	var top := -0.2
	var bottom := steps_bottom - 3.5
	var area := (to_x - from_x) * (top - bottom)
	var blade: float = float(args.get("grass", str(GRASS_BLADE)))
	# Smaller blades grow closer together, so the field stays as full
	var tries := int(area * GRASS_DENSITY * pow(GRASS_BLADE / blade, 2.0))
	for i in tries:
		var x := rng.randf_range(from_x, to_x)
		# A little denser toward the back, where the field is squeezed on the screen
		var y := lerpf(bottom, top, sqrt(rng.randf()))
		var px := fposmod(x - ground_from + step / 2.0, step) * ppm
		var py: float = info.origin[1] - y * ppm
		if py < 0 or py >= ground.get_height():
			continue
		var color := ground.get_pixelv(Vector2i(int(px), int(py)))
		var mask := ground_mask.get_pixelv(Vector2i(int(px), int(py)))
		if mask.a < 0.9 or not _is_grass(mask):
			continue
		var near: Dictionary = shells[0]
		for sh in shells:
			if absf(sh.x - x) < absf(near.x - x):
				near = sh
		var sx: float = near.info.origin[0] + (x - near.x) * ppm
		var sy: float = near.info.origin[1] - y * ppm
		var img: Image = near.image
		if sx >= 0 and sy >= 0 and sx < img.get_width() and sy < img.get_height():
			var over: Color = near.mask.get_pixelv(Vector2i(int(sx), int(sy)))
			if over.a > 0.5:
				if not _is_grass(over):
					continue
				color = img.get_pixelv(Vector2i(int(sx), int(sy)))
		var front: float = (near.info.steps_bottom - near.info.origin[1]) / -ppm
		var z: float = near.z + (front - y) * 0.25
		var size := rng.randf_range(0.8, 1.15)
		var basis := Basis.from_scale(Vector3(size * (1 if rng.randf() < 0.5 else -1), size, 1))
		transforms.append(Transform3D(basis, Vector3(x, y, z)))
		var tint: Color = _blade_color(color, rng.randf_range(0.92, 1.08)) * GRADE.get(light, Color.WHITE)
		# The full renderers want instance colours in linear light; the web build's
		# Compatibility renderer shows them as given
		colors.append(tint if RenderingServer.get_current_rendering_method() == "gl_compatibility" else tint.srgb_to_linear())
		accents.append(1.0 if rng.randf() < 1.0 / 30.0 else 0.0)
	var mesh := QuadMesh.new()
	mesh.size = Vector2(blade, blade)
	# The quad's origin at its bottom edge, the root, which the wind turns it round
	mesh.center_offset = Vector3(0, blade / 2.0, 0)
	mesh.material = grass_material
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
		mm.set_instance_custom_data(i, Color(accents[i], 0, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	level_root.add_child(node)


## A blade's colour: the ground's brightness under it, which carries the chapter's light,
## turned from the ground's olive toward a fresh green like the grass in Dylearn's guide.
func _blade_color(ground: Color, lift: float) -> Color:
	var h := lerpf(ground.h, GRASS_HUE, 0.65)
	return Color.from_hsv(h, clampf(ground.s * 1.25, 0.0, 0.8), clampf(ground.v * lift, 0.0, 1.0))


## Grass, not the brown of a path, the grey of a stone or the dark of a bush. In the golden
## light the grass is olive, about as red as it is green.
func _is_grass(c: Color) -> bool:
	return c.g >= c.r * 0.95 and c.g > c.b * 1.3 and c.get_luminance() > 0.2


func _make_grass_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/grass.gdshader")
	m.set_shader_parameter("blade_texture", load("res://sprites/grass/grassleaf.png"))
	m.set_shader_parameter("accent_texture", load("res://sprites/grass/accentleaf.png"))
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = noise
	m.set_shader_parameter("wind_noise", tex)
	return m


## Unlit, smooth and see-through: the pictures are baked with their light in them.
func _flat(s: SpriteBase3D) -> void:
	s.shaded = false
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Shifts a sprite's picture so that pixel `px`, counted from the top left, sits on the node.
func _anchor(s: Sprite3D, px: Vector2) -> void:
	var size := s.texture.get_size()
	s.centered = true
	s.offset = Vector2(size.x / 2 - px.x, px.y - size.y / 2)


func _picture(path: String, px: Vector2, at: Vector3, ppm: float) -> Sprite3D:
	var s := Sprite3D.new()
	_flat(s)
	s.texture = load(path)
	s.pixel_size = 1.0 / ppm
	_anchor(s, px)
	s.position = at
	s.modulate = GRADE.get(light, Color.WHITE)
	s.set_meta("tint", s.modulate)
	return s


func _tower_x(t: int) -> float:
	return (t + 1) * SPACING


## Towers further right sit a little further back, so a stair never covers the next room.
func _tower_z(t: int) -> float:
	return -0.4 * (t + 1)


## Which baked room goes in each floor. Fork floors always get the fork room. The hero's
## own tower has his armoury at the bottom and walled-up floors above it.
func _room_kinds(t: int, floors: int) -> Array:
	var kinds := []
	for f in floors:
		if t < 0:
			kinds.append("armoury" if f == 0 else "sealed")
			continue
		if state.level.towers[t][f].kind == "fork":
			kinds.append("fork")
			continue
		# A story boss's arena, design/boss-shows-v1.md: his own hall, baked with its tower
		if state.level.towers[t][f].kind == "boss" and not _arena(t).is_empty():
			kinds.append("arena")
			continue
		var k: int = hash([level_number, t, f]) % ROOM_KINDS.size()
		if f > 0 and ROOM_KINDS[k] == kinds[f - 1]:
			k = (k + 1) % ROOM_KINDS.size()
		kinds.append(ROOM_KINDS[k])
	return kinds


## One tower: its baked shell, and a baked room behind each hole. Returns what the rest of
## the level needs to know: its group, top, and each floor's feet line and opening.
func _build_tower(t: int, floors: int) -> Dictionary:
	var g := Node3D.new()
	level_root.add_child(g)
	var arena := _arena(t)
	var shell: Dictionary = baked.shells[str(floors)] if arena.is_empty() else arena.shell
	var ppm: float = baked.ppm
	var origin := Vector2(shell.origin[0], shell.origin[1])
	var x := _tower_x(t)
	var z := _tower_z(t)
	g.add_child(_picture(_shell_path(t, floors), origin, Vector3(x, 0, z), ppm))
	var to_world := func(px: float, py: float) -> Vector2:
		return Vector2(x + (px - origin.x) / ppm, (origin.y - py) / ppm)
	var kinds := _room_kinds(t, floors)
	var info := { "group": g, "floors": [], "top": to_world.call(0, 0).y }
	for f in floors:
		var o: Array = shell.openings[f]
		var shift: Array = arena.room if kinds[f] == "arena" else baked.rooms[kinds[f]]
		var corner: Vector2 = to_world.call(o[0] + shift[0], o[1] + shift[1])
		var room_path := "res://baked/arenas/room-arena-%s.png" % arena.boss if kinds[f] == "arena" else "res://baked/%s/room-%s.png" % [light, kinds[f]]
		var room := _picture(room_path, Vector2.ZERO, Vector3(corner.x, corner.y, z - 0.1), ppm)
		room.modulate *= ROOM_GRADE.get(light, Color.WHITE)
		room.set_meta("tint", room.modulate)
		g.add_child(room)
		var top_left: Vector2 = to_world.call(o[0], o[1])
		var bottom_right: Vector2 = to_world.call(o[2], o[3])
		var floor := {
			"feet": to_world.call(origin.x, shell.feet[f]).y,
			"rect": Rect2(top_left.x, bottom_right.y, bottom_right.x - top_left.x, top_left.y - bottom_right.y),
			"room": room,
		}
		if kinds[f] == "fork":
			# Each alcove's gate, hidden until the hero picks the other alcove
			floor.gates = []
			for side in ["left", "right"]:
				var at: Array = baked.gates[side]
				var gate_corner: Vector2 = to_world.call(o[0] + at[0], o[1] + at[1])
				var gate := _picture("res://baked/%s/gate-%s.png" % [light, side], Vector2.ZERO, Vector3(gate_corner.x, gate_corner.y, z - 0.05), ppm)
				gate.visible = false
				g.add_child(gate)
				floor.gates.append(gate)
		info.floors.append(floor)
	return info


## A story boss's arena, art/overhaul/rooms/README.md: on levels 25, 50, 75 and 100 the boss's
## four-room tower is baked whole in that chapter's light, its top room his hall, 2.99 m from
## the feet line to the top of the opening against 2.2 m in other rooms. Its shell is taller,
## or shorter where the arena is the open roof, so every mark comes from its own json in
## baked/arenas/, never from towers.json. Empty for every other tower.
func _arena(t: int) -> Dictionary:
	if t < 0 or not LIEUTENANTS.has(level_number) or args.has("noarena"):
		return {}
	var floors: Array = state.level.towers[t]
	if floors.size() != 4 or floors[3].kind != "boss":
		return {}
	var boss: String = LIEUTENANTS[level_number][0]
	if not arenas.has(boss):
		var path := "res://baked/arenas/arena-%s.json" % boss
		arenas[boss] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return arenas[boss]


func _shell_path(t: int, floors: int) -> String:
	var arena := _arena(t)
	if arena.is_empty():
		return "res://baked/%s/shell-%d.png" % [light, floors]
	return "res://baked/arenas/shell-arena-%s.png" % arena.boss


func _dim(t: int, amount: Color, seconds := 0.0) -> void:
	for node in towers[t].group.find_children("*", "SpriteBase3D", true, false):
		var to: Color = node.get_meta("tint", Color.WHITE) * amount
		if seconds > 0.0:
			create_tween().tween_property(node, "modulate", to, seconds)
		else:
			node.modulate = to


# ---------- characters and labels ----------

## A drawn character, its feet on the node, with the soft shadow it stands on.
func _character(name: String, share: float) -> Sprite3D:
	var info: Dictionary = char_info[name]
	var s := Sprite3D.new()
	_flat(s)
	# Small pixel sprites, drawn without smoothing so every art pixel keeps hard edges
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.texture = _hero_texture(name) if name.begins_with("hero") else load("res://sprites/chars/%s.png" % name)
	s.set_meta("art_h", float(info.body_h))
	# Every character is drawn at the same pixel size, so metres per source pixel follow from
	# the hero: the attack pose, crouched, comes out shorter than the resting one.
	var h: float = CHARACTER_H * share
	# Both heroes share the boy's pixel size. The girl is drawn 35 pixels tall, so she
	# stands a little shorter; scaling her to his height made her pixels 11% bigger than
	# everyone else's (full audit 2026-10-06, A3).
	if name.begins_with("hero"):
		h = CHARACTER_H * float(info.src_h) / float(char_info["hero"].src_h)
	s.pixel_size = h / float(info.body_h)
	_anchor(s, Vector2(info.size[0] / 2.0, info.pad + info.body_h))
	s.set_meta("height", h)
	s.modulate = SPRITE_TINT.get(light, Color.WHITE)
	s.set_meta("tint", s.modulate)
	# A pixel oval, darker under the feet, so it still shows on a dark floor. The soft one
	# in sprites/chars was too faint to see there, and the feet seemed to float.
	var shadow := Sprite3D.new()
	_flat(shadow)
	shadow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shadow.texture = load("res://sprites/fx/shadow.png")
	shadow.pixel_size = 0.72 * (info.size[0] - info.pad * 2) * s.pixel_size / shadow.texture.get_width()
	shadow.position = Vector3(0, 0, -0.02)
	shadow.name = "shadow"
	s.add_child(shadow)
	return s


## Shows one frame of the hero's animation: rest, breathe, crouch, air, land, windup,
## lunge, follow, hurt or defeated. Each frame stands on his body's middle, so the wide ones
## such as the lunge do not slide him sideways.
func _hero_frame(frame: String) -> void:
	var base := _hero_base()
	var name := base if frame == "rest" else base + "-" + frame
	hero_frame = frame
	var info: Dictionary = char_info[name]
	hero.texture = _hero_texture(name)
	hero.pixel_size = CHARACTER_H * float(info.src_h) / float(char_info["hero"].src_h) / float(info.body_h)
	var cx: float = info.get("cx", info.size[0] / 2.0)
	if hero.flip_h:
		cx = info.size[0] - cx
	_anchor(hero, Vector2(cx, info.pad + info.body_h))


## The name the chosen hero's frames are saved under: "hero" for the boy, "heroine" for the
## girl.
func _hero_base() -> String:
	return "heroine" if hero_kind == "girl" and char_info.has("heroine") else "hero"


## Becomes the other hero on the spot, keeping the pose and the room.
func _set_hero(kind: String) -> void:
	hero_kind = kind
	_save()
	_hero_frame(hero_frame)


func _hero_face(left: bool) -> void:
	hero.flip_h = left
	_hero_frame(hero_frame)


## Between moves he stands and breathes, the chest rising every couple of seconds.
func _hero_idle() -> void:
	hero_acting = false
	_hero_frame("rest")


func _hero_breathe() -> void:
	if hero_acting or not hero.visible or reduce_motion:
		return
	var frame := "breathe" if fmod(clock, 2.2) > 1.3 else "rest"
	if frame != hero_frame:
		_hero_frame(frame)


## An old placeholder sprite, for what is not drawn yet, blown up with its pixels kept square.
func _placeholder(name: String) -> AnimatedSprite3D:
	var info: Dictionary = sprite_info[name]
	var sheet: Texture2D = load("res://sprites/%s.png" % name)
	var frames := SpriteFrames.new()
	var w := int(info.width)
	var h := int(info.height)
	for i in int(info.frames):
		var atlas := AtlasTexture.new()
		atlas.atlas = sheet
		atlas.region = Rect2(i * w, 0, w, h)
		frames.add_frame("default", atlas)
	frames.set_animation_speed("default", 5.0)
	var s := AnimatedSprite3D.new()
	s.sprite_frames = frames
	_flat(s)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.pixel_size = OLD_PX
	s.offset = Vector2(0, h / 2.0 - 2)
	s.set_meta("height", h * OLD_PX)
	s.play("default")
	s.frame = randi() % int(info.frames)
	return s


## A drawn pickup with a soft glow of its colour behind it, or a plain glowing orb if its
## drawing is not in yet. The chest and the mirror are furniture standing on the floor, with
## a shadow and no glow.
func _pickup(kind: String, color: Color) -> Sprite3D:
	var art: Array = PICKUPS.get(kind, ["", 0.8])
	if not char_info.has(art[0]):
		return _orb(color)
	var s := _character(art[0], art[1] / CHARACTER_H)
	if kind in ["chest", "chest-open", "mirror"]:
		return s
	var halo := _orb(color)
	halo.pixel_size *= art[1] * 1.6 / 0.8
	halo.offset.y = 64 * 0.62
	var soft := Color(color, 0.32)
	halo.modulate = soft
	halo.set_meta("tint", soft)
	halo.position = Vector3(0, 0, -0.04)
	s.add_child(halo)
	return s


## A closed chest's glint: the white star on its lid's top right corner fades in over 0.1 s
## and out over 0.2 s every CHEST_GLINT_EVERY seconds, each chest from its own random point
## so two do not blink together. Its fade is the sprite's transparency, since _dim sets the
## modulate of everything in a tower. None with Reduce motion.
func _add_glint(chest: Sprite3D) -> void:
	var info: Dictionary = char_info["chest"]
	var glint := Sprite3D.new()
	_flat(glint)
	glint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glint.texture = load("res://sprites/fx/star.png")
	glint.pixel_size = CHEST_GLINT_M / glint.texture.get_width()
	glint.position = Vector3((CHEST_GLINT_PX.x - info.size[0] / 2.0) * chest.pixel_size, (info.pad + info.body_h - CHEST_GLINT_PX.y) * chest.pixel_size, 0.03)
	glint.transparency = 1.0
	glint.name = "glint"
	chest.add_child(glint)
	var wait := glint.create_tween()
	wait.tween_interval(randf() * CHEST_GLINT_EVERY)
	wait.tween_callback(func():
		var blink := glint.create_tween().set_loops()
		blink.tween_method(func(a: float): glint.transparency = 1.0 if reduce_motion else 1.0 - a, 0.0, 1.0, 0.1)
		blink.tween_method(func(a: float): glint.transparency = 1.0 if reduce_motion else 1.0 - a, 1.0, 0.0, 0.2)
		blink.tween_interval(CHEST_GLINT_EVERY - 0.3))


## A glowing orb in the pickup's colour, for what is not drawn yet.
func _orb(color: Color) -> Sprite3D:
	var s := Sprite3D.new()
	_flat(s)
	s.texture = load("res://sprites/chars/orb.png")
	s.pixel_size = 0.8 / 128.0
	s.modulate = color
	s.set_meta("tint", color)
	s.set_meta("height", 0.8)
	return s


## A number in the world, or with `words`, a banner in the game's own font.
func _label(size := 1.0, words := false) -> WorldLabel:
	var l := WorldLabel.new(font if words else number_font, NUMBER_H * size, label_style == "plates")
	l.cap = UiKit.CAP if words else PIXEL_CAP
	label_layer.add_child(l)
	return l


## What stands in a room: the drawn enemies by strength, placeholders for the rest.
func _thing(cell: Dictionary, tier: float, share: float) -> Node3D:
	var node: Node3D
	var lift := 0.0
	match cell.kind:
		"boss":
			var lieutenant: Array = LIEUTENANTS.get(level_number, [])
			if not lieutenant.is_empty() and char_info.has(lieutenant[0]):
				node = _character(lieutenant[0], lieutenant[1] * share)
				node.set_meta("kind", lieutenant[0])
			else:
				# Each chapter's guard boss. Only chapter 1's red dark knight is tinted.
				var guard: String = _cast()[3]
				node = _character(guard, DRAWN[guard][0] * BOSS_SHARE * share)
				if guard == "darkknight":
					node.modulate *= BOSS_TINT
					node.set_meta("tint", node.modulate)
				node.set_meta("kind", guard)
		"grower":
			node = _character("troll", DRAWN.troll[0])
			node.set_meta("kind", "troll")
		"sorcerer":
			node = _character("sorcerer", SORCERER_SHARE) if char_info.has("sorcerer") else _placeholder("sorcerer")
			node.set_meta("kind", "sorcerer")
		"chest", "mirror":
			var open: bool = cell.kind == "chest" and cell.get("opened", false) and char_info.has("chest-open")
			node = _pickup("chest-open" if open else cell.kind, BURST[cell.kind])
			if cell.kind == "chest" and not open and char_info.has("chest"):
				_add_glint(node)
		"enemy":
			# The weakest third are the chapter's smallest enemy, slimes in chapter 1. Tuan
			# asked for the slime back in place of the wisp, 2026-10-01.
			var cast := _cast()
			var kind: String = cast[0] if tier < 0.34 else (cast[1] if tier < 0.7 else cast[2])
			node = _character(kind, DRAWN[kind][0] * share)
			node.set_meta("kind", kind)
			lift = DRAWN[kind][1]
		_:
			node = _pickup(cell.kind, BURST.get(cell.kind, Color.WHITE))
			lift = 0.45
	if lift > 0.0:
		# It hovers and bobs, so it casts no shadow on the floor
		node.set_meta("float", lift)
		node.set_meta("phase", randf() * TAU)
		node.add_to_group("floating")
		for child in node.get_children():
			if child.name == "shadow":
				child.visible = false
	if share != 1.0 and cell.kind != "enemy":
		node.scale = Vector3.ONE * share
	if node.has_meta("kind"):
		_stir(node)
	return node


## The cast of this level's chapter, the same chapter its light comes from, or `--cast=2`
## for a test, so level 0 can show any chapter's enemies.
func _cast() -> Array:
	var chapter := clampi((level_number - 1) / 25, 0, CASTS.size() - 1)
	if args.has("cast"):
		chapter = clampi(int(args.cast) - 1, 0, CASTS.size() - 1)
	var cast: Array = CASTS[chapter]
	return cast if cast.all(func(k): return char_info.has(k)) else CASTS[0]


## Sets an enemy stirring on its own beat until it is hit.
func _stir(node: Node3D) -> void:
	node.set_meta("scale", node.scale)
	node.set_meta("beat", randf() * 10.0)
	node.add_to_group("idling")


## Stops an enemy stirring, and its goblins if it is a gang, so a tween can move it.
func _still(node: Node3D) -> void:
	node.remove_from_group("idling")
	node.remove_from_group("floating")
	for child in node.get_children():
		child.remove_from_group("idling")


func _label_color(cell: Dictionary, power: int, moves: int) -> Color:
	var survives := Rules.apply_cell(power, cell, moves) >= 0
	if cell.kind in Rules.HOSTILE:
		return LABEL.win if survives else LABEL.lose
	match cell.kind:
		"potion": return LABEL.potion
		"mult": return LABEL.mult
		"mirror":
			if cell.value > power: return LABEL.win
			return LABEL.curse if cell.value < power else LABEL.hero
		"chest": return LABEL.empty if cell.get("opened", false) else LABEL.mult
	return LABEL.curse if survives else LABEL.lose


# ---------- level ----------

func load_level() -> void:
	# Opening another level starts a new visit, which shows a boss's entrance and a named
	# level's banner again
	# A tap kept for a move, or a finger still down, belongs to the level that was showing
	queued = {}
	press_pos = null
	if level_number != visit_level:
		visit_level = level_number
		boss_banner_for = -1
		show_retry = false
	var retry := show_retry
	show_retry = false
	# With Reduce motion no walk covers the change, and these faded over the next level's advice
	if is_instance_valid(crack_words):
		crack_words.visible = false
	if entrance_on:
		entrance_run += 1
		entrance_on = false
		_stop_entrance()
	# Level 0 is the test level, with every kind of enemy and pickup in it
	var data: Dictionary = levels[level_number - 1] if level_number > 0 else JSON.parse_string(FileAccess.get_file_as_string("res://data/test-level.json"))
	level_start = Rules.level_from_json(data)
	if args.get("chestitem", "") in Rules.ITEMS:
		for floors in level_start.towers:
			for cell in floors:
				if cell.kind == "chest":
					cell.item = args.chestitem
	state = _fresh_state()
	hero_at = {}
	# The best power is not part of the layout. Left in, it would have given every level a
	# new id in 2.0 and restarted every level a 1.x player was in the middle of.
	var layout := data.duplicate()
	layout.erase("best")
	layout.erase("best_order")
	# Nor are a named level's name and advice line, so level 60, which only got its name in
	# 2.0, keeps its id and a player in the middle of it keeps their place
	if layout.has("name"):
		layout.erase("name")
		layout.erase("hint")
	level_id = JSON.stringify(layout).hash()
	level_best = int(data.get("best", -1)) if level_number > 0 else -1
	last_win = {}
	if level_number > 0 and not replaying:
		climb_highest = maxi(climb_highest, level_number)
	var resumed := _resume()
	if not resumed:
		_keep_progress()
	level_hint = Rules.BOSS_HINT if Rules.is_boss_level(level_number) else str(data.get("hint", ""))
	if LIEUTENANTS.has(level_number):
		level_hint = Rules.BOSS_HINT.replace("Boss level.", LIEUTENANTS[level_number][2] + " waits at the top.")
	# A replay says what the crown asks, or that it is won
	if replaying:
		if crowned.has(level_number):
			level_hint = "Crowned. Play for fun."
		else:
			level_hint = "Crown: win with %s, and no Bomb or Wave." % Rules.format_power(level_best)
	_say_opening()
	_show_powers()
	hud_level_word.text = "Replay" if replaying else "Level"
	hud_level.text = str(level_number) if level_number > 0 else "Test"
	_play_music(level_number)
	hud_hearts.queue_redraw()
	var entrance := _is_show() and boss_banner_for != level_number
	_setup_show(entrance)
	_show_level()
	if entrance:
		_boss_entrance()
	else:
		_boss_banner()
	# Back after a death, the boss has a word for the hero
	if retry and _is_show():
		get_tree().create_timer(0.5, true, false, true).timeout.connect(func():
			if _is_show() and not state.won and not state.dead and not entrance_on:
				_boss_line(BOSS_LINES[level_number].retry))
	# A Hint paid for before the game closed still shows
	if resumed and progress.get("hint", false):
		var move := Rules.next_move(state)
		if not move.is_empty():
			_place_hint(move)
	if resumed:
		_warn_if_lost()
	# The game closed on the out-of-hearts card, or before it showed
	if hearts <= 0 and not card.visible:
		if replaying:
			_replay_out_of_hearts()
		else:
			_out_of_hearts()


## The level as it is at its start. A chest opens once: taken on an earlier try, or earlier
## on this one before a Rewind, it stands open and empty.
func _fresh_state() -> Dictionary:
	var which := []
	for key in opened_chests:
		var parts: PackedStringArray = key.split(":")
		if int(parts[0]) == level_number:
			which.append(int(parts[1]))
	return Rules.create_state(Rules.open_chests(level_start, which) if not which.is_empty() else level_start)


## Builds the towers, rooms, enemies and labels from `state`: the whole level at its start,
## or what is left of it after a Rewind. A room already cleared stands empty, a fork taken
## keeps its gate shut, and a chest taken stands open.
func _show_level() -> void:
	for child in level_root.get_children():
		child.queue_free()
	for label in label_layer.get_children():
		if label != hero_label:
			label.queue_free()
	rooms.clear()
	towers.clear()
	hint_marker = null
	var level: Dictionary = state.level
	_load_baked()

	# The hero's own tower: as tall as the first tower (A), one room (B), or none (C)
	if start != "C":
		towers[-1] = _build_tower(-1, level.towers[0].size() if start == "A" else 1)
	_build_ground(_tower_x(-1) - 20.0, _tower_x(level.towers.size() - 1) + 20.0)
	var values := []
	for floors in level.towers:
		for floor in floors:
			for o in Rules.options_of(floor):
				if o.kind == "enemy":
					values.append(o.value)
	values.sort()
	for t in level.towers.size():
		var floors: Array = level.towers[t]
		var tower := _build_tower(t, floors.size())
		towers[t] = tower
		var tower_rooms := []
		for f in floors.size():
			var anchor := Vector3(_tower_x(t), tower.floors[f].feet, _tower_z(t) + 0.2)
			var fork: bool = floors[f].kind == "fork"
			var options := []
			var done: bool = state.cleared[t][f]
			var gates: Array = tower.floors[f].get("gates", [])
			if done and floors[f].kind != "chest":
				if fork:
					gates[1 - int(state.doors.get("%d,%d" % [t, f], 0))].visible = true
				tower_rooms.append({ "t": t, "f": f, "anchor": anchor, "options": options, "fork": fork, "rect": tower.floors[f].rect, "gates": gates })
				continue
			var cells := Rules.options_of(floors[f])
			for i in cells.size():
				var cell: Dictionary = cells[i]
				if done:
					cell = cell.duplicate()
					cell.opened = true
				var tier := 0.0 if values.size() < 2 else float(values.find(cell.get("value", 0))) / (values.size() - 1)
				var node := _thing(cell, tier, FORK_SCALE if fork else 1.0)
				var side := -1.0 if i == 0 else 1.0
				var alcove: float = side * baked.alcove
				var x: float = anchor.x + (alcove + side * FORK_OUT if fork else (BRUTE_X if cell.kind == "grower" else ENEMY_X))
				var lift: float = node.get_meta("float", 0.0)
				node.position = Vector3(x, anchor.y + lift, anchor.z + i * 0.01)
				node.set_meta("base_y", node.position.y)
				# In the left alcove it turns to face the pillar, like its twin on the right
				if fork and i == 0 and node is SpriteBase3D:
					node.flip_h = true
				if cell.kind == "boss":
					_set_boss(node, tower.floors[f])
				tower.group.add_child(node)
				var label := _label(1.15 if cell.kind == "boss" else (0.84 if fork else 1.0))
				label.set_meta("room", Vector2i(t, f))
				if fork:
					label.set_meta("fork", true)
				var height: float = node.get_meta("height") * node.scale.y
				# A floating pickup's number stands no higher than a goblin's. The flaming
				# skull floats and is tall, so its number sat on the ceiling, higher than the
				# rest (Tuan, 2026-10-02).
				if PICKUPS.has(cell.kind):
					height = minf(lift + height, PICKUP_LABEL_TOP) - lift
				# A fork's numbers sit over their alcoves. A room's number sits right of the
				# middle, clear of the hero's when he walks in.
				var label_x: float = anchor.x + alcove if fork else x + 0.3
				var label_y: float = anchor.y + lift + height + 0.3
				# A number stays inside its own room's opening. The troll's sat over the
				# opening, on the next floor's line, and read as the room above's (QA
				# 2026-10-29, bug 3; 1.x did the same). A boss is on the top floor, with
				# nothing above, and keeps his number over his head.
				if cell.kind != "boss":
					label_y = minf(label_y, tower.floors[f].rect.end.y - NUMBER_H * 0.65)
				label.world = Vector3(label_x, label_y, anchor.z)
				if done:
					_empty_label(label)
				options.append({ "cell": cell, "node": node, "label": label })
			tower_rooms.append({ "t": t, "f": f, "anchor": anchor, "options": options, "fork": fork, "rect": tower.floors[f].rect, "gates": gates })
		rooms.append(tower_rooms)
	if not args.has("nograss"):
		_build_grass(_tower_x(-1) - 20.0, _tower_x(-1) - 6.0, _tower_x(level.towers.size() - 1) + 6.0)
	_build_air(_tower_x(-1) - 6.0, _tower_x(level.towers.size() - 1) + 6.0)
	for t in level.towers.size():
		_dim(t, Color.WHITE if t <= state.tower else DIM)

	hero_tower = -1
	if not hero_at.is_empty():
		# Back from a closed game, he stands in the room he was in
		var room: Dictionary = rooms[hero_at.t][hero_at.f]
		var land_x := HERO_X
		if room.fork:
			land_x = -FORK_HERO_X if int(state.doors.get("%d,%d" % [hero_at.t, hero_at.f], 0)) == 0 else FORK_HERO_X
		hero.position = room.anchor + Vector3(land_x, 0, 0.05)
		hero_tower = hero_at.t
	elif start == "C":
		# On the grass left of the first tower's front steps
		hero.position = Vector3(_tower_x(0) - 3.0, steps_bottom + 0.1, _tower_z(0) + 0.3)
	else:
		hero.position = Vector3(_tower_x(-1) + HERO_X, towers[-1].floors[0].feet, _tower_z(-1) + 0.2)
	hero.rotation = Vector3.ZERO
	hero.modulate = SPRITE_TINT.get(light, Color.WHITE)
	hero.set_meta("tint", hero.modulate)
	hero.flip_h = false
	hero.visible = true
	hero_shadow.visible = true
	_hero_idle()
	hero_label.visible = true
	_refresh_labels()
	_place_hero_label()
	card.visible = false
	_warm_up.call_deferred()
	# The level opens with its view where it will stay, and takes a tap from its first frame. Until
	# 2026-10-30 it showed the whole level for 1.0 s, with no tap taken, and then eased in for 1.3
	# to 2 s under the finger (polish QA re-check, major 1).
	_set_view("focus", true)
	busy = false


## The first fight after a page load froze the game for 0.17 to 0.27 s, in 1.1 too (QA
## 2026-10-29, bug 1): the web build readies each effect's shader, and the numbers' font
## its glyphs, the first time one draws. As the first level opens, one of each draws in
## front of the camera for a moment, too small or faint to see: the pixel burst, the
## streamed pixels, the sword cut and a floating gain.
func _warm_up() -> void:
	# --nowarm leaves it out, to time the freeze it saves
	if warmed_up or args.has("nowarm"):
		return
	warmed_up = true
	var at := Vector3(cam_now.x, cam_now.y, 2.0)
	var p := _burst(at, Color.WHITE, 2, 0.0)
	p.scale_amount_min = 0.01
	p.scale_amount_max = 0.01
	_stream(at, at, Color.WHITE, 1, 0.2, 0.001)
	var cut := Sprite3D.new()
	_flat(cut)
	cut.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cut.texture = load("res://sprites/fx/slash.png")
	cut.pixel_size = 0.0001
	cut.modulate = Color(1.5, 2.2, 3.4, 1.0)
	cut.position = at
	add_child(cut)
	var gain := _label(0.8)
	gain.text = "+0123456789KMBT"
	gain.modulate = Color(LABEL.win, 0.02)
	gain.world = Vector3(cam_now.x, cam_now.y, 0.0)
	# Connected to the nodes themselves, since a lambda that holds one prints an error if a level
	# change frees it first (polish QA 2026-10-30, minor 10)
	get_tree().create_timer(0.3).timeout.connect(cut.queue_free)
	get_tree().create_timer(0.3).timeout.connect(gain.queue_free)


## Drops the iron gate over the alcove the hero did not pick.
func _close_gate(room: Dictionary, side: int) -> void:
	# The other door shuts with the gate's sound, lower and quieter than a tower opening.
	# It was silent until 2026-10-07 (full audit AU6).
	_sfx("gate", -6.0, 0.8)
	var gate: Sprite3D = room.gates[side]
	var tint: Color = gate.modulate
	gate.visible = true
	gate.modulate = Color(tint, 0.0)
	var tween := create_tween()
	tween.tween_property(gate, "modulate:a", 1.0, _beat(0.18))
	await tween.finished
	shake = maxf(shake, 0.15)


## Fits a boss inside his room and lights him. A room's opening is 2.2 metres tall, and the
## Troll Chief (2.55) and the Dark Lord (2.52) broke out of theirs, so a boss taller than the
## opening and BOSS_HEADROOM is drawn smaller. The room is lit brighter and a warm light
## glows behind him, so a dark boss reads against it.
func _set_boss(node: Node3D, floor: Dictionary) -> void:
	var room_h: float = floor.rect.end.y - floor.feet
	var tall: float = node.get_meta("height") * node.scale.y
	if tall > room_h + BOSS_HEADROOM:
		node.scale *= (room_h + BOSS_HEADROOM) / tall
		node.set_meta("scale", node.scale)
	var room: Sprite3D = floor.room
	room.modulate *= BOSS_ROOM_LIGHT
	room.set_meta("tint", room.modulate)
	# A soft round light, brightest behind his chest and gone by its edge. The pickups' orb
	# has a hard rim, which read as a sun behind him. It stands between the room and the
	# tower's wall, so the wall hides whatever of it reaches past the opening.
	var light_tex := GradientTexture2D.new()
	light_tex.width = 64
	light_tex.height = 64
	light_tex.fill = GradientTexture2D.FILL_RADIAL
	light_tex.fill_from = Vector2(0.5, 0.5)
	light_tex.fill_to = Vector2(1.0, 0.5)
	var fall := Gradient.new()
	fall.set_color(0, Color.WHITE)
	fall.set_color(1, Color(1, 1, 1, 0))
	fall.add_point(0.45, Color(1, 1, 1, 0.55))
	light_tex.gradient = fall
	var glow := Sprite3D.new()
	_flat(glow)
	glow.texture = light_tex
	var h: float = node.get_meta("height")
	glow.pixel_size = h * 1.4 / 64.0
	glow.position = Vector3(0, h * 0.5, -0.25) / node.scale
	glow.modulate = BOSS_BACKLIGHT
	glow.set_meta("tint", BOSS_BACKLIGHT)
	glow.name = "backlight"
	node.add_child(glow)


## An open chest's label says nothing and stays hidden: the open chest's drawing is dark
## and empty inside (design/mystery-chests-v1.md). It said EMPTY until 2026-10-30.
func _empty_label(label: WorldLabel) -> void:
	label.text = ""
	label.modulate = LABEL.empty
	label.hold = false
	label.visible = false
	label.set_meta("empty", true)


## With `grow`, a brute that has grown since the last time swells into his new size with a
## flash and dust, as a move in his tower does. Without, as a level is built, he just is it.
func _refresh_labels(grow := false) -> void:
	label_digits = Rules.digits_for(state.power, Rules.compared_values(state))
	for tower_rooms in rooms:
		for room in tower_rooms:
			if state.cleared[room.t][room.f]:
				continue
			var moves := Rules.moves_in(state, room.t) if room.t == state.tower else 0
			for o in room.options:
				o.label.text = Rules.cell_label(o.cell, moves, label_digits)
				o.label.modulate = _label_color(o.cell, state.power, moves)
				# Safe and deadly must not hang on green and red alone, which about 8 men
				# in 100 cannot tell apart: a sword marks a fight he wins, a skull a room
				# that kills him
				if label_style != "plain":
					var deadly := Rules.apply_cell(state.power, o.cell, moves) < 0
					o.label.set_icon(label_icons.skull if deadly else (label_icons.sword if o.cell.kind in Rules.HOSTILE else null))
				if o.cell.kind == "grower" and o.node.is_in_group("idling"):
					# The idle motion works from this size, so he swells on his next beat
					var full: float = FORK_SCALE if room.fork else 1.0
					var size: Vector3 = Vector3.ONE * full * BRUTE_GROWTH[mini(moves, BRUTE_GROWTH.size() - 1)]
					var was: Vector3 = o.node.get_meta("scale")
					if grow and size.x > was.x + 0.001:
						_grow(o.node, was, size)
					else:
						o.node.set_meta("scale", size)
	hero_label.text = Rules.format_hero(state.power, label_digits)
	hero_label.modulate = LABEL.hero


func _place_hero_label() -> void:
	hero_label.world = hero.position + Vector3(-0.3, CHARACTER_H + 0.35, 0.3)


# ---------- camera ----------

func _set_view(name: String, snap := false) -> void:
	view = name
	look_x = null
	_frame_view()
	if snap:
		cam_now = cam_target


func _portrait() -> bool:
	var size := get_viewport().get_visible_rect().size
	return size.x / size.y <= 1.1


func _last_x() -> float:
	return _tower_x(state.level.towers.size() - 1)


## The middle of the view when it shows the first two towers, and the last two.
func _pan_range() -> Vector2:
	var first := SPACING / 2 if start != "C" else _tower_x(0) + SPACING / 2
	return Vector2(first, maxf(first, _last_x() - SPACING * 0.3))


## The screen changed size: a phone turned, or the page found its real size as it opened. Nothing
## the player did moved the view, so it takes its new place at once.
func _refit_view() -> void:
	_frame_view()
	if not busy and not state.is_empty():
		cam_now = cam_target


func _frame_view() -> void:
	if state.is_empty():
		return
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / size.y
	var count: int = state.level.towers.size()
	var width := VIEW_W
	var middle: float
	var tallest := 0.0
	if view == "all" or not _portrait():
		# The whole level, the outer towers' stairs just inside the edges
		var first := _tower_x(-1 if start != "C" else 0)
		width = maxf(VIEW_W, _last_x() - first + 6.0)
		middle = (first + _last_x()) / 2
		for t in towers:
			tallest = maxf(tallest, towers[t].top)
	else:
		var a := hero_tower
		if start == "C" and a < 0:
			a = 0
		var b := mini(a + 1, count - 1)
		middle = look_x if look_x != null else lerpf(_tower_x(a), _tower_x(b), VIEW_LEAN)
		if start == "C" and hero_tower < 0 and look_x == null:
			# The hero on the grass just inside the left edge
			middle = _tower_x(0) + 1.7
		if start == "B" and hero_tower < 0 and look_x == null:
			# The first tower near the middle, the hero's room just inside the left edge
			middle = _tower_x(0) - 2.4
		# Close up, only the rooms have to fit: a tower's crown may run under the top bar
		for t in towers:
			if absf(_tower_x(t) - middle) < SPACING:
				tallest = maxf(tallest, towers[t].floors[-1].rect.end.y + 1.0)
	# The towers stand between the top and bottom UI: the front steps at the top of the
	# bottom UI. Taller towers make the view step back until they fit under the top UI.
	var kind := "phone" if _portrait() else "wide"
	var ui_top: float = UI_TOP[kind] + safe_top / size.y
	var ui_bottom: float = UI_BOTTOM[kind] + safe_bottom / size.y
	# On a short screen the shares can be less than the bars themselves
	# A story boss's bar counts from the level's start, as the view must not move when it slides in
	var hud_end := 0.0
	if hud_top != null:
		hud_end = _bar_bottom() + BAR_ROOM if _is_show() and not state.won else _hud_bottom()
		ui_top = maxf(ui_top, (hud_end + 6.0) / size.y)
		ui_bottom = maxf(ui_bottom, (14.0 + safe_bottom + POWER_BUTTON + 6.0) / size.y)
	# Advice over the top room hid its number on a short phone, so the view stands back far enough
	# for the room to clear it (polish QA 2026-10-30)
	if tip_reserve > 0.0 and _portrait():
		ui_top = maxf(ui_top, minf((hud_end + 10.0 + tip_reserve) / size.y, 0.5))
	var free: float = 1.0 - ui_top - ui_bottom
	var height := width / aspect
	if height * free < tallest - steps_bottom:
		height = (tallest - steps_bottom) / free
		width = height * aspect
	var bottom: float = steps_bottom - height * ui_bottom
	cam_target = Vector3(middle, bottom + height / 2, width)
	if args.has("watch"):
		var p: PackedStringArray = args.watch.split(",")
		# A room that does not exist is ignored rather than stopping the game
		if p.size() >= 2 and int(p[0]) >= 0 and int(p[0]) < rooms.size() and int(p[1]) >= 0 and int(p[1]) < rooms[int(p[0])].size():
			var rect: Rect2 = rooms[int(p[0])][int(p[1])].rect
			cam_target = Vector3(rect.get_center().x, rect.get_center().y, float(p[2]) if p.size() > 2 else 4.5)


func _process(delta: float) -> void:
	clock += delta
	var k := 1.0 - exp(-delta * 3.2)
	cam_now += (cam_target - cam_now) * k
	shake = maxf(0.0, shake - delta * 1.2)
	# The shake drifts to a new random place every SHAKE_STEP seconds of game time. It jumped
	# to a new one every frame until 2026-10-29, and the white numbers and lit windows
	# blinking in and out of place went over the flash limit at a boss's final blow (full
	# audit, minor 1). In slow motion it slows with the game.
	shake_wait -= delta
	if shake_wait <= 0.0:
		shake_wait = SHAKE_STEP
		shake_to = Vector3(randf() - 0.5, randf() - 0.5, 0)
	shake_at = shake_at.lerp(shake_to, 1.0 - exp(-delta * 20.0))
	var jitter := shake_at * shake * 0.9 * (1.0 if shake_on and not reduce_motion else 0.0)
	camera.size = cam_now.z
	camera.position = Vector3(cam_now.x, cam_now.y, 50.0) + jitter
	_place_back()
	_hero_breathe()
	_tier_glow()
	# Reduce motion stills the bobbing pickups and the enemies' breathing too, as the
	# research report of 2026-10-02 asked: decorative motion should stop, not just the shake
	for node in get_tree().get_nodes_in_group("floating"):
		var bob := 0.0 if reduce_motion else sin(clock * 2.4 + node.get_meta("phase")) * 0.08
		node.position.y = node.get_meta("base_y") + bob
	for node in get_tree().get_nodes_in_group("idling"):
		if reduce_motion:
			node.scale = node.get_meta("scale")
			node.rotation.z = 0.0
			continue
		# Every enemy breathes the way the hero does: for 0.9 seconds in every 2.2 it sinks
		# by one art pixel, each on its own beat. Until 2026-10-02 each kind swelled and
		# leaned its own way, busier than the hero, and Tuan found them "not consistent".
		var sunk: bool = fmod(clock + node.get_meta("beat"), 2.2) > 1.3
		var one_pixel: float = 1.0 / float(node.get_meta("art_h", 40.0))
		node.scale = node.get_meta("scale") * Vector3(1.0, 1.0 - (one_pixel if sunk else 0.0), 1.0)
		node.rotation.z = 0.0
	for label in label_layer.get_children():
		# An opened chest's label is hidden for good, whatever shows or hides labels
		if label.has_meta("empty"):
			label.visible = false
		label.place(camera)
	_unpile_labels()
	_clear_band_edges(delta)
	_steer_balloon(delta)


## No number is cut in half by a banner (QA 2026-10-29, bug 2): a number that a band's top or
## bottom edge would cross fades out while the band shows, and comes back after it. A number
## wholly under the band is covered whole.
func _clear_band_edges(delta: float) -> void:
	var bands := []
	for band in banner_bands:
		if is_instance_valid(band) and band.get_parent().visible and band.modulate.a > 0.05:
			bands.append(Rect2(band.global_position + Vector2(0, 6), Vector2(band.size.x, band.size.y - 12)))
	for label in label_layer.get_children():
		if not label is WorldLabel:
			continue
		var cut := false
		var box: Rect2 = label.box()
		for r in bands:
			if box.intersects(r) and not r.encloses(box):
				cut = true
		var a := move_toward(label.self_modulate.a, 0.0 if cut else 1.0, delta * 8.0)
		if label.self_modulate.a != a:
			label.self_modulate.a = a
			if label.icon != null:
				label.icon.self_modulate.a = a


## A number held in from the screen's edge can land on its neighbour, such as the two
## numbers of a fork room in the half-shown tower. The neighbour steps aside. Only held
## numbers and the hero's are checked, so most frames this does little.
func _unpile_labels() -> void:
	var labels := label_layer.get_children()
	# The two numbers of a fork room step apart, half each, when long numbers with their
	# icons meet over the pillar. Level 83's "39B" and "18B" ran together, the sword over
	# the B (full audit 2026-10-29, minor 3; also 2026-10-06, A6 to A10).
	var forks := {}
	for label in labels:
		if label is WorldLabel and label.visible and label.has_meta("fork"):
			var room: Vector2i = label.get_meta("room")
			forks[room] = forks.get(room, []) + [label]
	for pair in forks.values():
		if pair.size() != 2:
			continue
		var left: WorldLabel = pair[0] if pair[0].box().get_center().x <= pair[1].box().get_center().x else pair[1]
		var right: WorldLabel = pair[1] if left == pair[0] else pair[0]
		var gap: float = left.label_settings.font_size * left.scale.x * 0.25
		var over: float = left.box().end.x + gap - right.box().position.x
		if over > 0.0:
			left.position.x -= over / 2.0
			right.position.x += over / 2.0
	for held in labels:
		if not (held is WorldLabel and held.held and held.visible):
			continue
		var box: Rect2 = held.box()
		var gap: float = held.label_settings.font_size * held.scale.x * 0.2
		for other in labels:
			if other == held or not (other is WorldLabel and other.visible):
				continue
			var o: Rect2 = other.box()
			if not box.intersects(o):
				continue
			if o.get_center().x <= box.get_center().x:
				other.position.x -= o.end.x - box.position.x + gap
			else:
				other.position.x += box.end.x - o.position.x + gap
	# The hero's number and any number it lands on step apart, half each, or all of it his
	# when the other is held in from the screen's edge and has nowhere to go. Until
	# 2026-10-05 his number never moved and ran into the next one. A gain beside it is
	# placed again after, so it keeps to his number's right.
	if not hero_label.visible:
		return
	var moved := false
	for other in labels:
		if other == hero_label or not (other is WorldLabel and other.visible) or other.beside == hero_label:
			continue
		var mine: Rect2 = hero_label.box()
		var o: Rect2 = other.box()
		if not mine.intersects(o):
			continue
		var gap: float = hero_label.label_settings.font_size * hero_label.scale.x * 0.2
		var push: float
		if o.get_center().x >= mine.get_center().x:
			push = -(mine.end.x - o.position.x + gap)
		else:
			push = o.end.x - mine.position.x + gap
		var share := 1.0 if other.held else 0.5
		hero_label.position.x += push * share
		other.position.x -= push * (1.0 - share)
		moved = true
	if moved:
		for other in labels:
			if other is WorldLabel and other.beside == hero_label:
				other.place(camera)


## The far layer covers the screen with a little to spare, and slides across that spare as
## the view pans from the first towers to the last, so it moves slower than they do. Phones
## get the upright picture, wider screens the wide one.
func _place_back() -> void:
	if baked.is_empty():
		return
	var size := get_viewport().get_visible_rect().size
	var kind := "phone" if _portrait() else "wide"
	var info: Dictionary = baked.backs[kind]
	if kind != back_kind:
		back_kind = kind
		back.texture = load("res://baked/%s/back-%s.png" % [light, kind])
		back.modulate = SKY_GRADE.get(light, Color.WHITE)
		_anchor(back, Vector2(info.size[0] / 2.0, info.feet_y))
	var view_w := camera.size
	var view_h := view_w * size.y / size.x
	var tex := back.texture.get_size()
	var ppm: float = info.ppm
	var k := maxf(view_w / (tex.x / ppm), view_h / (tex.y / ppm)) * BACK_SPARE
	back.pixel_size = k / ppm
	var spare := (tex.x / ppm * k - view_w) / 2
	var pan := _pan_range()
	var along := 0.0 if pan.y <= pan.x else clampf((camera.position.x - pan.x) / (pan.y - pan.x), 0.0, 1.0)
	# Its ground line stays under the towers' feet, unless that would leave a gap at the
	# top or bottom of the screen
	var y := -camera.position.y
	var below: float = (tex.y - info.feet_y) * back.pixel_size
	var above: float = info.feet_y * back.pixel_size
	# Its bottom edge must stay below the screen's bottom, its top edge above the screen's top
	y = minf(y, below - view_h / 2)
	y = maxf(y, view_h / 2 - above)
	back.position = Vector3(spare * (1.0 - 2.0 * along), y, -60.0)


# ---------- input ----------

## On a computer the window opens at 540 by 1170, a phone's shape, which is taller than
## many laptop screens: the power-ups ended up under the taskbar. It shrinks to 90% of the
## screen's free height, keeping the shape, and sits in the middle.
func _fit_window() -> void:
	if not OS.has_feature("pc") or OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var window := get_window()
	if window.mode != Window.MODE_WINDOWED:
		return
	var screen := DisplayServer.window_get_current_screen()
	var free := DisplayServer.screen_get_usable_rect(screen)
	var size := Vector2(window.size)
	var fit := minf(1.0, free.size.y * 0.9 / size.y)
	if fit >= 1.0:
		return
	window.size = Vector2i(size * fit)
	window.position = free.position + (free.size - window.size) / 2


## Android's back button, and Escape on a computer. Back closes whatever is open on top:
## the hero picker once a hero is chosen, then the settings card. On a card it presses the
## card's one button. With nothing open it opens the settings card, which serves as the
## pause screen. The Android core quality guidelines ask for back on every screen.
## Back closes whatever is on top. Until 2026-10-03 it reached past a story scene to the
## Level clear card under it and pressed Next level again, which played the next boss's
## scene before his fight.
func _go_back() -> void:
	if is_instance_valid(story_player):
		story_player.skip()
		return
	if is_instance_valid(title_layer):
		return
	if entrance_on:
		_skip_entrance()
		return
	for sheet in [licences_sheet, credits_sheet, privacy_sheet]:
		if sheet.visible:
			sheet.visible = false
			return
	if is_instance_valid(story_sheet):
		story_sheet.queue_free()
		story_sheet = null
		return
	if hero_picker.visible:
		if hero_kind != "":
			hero_picker.visible = false
		return
	if _map_open():
		if climb_map.walking:
			climb_map.skip_walk()
			return
		if climb_map.card.visible:
			climb_map.close_card()
		else:
			_close_map()
		return
	if looks_sheet.visible:
		looks_sheet.visible = false
		return
	if settings_sheet.visible:
		settings_sheet.visible = false
	elif card.visible:
		(card_cancel if card_cancel.visible else card_button).pressed.emit()
	else:
		settings_sheet.visible = true


## The phone locked, the app went to the background, or the window lost focus: the music
## and sounds pause until it comes back. On a phone the game comes back on the pause
## screen, so a player is not dropped mid-thought.
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_pause_audio(true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if not page_hidden:
				_pause_audio(false)
			if what == NOTIFICATION_APPLICATION_RESUMED and OS.has_feature("mobile"):
				_pause_on_return()


## A phone brings the game back on the pause screen, unless a card or the hero picker is up.
func _pause_on_return() -> void:
	if settings_sheet != null and not (hero_picker.visible or card.visible):
		settings_sheet.visible = true


## In a browser, Godot sends none of the notifications above when the tab goes to the
## background, and the sounds play on through the page's own audio. The page says when it
## is hidden, so the game listens there. The QA of 2026-10-03 found this.
func _watch_page() -> void:
	if not OS.has_feature("web"):
		return
	page_watch = JavaScriptBridge.create_callback(_on_page_shown_or_hidden)
	JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", page_watch)


func _on_page_shown_or_hidden(_args: Array) -> void:
	var hidden: bool = JavaScriptBridge.eval("document.hidden", true)
	if hidden == page_hidden:
		return
	page_hidden = hidden
	_pause_audio(hidden)
	# "mobile" is false in a phone's browser, so the phone is asked for by name
	if not hidden and (OS.has_feature("web_android") or OS.has_feature("web_ios")):
		_pause_on_return()


func _pause_audio(on: bool) -> void:
	if music != null:
		music.stream_paused = on
	for player in sound_players:
		player.stream_paused = on


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		return
	# Any tap on the world skips a boss's entrance, and goes no further
	if entrance_on and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_skip_entrance()
		press_pos = null
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_pos = event.position
			var origin := camera.project_ray_origin(event.position)
			press_world = Vector2(origin.x, origin.y)
			dragged = false
			swipe_run = 0.0
		elif press_pos != null:
			if not dragged:
				_tap(press_world)
			press_pos = null
	elif event is InputEventMouseMotion and press_pos != null:
		# A swipe has to go more sideways than up or down, so a thumb slipping up a room
		# is still a tap
		var moved: Vector2 = event.position - press_pos
		if absf(moved.x) > SWIPE_PX and absf(moved.x) > absf(moved.y):
			dragged = true
		if dragged and _portrait() and view == "focus":
			var size := get_viewport().get_visible_rect().size
			var from: float = look_x if look_x != null else cam_target.x
			var pan := _pan_range()
			look_x = clampf(from - event.relative.x * camera.size / size.x, pan.x, pan.y)
			_frame_view()
			swipe_run += absf(event.relative.x)
			# The tip is learnt after a real look across, not a first twitch
			if not swiped and swipe_run > 80.0:
				swiped = true
				_save()
				if hint_text.text == SWIPE_TIP:
					_say("")


## A tap on the world, at the place `p` that was under the finger when it pressed.
func _tap(p: Vector2) -> void:
	# While a move into a room plays, a tap picks the room to play next. Anything else that
	# keeps the game busy, a blast or a card, takes no tap, and neither does a press that was
	# still down when a card came.
	if (busy and not moving) or state.is_empty() or card.visible:
		return
	for tower_rooms in rooms:
		for room in tower_rooms:
			if room.rect.has_point(p):
				# A room in a tower that is not open yet says why it did nothing
				if room.t > state.tower and not (state.dead or state.won):
					_sfx("refuse")
					_say("Clear this tower first. Then the next one opens.")
					return
				var side := 0
				if room.fork and p.x > room.anchor.x:
					side = 1
				if moving:
					_queue(room, side)
				else:
					play(room.t, room.f, side)
				return
	if look_x != null:
		_set_view("focus")


# ---------- moves ----------

## Tap-ahead (design/overhaul-plan-v1.md, 2B): a room tapped while a move plays is the next
## move. Its number swells once to say so, and a later tap takes its place. The fork door is
## the one tapped, as always, so nothing is chosen for the player. A room that is no longer
## open when the move ends, such as the one just taken, is dropped, and so is the tap if the
## move ends in a death or a win.
func _queue(room: Dictionary, side: int) -> void:
	if not Rules.is_open(state, room.t, room.f) or room.options.is_empty():
		return
	queued = { "t": room.t, "f": room.f, "side": side }
	_sfx("click")
	var label: WorldLabel = room.options[mini(side, room.options.size() - 1)].label
	if is_instance_valid(label) and not reduce_motion:
		var pop := label.create_tween()
		pop.tween_property(label, "zoom", 1.3, 0.08)
		pop.tween_property(label, "zoom", 1.0, 0.14)


func play(t: int, f: int, side := 0) -> void:
	if busy or not Rules.is_open(state, t, f):
		return
	busy = true
	moving = true
	queued = {}
	_clear_hint()
	# A teaching level's rule stays up until the first move, then goes
	if level_number <= TEACHING_LEVELS and level_hint != "" and hint_text.text == level_hint:
		_say("")
	hero_at = { "t": t, "f": f }
	var room: Dictionary = rooms[t][f]
	var option: Dictionary = room.options[mini(side, room.options.size() - 1)]
	# A close fight, against 70 percent of the hero or more, gets the finisher
	var close := false
	if option.cell.kind in ["enemy", "grower", "sorcerer"]:
		var foe: int = Rules.grown_value(option.cell, Rules.moves_in(state, t)) if option.cell.kind == "grower" else int(option.cell.value)
		close = foe >= state.power * FINISHER_SHARE
	var result := Rules.enter(state, t, f, side)
	if result.died:
		_lose_heart()
	look_x = null
	# The view moves to a new tower anyway, so it takes the advice's room as it is now. Inside a
	# tower it stays, so no room slides from under a finger when the advice goes.
	if t != hero_tower:
		tip_reserve = _advice_height(hint_text.text) if tip_up else 0.0
	hero_tower = t
	_set_view("focus")
	# In a fork room he lands in front of the pillar and turns to the alcove he picked
	var land_x := HERO_X if not room.fork else (-FORK_HERO_X if side == 0 else FORK_HERO_X)
	if option.cell.kind in Rules.HOSTILE:
		land_x = _fork_fight_x(room, option.node, side) if room.fork else _fight_x(room, option.node)
		# Once he has chosen, the enemy's number has said what it had to: it fades as he
		# lands, so his own number has the room. In every fight the two ran together and
		# the sword covered his last digit, "450✓3000" (QA, 2026-10-03).
		var fade: Tween = option.label.create_tween()
		fade.tween_property(option.label, "modulate:a", 0.0, _beat(0.18)).set_delay(_beat(0.36))
	await _jump_to(room.anchor + Vector3(land_x, 0, 0.05), (side == 0) if room.fork else null)
	if room.fork:
		_hero_face(side == 0)
		_close_gate(room, 1 - side)
		var other: Dictionary = room.options[1 - side]
		_vanish(other.node, other.label)
	var cell: Dictionary = option.cell
	var target: Node3D = option.node
	if cell.kind in Rules.HOSTILE:
		if cell.kind == "boss" and not result.died and not reduce_motion:
			# The view closes in on the two of them before the last blow
			var mid: Vector2 = room.rect.get_center()
			cam_target = Vector3(mid.x, mid.y + 0.25, VIEW_W * 0.55)
			await _wait(_beat(0.55))
			# A story boss's show pushes in 12 percent more over a quarter second
			if _is_show():
				_cam_move(Vector3(cam_target.x, cam_target.y, cam_target.z * BLOW_PUSH), 0.25)
				await _wait(0.25)
		elif close and not result.died and not reduce_motion:
			# The view leans in a little on the two of them
			var mid := (hero.position + target.position) / 2.0
			cam_target = Vector3(lerpf(cam_target.x, mid.x, 0.35), lerpf(cam_target.y, mid.y + CHARACTER_H * 0.5, 0.35), cam_target.z * FINISHER_PUSH)
		await _lunge(target.position)
		if result.died:
			_end_move()
			await _hero_dies(target)
			return
		if cell.kind == "boss":
			await _boss_falls(target, option.label)
		else:
			_sparks(option.label.world, result.after + result.drained - result.before, result.before)
			if close:
				await _finisher(target)
			else:
				_sfx("hit")
				_hit(target, Color("fff2c0"))
				await _hit_stop(0.09)
			_falls(target, option.label)
		_rest_later()
	elif result.died:
		_burst(target.position + Vector3(0, 0.4, 0.3), BURST.get(cell.kind, Color.WHITE), 20)
		_vanish(target, option.label)
		_end_move()
		await _hero_dies(null)
		return
	elif cell.kind == "chest":
		var hold := _open_chest(option, result.item, _chest_key(t, f), true)
		if hold > 0.0:
			chest_land = Time.get_ticks_msec()
			chest_free_at = chest_land + int(hold * 1000.0)
	else:
		_sfx(PICKUP_SOUND.get(cell.kind, "potion"))
		_burst(target.position + Vector3(0, 0.3, 0.3), BURST.get(cell.kind, Color.WHITE), 22)
		_vanish(target, option.label)
	var gained: int = result.after + result.drained - result.before
	# A curse or a halving hurts: he flinches until the numbers have counted down
	var hurt: bool = gained < 0 or result.drained > 0
	if hurt:
		hero_acting = true
		_hero_frame("hurt")
	if gained != 0:
		var text := ("+" if gained > 0 else "−") + Rules.format_power(absi(gained))
		_float_by_hero(text, LABEL.win if gained > 0 else LABEL.curse)
	_bar_follow(result.after + result.drained)
	await _count_up(result.before, result.after + result.drained)
	_pass_tier(result.before, result.after + result.drained)
	if result.drained > 0:
		_sfx("steal")
		_steal(t)
		_float_by_hero("−" + Rules.format_power(result.drained), LABEL.curse)
		_bar_follow(result.after)
		await _count_up(result.after + result.drained, result.after)
	_refresh_labels(true)
	if _is_show() and not result.won:
		_boss_move_line(t, result.tower_cleared)
	# A brute still standing in this tower has grown
	if not result.tower_cleared and _brute_left(t):
		_sfx("grow")
	if hurt:
		await _wait(_beat(0.15))
		_hero_idle()
	_hero_face(false)
	# A chest's opening holds the move until its prize has locked in and been seen, 0.55 s
	# after landing (0.75 s for a Wave). A room tapped meanwhile plays then.
	if chest_free_at > 0:
		while Time.get_ticks_msec() < chest_free_at:
			await get_tree().process_frame
		chest_free_at = 0
		_chest_beat("free", chest_land)
	if result.won:
		_end_move()
		await _win()
		return
	if result.tower_cleared:
		_sfx("gate")
		_open_tower(state.tower)
	_keep_progress()
	busy = false
	var next := _end_move()
	_warn_if_lost()
	if not next.is_empty() and Rules.is_open(state, next.t, next.f) and not card.visible:
		play(next.t, next.f, next.side)


## The move into a room is over: returns the room tapped meanwhile, if any, and forgets it.
## A death or a win drops it unplayed.
func _end_move() -> Dictionary:
	moving = false
	var next := queued
	queued = {}
	return next


## Whether a brute still stands in tower t.
func _brute_left(t: int) -> bool:
	var floors: Array = state.level.towers[t]
	for f in floors.size():
		if not state.cleared[t][f] and Rules.options_of(floors[f]).any(func(o): return o.kind == "grower"):
			return true
	return false


## Where across the room the hero stands to fight `enemy`, from the room's middle: just clear
## of the enemy's drawn width, give or take STAND_OFF, and never further left than his back
## to the room's left wall. The troll and the bosses are too wide for a 3.2-metre room to keep
## them apart entirely, so against them he stands as far back as the room lets him.
func _fight_x(room: Dictionary, enemy: Node3D) -> float:
	if not enemy is Sprite3D:
		return HERO_X
	var info: Dictionary = char_info[_hero_base()]
	var px := CHARACTER_H / float(char_info["hero"].body_h)
	var cx: float = info.get("cx", info.size[0] / 2.0)
	var back: float = (cx - info.pad) * px
	var front: float = (info.size[0] - info.pad - cx) * px
	var size: Vector3 = enemy.get_meta("scale", enemy.scale)
	var half: float = (enemy.texture.get_width() - 2.0) * enemy.pixel_size * absf(size.x) / 2.0
	var x: float = enemy.position.x - half + STAND_OFF - front
	x = maxf(x, room.rect.position.x + back - 0.15)
	return minf(x - room.anchor.x, HERO_X)


## In a fork room he faces the alcove he picked, from in front of the pillar. Landing at
## FORK_HERO_X put him on top of the enemy for every fight (full audit 2026-10-06, A1), so
## he stops STAND_OFF short of its near edge, going no further than the pillar's middle.
func _fork_fight_x(room: Dictionary, enemy: Node3D, side: int) -> float:
	var x := -FORK_HERO_X if side == 0 else FORK_HERO_X
	if not enemy is Sprite3D:
		return x
	var info: Dictionary = char_info[_hero_base()]
	var px := CHARACTER_H / float(char_info["hero"].body_h)
	var cx: float = info.get("cx", info.size[0] / 2.0)
	# Facing the enemy, the front of his body is on its side
	var front: float = (info.size[0] - info.pad - cx) * px
	var size: Vector3 = enemy.get_meta("scale", enemy.scale)
	var half: float = (enemy.texture.get_width() - 2.0) * enemy.pixel_size * absf(size.x) / 2.0
	var ex: float = enemy.position.x - room.anchor.x
	if side == 0:
		return clampf(ex + half - STAND_OFF + front, x, 0.0)
	return clampf(ex - half + STAND_OFF - front, 0.0, x)


## A brute grows: he swells into his new size past it and back, flashes, and dust kicks up
## at his feet. With Reduce motion he takes the new size at once and only flashes.
func _grow(node: Node3D, from: Vector3, to: Vector3) -> void:
	var tint: Color = node.get_meta("tint", Color.WHITE)
	node.modulate = Color(2.6, 2.5, 2.2)
	var flash := node.create_tween()
	flash.tween_property(node, "modulate", tint, 0.35).set_delay(0.06)
	if reduce_motion:
		node.set_meta("scale", to)
		return
	var tween := node.create_tween()
	tween.tween_method(func(e: float): node.set_meta("scale", from.lerp(to, e)), 0.0, 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var half: float = node.texture.get_width() * node.pixel_size * to.x / 2.0 if node is Sprite3D else 0.6
	for side in [-1.0, 1.0]:
		_burst(node.position + Vector3(side * half * 0.7, 0.05, 0.3), Color("d8c8a8"), 8, 0.7)
	shake = maxf(shake, 0.12)


## A sorcerer's theft: purple pixels stream from the hero to every sorcerer standing in his
## tower, and each one flashes purple and swells for a beat as they reach him. Until
## 2026-10-05 only a number by the hero showed it, and the sorcerer never moved. With
## Reduce motion the pixels stay home and he only flashes.
func _steal(t: int) -> void:
	var from := hero.position + Vector3(0, CHARACTER_H * 0.55, 0.3)
	for room in rooms[t]:
		if state.cleared[t][room.f]:
			continue
		for o in room.options:
			if o.cell.kind != "sorcerer" or not is_instance_valid(o.node):
				continue
			var node: Node3D = o.node
			var to: Vector3 = node.position + Vector3(0, node.get_meta("height") * node.scale.y * 0.6, 0.3)
			# He flashes as the first pixels reach him, before the hero's next move can start
			var arrive := 0.0
			if not reduce_motion:
				_stream(from, to, LABEL.curse, 18, _beat(0.4))
				arrive = _beat(0.24)
			var tint: Color = node.get_meta("tint", Color.WHITE)
			var size: Vector3 = node.get_meta("scale", node.scale)
			var flash := node.create_tween()
			flash.tween_interval(arrive)
			flash.tween_property(node, "modulate", Color(2.4, 1.5, 3.0), _beat(0.05))
			flash.tween_interval(_beat(0.08))
			flash.tween_property(node, "modulate", tint, _beat(0.35))
			if not reduce_motion:
				var pop := node.create_tween()
				pop.tween_interval(arrive)
				pop.tween_method(func(e: float): node.set_meta("scale", size * (1.0 + 0.12 * sin(e * PI))), 0.0, 1.0, _beat(0.3))


## Chunky square pixels that fly from one point to another in a loose arc, one after
## another, and shrink away as they arrive.
func _stream(from: Vector3, to: Vector3, color: Color, amount: int, seconds: float, size := 0.14) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	mesh.material = m
	for i in amount:
		var bit := MeshInstance3D.new()
		bit.mesh = mesh
		bit.position = from
		add_child(bit)
		var lift := randf_range(0.3, 0.9)
		var wobble := Vector3(randf_range(-0.25, 0.25), randf_range(-0.2, 0.2), 0)
		var tween := bit.create_tween()
		tween.tween_interval(i * seconds * 0.4 / amount)
		tween.tween_method(func(e: float):
			bit.position = from.lerp(to, e) + Vector3(0, sin(e * PI) * lift, 0) + wobble * sin(e * PI)
			bit.scale = Vector3.ONE * lerpf(1.2, 0.4, e), 0.0, 1.0, seconds * 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tween.tween_callback(bit.queue_free)


## He crouches, springs up in an arc, and lands in a crouch before standing up again.
## `land_left`, when given, is the way he faces from the moment he lands: a fork room's
## pick, so he does not land facing the other alcove and then turn.
func _jump_to(to: Vector3, land_left: Variant = null) -> void:
	var from := hero.position
	hero_acting = true
	_hero_face(to.x < from.x)
	_hero_frame("crouch")
	_sfx("jump")
	await _wait(_beat(0.1))
	_hero_frame("air")
	hero_shadow.visible = false
	var tween := create_tween()
	tween.tween_method(func(e: float):
		var p := from.lerp(to, e)
		p.y += sin(e * PI) * (1.4 + absf(to.y - from.y) * 0.25)
		hero.position = p
		_place_hero_label(), 0.0, 1.0, _beat(0.45)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	if land_left != null:
		hero.flip_h = land_left
	_hero_frame("land")
	_sfx("land")
	hero_shadow.visible = true
	_burst(to + Vector3(0, 0.05, 0.3), Color("d8c8a8"), 8, 1.2)
	await _wait(_beat(0.12))
	_hero_face(land_left if land_left != null else false)
	_hero_idle()


## The hero raises his sword only to fight: he winds up, lunges, and the blow lands at the
## end of the lunge. _rest_later lowers the sword again.
func _lunge(at: Vector3) -> void:
	hero_acting = true
	_hero_frame("windup")
	await _wait(_beat(0.12))
	_hero_frame("lunge")
	_sfx("swing")
	var from := hero.position
	var facing := 1.0 if at.x >= from.x else -1.0
	var toward := from.lerp(Vector3(at.x - facing * 1.0, from.y, from.z), 0.6)
	var tween := create_tween()
	tween.tween_property(hero, "position", toward, _beat(0.09)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hero, "position", from, _beat(0.14)).set_delay(_beat(0.05))
	await _wait(_beat(0.06))
	_slash(toward, facing)
	await _wait(_beat(0.03))
	shake = 0.35


## A blue crescent that sweeps down through the enemy with the sword, glowing and fading
## in about a quarter of a second, the way action games draw a sword cut. It is drawn in
## chunky pixels, like the squares an enemy breaks into: art/tools/pixel_effects.py.
func _slash(from: Vector3, facing: float, tilt := 0.0) -> void:
	var s := Sprite3D.new()
	_flat(s)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.texture = _slash_texture()
	s.pixel_size = CHARACTER_H * 1.6 / s.texture.get_width()
	s.flip_h = facing < 0
	s.position = from + Vector3(facing * 0.8, CHARACTER_H * 0.5, 0.6)
	# Above 1.2 the screen's glow picks it up. The player's slash colour, 3B.
	s.modulate = SLASH_LIGHT.get(slash_colour, SLASH_LIGHT.blue)
	# A tilted stroke is the same cut turned, so two of them cross in an X
	s.rotation.z = (0.45 + tilt) * facing
	s.scale = Vector3.ONE * 0.8
	add_child(s)
	var tween := create_tween()
	tween.tween_property(s, "rotation:z", (-0.35 + tilt) * facing, _beat(0.26)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(s, "scale", Vector3.ONE * 1.15, _beat(0.26)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(s, "modulate:a", 0.0, _beat(0.18)).set_delay(_beat(0.1))
	tween.tween_callback(s.queue_free)


## After the blow he follows through, then lowers his sword. If the next move has already
## started, it owns his frames and this leaves them alone.
func _rest_later() -> void:
	await _wait(_beat(0.1))
	if hero_frame != "lunge":
		return
	_hero_frame("follow")
	await _wait(_beat(0.25))
	if hero_frame != "follow":
		return
	_hero_face(false)
	_hero_idle()


func _hit(target: Node3D, color: Color) -> void:
	_still(target)
	_buzz(15)
	# A gang of goblins flashes together
	var flash: Array = [target] if target is SpriteBase3D else target.find_children("*", "SpriteBase3D", true, false)
	for node in flash:
		node.modulate = Color(6, 6, 6)
	_burst(target.position + Vector3(0, target.get_meta("height") * 0.5, 0.3), color, 26, 1.4)


## A short freeze on impact, the way fighting games sell a hit.
func _hit_stop(seconds: float) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(_beat(seconds), true, false, true).timeout
	Engine.time_scale = 1.0


## The beaten enemy's number breaks into green pixel sparks that fly into the hero's number,
## which swells as they land (2A). More sparks for a bigger gain, 8 to 24. They are a third
## bigger than the theft's and land over 0.22 to 0.37 seconds, as the number counts up;
## smaller and quicker, they could not be seen on a phone. Reduce motion keeps them home, as
## it does the sorcerer's theft.
func _sparks(from: Vector3, gained: int, before: int) -> void:
	if reduce_motion or gained <= 0:
		return
	var amount := clampi(8 + int(16.0 * gained / maxf(float(before), 1.0)), 8, 24)
	_stream(from + Vector3(0, 0, 0.3), hero_label.world + Vector3(0, 0, 0.3), LABEL.win, amount, _beat(0.55), 0.2)


## A close fight's heavier blow: a lower, louder hit, a second cut across the first, more
## pixels and a harder shake, then a quarter of a second at a third of the speed while the
## enemy falls. The view the fight leaned in to comes back after. With Reduce motion it is
## the usual hit with the heavier sound. It adds no flash over the screen, so the limit of
## three a second is not touched.
func _finisher(target: Node3D) -> void:
	_sfx("hit", 2.0, 0.78)
	_hit(target, Color("ffe08a"))
	if reduce_motion:
		await _hit_stop(0.09)
		return
	var facing := 1.0 if target.position.x >= hero.position.x else -1.0
	_slash(hero.position + Vector3(facing * 0.55, 0.45, 0), facing, 1.25)
	_burst(target.position + Vector3(0, target.get_meta("height") * 0.5, 0.3), GOLD, 18, 1.6)
	shake = maxf(shake, 0.55)
	await _hit_stop(0.12)
	var slow := FINISHER_SLOW * (FAST_PACE if fast_on else 1.0)
	_slow_motion(slow, FINISHER_SPEED)
	get_tree().create_timer(slow, true, false, true).timeout.connect(func():
		if view == "focus":
			_frame_view())


## Which of TIERS a power has passed: 0 for none, up to 4.
func _tier_of(power: int) -> int:
	var tier := 0
	for i in TIERS.size():
		if power >= TIERS[i][0]:
			tier = i + 1
	return tier


## A move took the hero from `before` to `after`. The first time on this climb his number
## passes a tier, "Power: 1M!" shows. A 1.x player moved on at level 60, already past 1M,
## first sees it at 1B, since only a passing counts.
func _pass_tier(before: int, after: int) -> void:
	var tier := _tier_of(after)
	if level_number <= 0 or replaying or tier <= _tier_of(before) or tier <= climb_tier:
		return
	climb_tier = tier
	_sfx("gem", 0.0, 1.25)
	_banner("", GOLD, "Power: %s!" % TIERS[tier - 1][1], 0.9, true)


## The glow behind the hero for the tier his power is in, faint and slow to breathe; still
## with Reduce motion. Called every frame, it only redraws when the tier changes.
func _tier_glow() -> void:
	if hero == null or state.is_empty():
		return
	var tier := _tier_of(int(state.power))
	if tier_glow == null:
		tier_glow = _orb(Color.WHITE)
		tier_glow.pixel_size = CHARACTER_H * 1.7 / 128.0
		# Just behind him, as his shadow is: further back it fell behind the room's wall
		tier_glow.position = Vector3(0, CHARACTER_H * 0.5, -0.02)
		hero.add_child(tier_glow)
	if tier != glow_tier:
		glow_tier = tier
		tier_glow.visible = tier > 0
		if tier > 0:
			tier_glow.modulate = Color(TIERS[tier - 1][2], TIER_GLOW_A)
	if tier > 0:
		var breathe := 1.0 if reduce_motion else 0.85 + 0.15 * sin(clock * 2.4)
		tier_glow.modulate.a = TIER_GLOW_A * breathe * (1.0 if hero_label.visible else 0.0)


## A beaten enemy goes down its own way, in under half a second and without holding up the
## next move. The slime splats flat, the skeleton drops into a heap of bones, the sorcerer
## twists away upward, the troll buckles and sinks back, and the goblins are knocked
## flying one after another.
func _falls(target: Node3D, label: WorldLabel) -> void:
	label.queue_free()
	_still(target)
	var away := 1.0 if target.position.x >= hero.position.x else -1.0
	var bodies: Array = [target] if target is SpriteBase3D else target.get_children().filter(func(c): return c.visible)
	var middle: Vector3 = target.position + Vector3(0, target.get_meta("height") * 0.5, 0.3)
	var last: Tween
	for i in bodies.size():
		var body: Node3D = bodies[i]
		for child in body.get_children():
			child.visible = false
		var tint: Color = body.get_meta("tint", Color.WHITE)
		var size: Vector3 = body.scale
		var from: Vector3 = body.position
		if i == 0:
			# A level 2 sound, under the sword's hit. Tuan, 2026-10-02: "there's no hierarchy
			# to the sound effects". Each cry is a little higher or lower, so the 12 cries of
			# a Shockwave do not sound like one cry played 12 times.
			_sfx(FALL_SOUND.get(body.get_meta("kind", ""), "goblin"), 0.0, randf_range(0.92, 1.08))
		var tween := create_tween().set_parallel()
		last = tween
		# Out of the white flash of the hit, back to its own colours
		tween.tween_property(body, "modulate", tint, _beat(0.08))
		# The chapter casts fall the way one of the first cast does, in their own colours
		var kind: String = body.get_meta("kind", "")
		var own: Variant = FALL_BURST.get(kind)
		match FALL_STYLE.get(kind, kind):
			"skeleton":
				tween.tween_property(body, "scale", Vector3(size.x * 1.25, size.y * 0.14, 1), _beat(0.32)).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate:a", 0.0, _beat(0.14)).set_delay(_beat(0.3))
				_burst(middle, own if own != null else Color("e8dcc0"), 16, 0.9)
			"slime":
				tween.tween_property(body, "scale", Vector3(size.x * 1.7, size.y * 0.12, 1), _beat(0.2)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate:a", 0.0, _beat(0.16)).set_delay(_beat(0.22))
				_burst(middle, Color("5aa9ff"), 18, 1.0)
			"wisp":
				tween.tween_property(body, "scale", size * 1.8, _beat(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate", Color(tint.r * 2.0, tint.g * 2.6, tint.b * 3.2, 0.0), _beat(0.26)).set_delay(_beat(0.08))
				if own != null:
					_burst(middle, own, 16, 0.9)
			"sorcerer":
				tween.tween_property(body, "scale", Vector3(0.0, size.y * 1.25, 1), _beat(0.34)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "position:y", from.y + 0.5, _beat(0.34)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "modulate:a", 0.0, _beat(0.14)).set_delay(_beat(0.22))
				_burst(middle, own if own != null else BURST.curse, 16, 0.9)
			"darkknight", "troll":
				# The berserker's colour is the troll's dust, which follows below
				if own != null and kind != "berserker":
					_burst(middle, own, 18, 1.0)
				tween.tween_property(body, "rotation:z", -away * 0.45, _beat(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "scale:y", size.y * 0.55, _beat(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "position:x", from.x + away * 0.15, _beat(0.3))
				tween.tween_callback(func():
					shake = maxf(shake, 0.25)
					_burst(from + Vector3(away * 0.3, 0.05, 0.3), Color("d8c8a8"), 10, 1.0)).set_delay(_beat(0.3))
				tween.tween_property(body, "modulate:a", 0.0, _beat(0.14)).set_delay(_beat(0.34))
			_:
				# Knocked off its feet, it spins away in an arc, each goblin a beat after the last
				if own != null and i == 0:
					_burst(middle, own, 14, 0.9)
				var wait := i * _beat(0.05)
				var reach := away * (0.25 + 0.1 * i)
				tween.tween_method(func(e: float):
					body.position = from + Vector3(reach * e, sin(e * PI) * 0.6, 0), 0.0, 1.0, _beat(0.36)).set_delay(wait)
				tween.tween_property(body, "rotation:z", -away * 1.6, _beat(0.36)).set_delay(wait)
				tween.tween_property(body, "modulate:a", 0.0, _beat(0.14)).set_delay(wait + _beat(0.24))
	last.chain().tween_callback(target.queue_free)


func _vanish(node: Node3D, label: WorldLabel) -> void:
	label.queue_free()
	_still(node)
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector3(node.scale.x * 1.3, 0.2, 1), _beat(0.16)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


func _count_up(from: int, to: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float): hero_label.text = Rules.format_hero(int(v), label_digits), float(from), float(to), _beat(0.32))
	if not reduce_motion:
		tween.parallel().tween_property(hero_label, "zoom", 1.25, _beat(0.1))
		tween.tween_property(hero_label, "zoom", 1.0, _beat(0.15))
	await tween.finished
	hero_label.text = Rules.format_hero(to, label_digits)


func _float_text(text: String, color: Color, from: Vector3, rise := 1.4, beside: WorldLabel = null) -> void:
	var l := _label(0.8)
	l.text = text
	l.modulate = color
	l.world = from
	l.beside = beside
	# Bound to the label, so a Rewind that frees it mid-rise stops the tween too. Bound to
	# the game, it wrote to the freed label 11 times a Rewind (full audit 2026-10-06, A11).
	var tween := l.create_tween()
	if beside != null:
		# It rises from wherever the number it stands beside is, so a gain stays with the
		# hero's number when he jumps on. It stayed behind in the room he left until 2026-10-05.
		var offset := from - beside.world
		tween.tween_method(func(e: float): l.world = beside.world + offset + Vector3(0, rise * e, 0), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(l, "world:y", from.y + rise, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tween.tween_callback(l.queue_free)


## A gain or a loss pops up just right of the hero's number, however wide it is, and rises
## a little, so both can be read. It popped up on top of the number until 2026-10-02.
func _float_by_hero(text: String, color: Color) -> void:
	_float_text(text, color, hero_label.world, 0.7, hero_label)


func _open_tower(t: int) -> void:
	_dim(t, Color.WHITE, 0.4)


## Chunky square pixels that fly out and fall.
func _burst(at: Vector3, color: Color, amount: int, speed := 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.12
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	mesh.material = m
	p.mesh = mesh
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.8
	p.direction = Vector3(0, 1, 0.3)
	p.spread = 70.0
	p.initial_velocity_min = 2.4 * speed
	p.initial_velocity_max = 5.6 * speed
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	var fade := Curve.new()
	fade.add_point(Vector2(0, 1))
	fade.add_point(Vector2(1, 0))
	p.scale_amount_curve = fade
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	return p


func _hero_dies(killer) -> void:
	# The boss says his retry line when the level opens again
	show_retry = _is_show()
	shake = 0.6
	_buzz(70)
	_sfx("hurt")
	hero_acting = true
	_hero_frame("hurt")
	hero.modulate = Color(4, 0.6, 0.6)
	_burst(hero.position + Vector3(0, 0.8, 0.3), Color("ff4a4a"), 30, 1.3)
	# Knocked up off his feet, he drops and slumps down in tears, then fades
	var y := hero.position.y
	var tween := create_tween()
	tween.tween_property(hero, "position:y", y + 0.45, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(hero, "modulate", Color(1.6, 0.8, 0.8), 0.3)
	tween.tween_property(hero, "position:y", y, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(_hero_frame.bind("defeated"))
	tween.tween_callback(_sfx.bind("lose", -2.0))
	tween.tween_callback(_duck_music.bind(2.5))
	tween.tween_property(hero, "modulate", hero.get_meta("tint", Color.WHITE), 0.2)
	tween.tween_interval(0.7)
	tween.tween_property(hero, "modulate:a", 0.0, 0.35)
	await tween.finished
	hero_shadow.visible = false
	hero.visible = false
	hero_label.visible = false
	hud_hearts.queue_redraw()
	if hearts > 0:
		_show_card("Ouch!", "Hearts left: %d" % hearts, "Try again")
	elif replaying:
		_replay_out_of_hearts()
	else:
		_out_of_hearts()


## Out of hearts: an ad gives three hearts on this level, or the player goes back one level
## for free with one heart; on level 1 the free choice retries it with one. This is Tuan's
## rule from 2026-09-29 and 2026-10-05, back on 2026-10-29 with a real AdMob ad in 1.1.
## From 2026-10-06 to 1.1 the card gave three hearts free, because App Review rejects
## placeholder ads. The web, Windows and Steam builds have no ads, so there the card still
## gives three hearts free. On the iPhone with no ad ready (no signal, or the player closed
## the ad early) only the free step back shows, so turning the internet off does not skip
## the ad (Tuan, 2026-10-29); "Look for an ad" asks again. The hearts stay at nothing in the
## save until the player picks, so closing the game brings the card back.
func _out_of_hearts() -> void:
	ads.load_ad()
	if not ads.is_offered():
		_show_card("Out of hearts", "Take a breath. Here are three new hearts for this level.", "Get 3 hearts", _refill_hearts.bind(false))
		return
	var stay := level_number <= 1
	var back := level_number if stay else level_number - 1
	if not ads.is_ready():
		var why := "The ad closed early." if ad_closed_early else "No ad is ready right now."
		var where := "Try level 1 again" if stay else "Go back to level %d" % back
		_show_card("Out of hearts", "%s %s with one heart." % [why, where], "Try again" if stay else "Back to level %d" % back,
			_back_a_level.bind(back), "Look for an ad", "", _out_of_hearts)
		return
	var body := "Watch an ad for three hearts, or try again with one." if stay 		else "Watch an ad for three hearts on level %d, or go back to level %d with one." % [level_number, back]
	_show_card("Out of hearts", body, "Watch ad", _watch_ad, "Try again" if stay else "Back to level %d" % back, "", _back_a_level.bind(back))


## Plays the ad with the game's sound off. A full watch refills the hearts. Closing it early,
## or an ad that will not show, brings the card back with only the step back until the next
## ad loads.
func _watch_ad() -> void:
	AudioServer.set_bus_mute(0, true)
	ads.show_ad(func(result: String) -> void:
		AudioServer.set_bus_mute(0, false)
		if result == "earned":
			_refill_hearts(true)
		else:
			ad_closed_early = result == "closed"
			_out_of_hearts())


## The free choice when the hearts run out: the level before, or level 1 again, with one
## heart. Skipping the ad costs the egg's cracks.
func _back_a_level(back: int) -> void:
	ad_closed_early = false
	_mend_egg()
	hearts = 1
	level_number = back
	progress = { "level": back }
	_commit()
	load_level()


## Three hearts on the same level. After the ad the egg keeps its cracks. The free refill on
## the web and Windows, which have no ad, costs them like the step back.
func _refill_hearts(watched_ad: bool) -> void:
	ad_closed_early = false
	if not watched_ad:
		_mend_egg()
	hearts = HEARTS
	progress["refilled"] = true
	_commit()
	_sfx("potion")
	load_level()
	_hearts_back(watched_ad and egg > 0)


## The hearts come back one at a time after the ad or the free refill, 0.15 s apart, each
## popping from 1.4 to 1.0 times with a higher chime. When the ad kept a cracked egg, the egg
## hops 6 points and "Egg kept" shows under it in gold for 1.0 s (research/2026-10-30-reward-
## moments, flag 5). Rooms take taps all along. Reduce motion lights them with no pop or hop.
func _hearts_back(egg_kept: bool) -> void:
	var start := Time.get_ticks_msec()
	hearts_shown = 0
	hud_hearts.queue_redraw()
	for i in HEARTS:
		await _egg_until(start, 0.15 * i)
		hearts_shown = i + 1
		hud_hearts.queue_redraw()
		_card_beat("heart%d" % (i + 1), start)
		_sfx("gem", 0.0, [1.0, 1.12, 1.25][mini(i, 2)])
		_buzz(10)
		var heart: TextureRect = hud_hearts.get_child(i)
		if not reduce_motion:
			heart.pivot_offset = heart.size / 2
			heart.scale = Vector2.ONE * 1.4
			heart.create_tween().tween_property(heart, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	hearts_shown = -1
	hud_hearts.queue_redraw()
	if not egg_kept or hud_egg == null:
		return
	await _egg_until(start, 0.15 * HEARTS)
	_card_beat("egg-kept", start)
	if not reduce_motion:
		var rest := egg_picture.position.y
		var hop := egg_picture.create_tween()
		hop.tween_property(egg_picture, "position:y", rest - 6.0, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		hop.tween_property(egg_picture, "position:y", rest, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var words := _gold_words("Egg kept", UiKit.BODY, 140.0)
	words.size = Vector2(140, 30)
	var under := hud_egg.get_global_rect()
	words.position = Vector2(under.get_center().x - 70.0, under.end.y + 4.0)
	layer.add_child(words)
	# The advice box sits under the egg, so it steps out of the way, as for the egg's opening
	var tip_away := tip_holder.create_tween()
	tip_away.tween_property(tip_holder, "modulate:a", 0.0, 0.15)
	tip_away.tween_interval(0.9)
	tip_away.tween_property(tip_holder, "modulate:a", 1.0, 0.2)
	var fade := words.create_tween()
	fade.tween_interval(1.0)
	fade.tween_property(words, "modulate:a", 0.0, 0.2)
	fade.tween_callback(layer.queue_free)


## A death costs its heart as soon as the rules call it, before it plays, so closing the
## game in the middle cannot dodge it, as in the web game. The level starts over after.
func _lose_heart() -> void:
	hearts -= 1
	progress = { "level": level_number }
	_commit()


## The boss takes a second cut that crosses the first in an X. Time nearly stops,
## he flashes white three times, and breaks apart in a shower of dark red and gold.
func _boss_falls(boss: Node3D, label: WorldLabel) -> void:
	_sfx("boss")
	var facing := 1.0 if boss.position.x >= hero.position.x else -1.0
	_still(boss)
	_buzz(45)
	await _wait(0.07)
	_slash(hero.position + Vector3(facing * 0.55, 0.45, 0), facing, 1.25)
	shake = 0.3
	# The screen flashes white and a second of slow motion follows, at an eighth of the speed,
	# as in the web game's finisher. The boss flashes twice in it, then breaks apart.
	# A story boss's show: his hurt drawing, and his number goes with the blow
	var show := _is_show() and boss is Sprite3D
	if show:
		_boss_frame(boss as Sprite3D, "hurt")
		label.visible = false
		_drop_lines()
		_close_balloon()
	var slow_from := Time.get_ticks_msec()
	_flash_screen()
	_slow_motion(1.0, 0.12)
	var tint: Color = boss.modulate if show else boss.get_meta("tint", Color.WHITE)
	# The boss goes white with the screen and fades back with it, in real time. Two quick
	# white flickers on top of the screen's flash and the rings made 8 changes in a second
	# on level 25 with Fast play (full audit 2026-10-29, minor 1). Reduce motion drops it
	# in a story boss's show.
	if not (show and reduce_motion):
		boss.modulate = Color(6, 6, 6)
		var back := create_tween().set_ignore_time_scale(true)
		back.tween_property(boss, "modulate", tint, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		# The two flickers took this long in game time, about 0.9 s in the slow motion. The
		# rings and the big shake wait as long as before: started at once, the shake held
		# at full strength through the slow motion and made 20 changes in a second.
		await _wait(0.112)
	var middle := boss.position + Vector3(0, boss.get_meta("height") * 0.5, 0.3)
	_shockwave(middle, 0.0)
	_shockwave(middle, 0.12)
	_burst(middle, Color("5a0f1a"), 40, 1.6)
	_burst(middle, Color("ff4a4a"), 30, 1.3)
	_burst(middle, Color("ffd23f"), 24, 1.9)
	shake = 0.7
	if not show:
		_vanish(boss, label)
		return
	# The rest of the second of slow motion, then he falls his own way
	var left := 1.0 - (Time.get_ticks_msec() - slow_from) / 1000.0
	if left > 0.0:
		await get_tree().create_timer(left, true, false, true).timeout
	await _boss_fall(boss as Sprite3D, label)
	# The view eases back, and the bar flashes once and slides away
	if not reduce_motion:
		_cam_move(Vector3(cam_now.x, cam_now.y, cam_now.z / BLOW_PUSH), 0.3)
	_hide_bar(true)
	await get_tree().create_timer(0.3, true, false, true).timeout


## Slows the whole game for `seconds` of real time, then eases back to full speed over the
## last quarter.
func _slow_motion(seconds: float, speed: float) -> void:
	Engine.time_scale = speed
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_interval(seconds * 0.75)
	tween.tween_method(func(v: float): Engine.time_scale = v, speed, 1.0, seconds * 0.25)


## A white flash over the whole screen, at half strength. Never more than three in any
## second, the limit WCAG 2.3.1 sets against seizures, and none with Reduce motion on.
func _flash_screen() -> void:
	if not _flash_allowed():
		return
	var rect := ColorRect.new()
	rect.color = Color(1, 1, 1, 0.5)
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var layer := CanvasLayer.new()
	layer.layer = 3
	layer.add_child(rect)
	add_child(layer)
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(rect, "color:a", 0.0, 0.3)
	tween.tween_callback(layer.queue_free)


## Every flash over the whole screen asks here first: none with Reduce motion, and no more
## than 3 a second (WCAG 2.3.1). The egg's two flashes skipped it until 2026-10-06 (full
## audit, L12).
func _flash_allowed() -> bool:
	var now := Time.get_ticks_msec()
	flash_times = flash_times.filter(func(t): return now - t < 1000)
	if reduce_motion or flash_times.size() >= 3:
		return false
	flash_times.append(now)
	return true


## A ring of light that spreads out from where the boss broke apart.
func _shockwave(at: Vector3, delay: float) -> void:
	var ring := Sprite3D.new()
	_flat(ring)
	ring.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	ring.texture = _ring_texture()
	ring.pixel_size = 2.0 / ring.texture.get_width()
	ring.position = at + Vector3(0, 0, 0.2)
	ring.modulate = Color(2.4, 2.0, 1.2, 0.0)
	ring.scale = Vector3.ONE * 0.2
	add_child(ring)
	var tween := create_tween().set_parallel()
	tween.tween_property(ring, "modulate:a", 0.9, 0.05).set_delay(delay)
	tween.tween_property(ring, "scale", Vector3.ONE * 3.2, 0.5).set_delay(delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.3).set_delay(delay + 0.2)
	tween.chain().tween_callback(ring.queue_free)


## A pixel ring two metres across, drawn by art/tools/pixel_effects.py. Until 2026-10-02 it
## was a smooth circle drawn here.
func _ring_texture() -> Texture2D:
	if ring_texture == null:
		ring_texture = load("res://sprites/fx/ring.png")
	return ring_texture


## The level is won: the view closes in on the hero and he holds his sword high. Gold light
## fans out behind him, confetti bursts on both sides, and VICTORY! pops up over his head in
## place of his number. Then the card comes.
func _win() -> void:
	_record_win()
	# The egg's crack plays once the fanfare is over, design/egg-opening-v1.md moment A
	if egg_crack_due:
		var won_at := Time.get_ticks_msec()
		get_tree().create_timer(EGG_CRACK_AT).timeout.connect(func(): _play_crack(won_at))
	_sfx("win")
	_duck_music(3.0)
	var at := hero.position
	# On a phone his feet sit a little below the middle of the screen, which leaves the
	# lower part for the card and the top for VICTORY!
	var screen := get_viewport().get_visible_rect().size
	# Tuan found the close-up too close, 2026-10-02. On a phone it shows 62% of the usual
	# width, up from half. On a wide screen the width alone left the hero filling the
	# whole height, so there the view shows at least VICTORY_H heroes' height.
	var view_w := VIEW_W * 0.62
	if not _portrait():
		view_w = maxf(view_w, CHARACTER_H * VICTORY_H * screen.x / screen.y)
	var lift := view_w * screen.y / screen.x * 0.03 if _portrait() else CHARACTER_H * 0.6
	# On a short phone the card reaches higher, so his feet go up to stay above its top. It
	# was taken as 300 units, the card with a note in it, from 2026-10-05; the crown's lines
	# made it up to about 330, so the card is measured now.
	var shown := _win_card()
	if _portrait():
		var card_top := screen.y - 14.0 - safe_bottom - POWER_BUTTON - 12.0 - _win_card_height(shown)
		var feet := minf(0.53, (card_top - 10.0) / screen.y)
		lift = view_w * screen.y / screen.x * (feet - 0.5)
	# The card stands in the middle of a wide screen, so there he stands a quarter in from
	# the left, clear of it
	var aside := 0.0 if _portrait() else view_w * 0.25
	cam_target = Vector3(at.x + aside, at.y + lift, view_w)
	# Reduce motion cuts to him instead of closing in, so the card still leaves him clear
	if reduce_motion:
		cam_now = cam_target
	await _wait(0.45)
	# He raises his sword where he stands. Tuan found a leap before it weird, 2026-10-01.
	hero_acting = true
	_hero_face(false)
	_hero_frame("victory" if char_info.has(_hero_base() + "-victory") else "windup")
	# His sword goes up where his number is; the card shows the power anyway
	hero_label.visible = false
	# Gold light fanning out from behind him, turning slowly
	var glow := Sprite3D.new()
	_flat(glow)
	glow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	glow.texture = load("res://sprites/fx/rays.png")
	glow.pixel_size = CHARACTER_H * 2.6 / glow.texture.get_width()
	glow.position = at + Vector3(0, CHARACTER_H * 0.55, -0.1)
	glow.modulate = Color(2.2, 1.7, 0.6, 0.0)
	glow.scale = Vector3.ONE * 0.3
	level_root.add_child(glow)
	var shine := create_tween().set_parallel()
	shine.tween_property(glow, "modulate:a", 0.85, 0.25)
	shine.tween_property(glow, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	shine.tween_property(glow, "rotation:z", -1.2, 3.0)
	# Sparkles off the sword. Confetti burst from both sides until 2026-10-02, when Tuan
	# found it "not good"; the rays and the sparkles stay.
	_burst(at + Vector3(-0.3, CHARACTER_H * 1.05, 0.5), Color(3, 3, 2.4), 14, 0.8)
	var banner := _label(1.5, true)
	victory_up = true
	banner.text = "VICTORY!"
	banner.modulate = GOLD
	banner.world = at + Vector3(0, CHARACTER_H + 1.0, 0.5)
	banner.zoom = 0.2
	# Every frame, as the view closes in, the banner is sized to fit the screen less a
	# margin even at the top of its pop, and kept inside the screen and under the top bar.
	# It was wider than a phone and cut off at both edges until 2026-10-02.
	var wide := font.get_string_size(banner.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 + 0.3
	var fit := func():
		var rect := get_viewport().get_visible_rect().size
		var per_m := rect.x / camera.size
		var margin := 20.0 / per_m
		banner.world_height = minf(NUMBER_H * 1.5, (rect.x - 40.0) / (1.2 * wide) * UiKit.CAP / per_m)
		# The font's size in metres, which is about the label's height
		var tall := banner.world_height / UiKit.CAP * banner.zoom
		var half := wide * tall / 2.0
		var x := clampf(at.x, camera.position.x - camera.size / 2 + margin + half, camera.position.x + camera.size / 2 - margin - half)
		var under_bar := camera.position.y + rect.y / per_m / 2 - (hud_top.position.y + hud_top.size.y + 8.0) / per_m - tall * 0.6
		banner.world = Vector3(x, minf(at.y + CHARACTER_H + 1.0, under_bar), at.z + 0.5)
	fit.call()
	# Placed now, or it shows for a frame in the top-left corner
	banner.place(camera)
	get_tree().process_frame.connect(fit)
	var pop := create_tween()
	pop.tween_property(banner, "zoom", 1.2, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(banner, "zoom", 1.0, 0.12)
	await _wait(2.1)
	get_tree().process_frame.disconnect(fit)
	banner.queue_free()
	victory_up = false
	hud_hearts.queue_redraw()
	if level_number == 0:
		_show_card("Level clear!", "Power " + Rules.format_hero(state.power), "Play again")
		_count_card()
	elif replaying:
		# A replay's card goes back to the map, or on to the next level while that one can
		# be replayed too
		var next := level_number + 1
		if _replayable(next):
			_show_card(_win_title(), shown.body, "Next level", _with_rewards(_start_replay.bind(next)), "Back to map", shown.note, _with_rewards(_back_to_map))
		else:
			_show_card(_win_title(), shown.body, "Back to map", _with_rewards(_back_to_map), "", shown.note)
		_count_card()
	elif level_number == levels.size():
		_next_level()
	else:
		_show_card(_win_title(), shown.body, "Next level", _with_rewards(_next_level), "", shown.note)
		_count_card()


## A win's card title. A story boss's level names the boss beaten, "Troll Chief beaten!", in
## place of the "Level clear!" every level had (research/2026-10-30-reward-moments, flag 6).
func _win_title() -> String:
	if LIEUTENANTS.has(level_number):
		return str(LIEUTENANTS[level_number][2]).trim_prefix("The ") + " beaten!"
	return "Level clear!"


## What a win's card will say: { body, note }, or {} after the last level, which has the
## ending instead. The last ten levels count down to the top, and a boss level is warned
## of, as in the web game.
func _win_card() -> Dictionary:
	if level_number == levels.size() and not replaying:
		return {}
	if level_number == 0:
		return { "body": "Power " + Rules.format_hero(state.power), "note": "" }
	var note := ""
	# The first card that says how far off the crown was explains the crown, once
	if _crown_missed() and not taught.has("crown"):
		taught["crown"] = true
		_save()
		note = CROWN_TIP
	var left := levels.size() - level_number
	if left <= 10 and not replaying:
		note += " %d level%s to the top." % [left, "s" if left > 1 else ""]
	if Rules.is_boss_level(level_number + 1):
		note += " A boss level is next. Power-ups are locked there."
	var next_name := str(levels[level_number].get("name", "")) if level_number < levels.size() else ""
	if next_name != "":
		# On a line of its own, so the name does not break across two
		note = note.strip_edges() + ("\n" if note.strip_edges() != "" else "") + "Next: %s." % next_name
	return { "body": _win_line(), "note": note.strip_edges() }


## How tall the win's card will stand, in screen units, so the hero can stand above it.
## The card is filled in out of sight to measure it; _show_card fills it again.
func _win_card_height(shown: Dictionary) -> float:
	if shown.is_empty():
		return 300.0
	card_title.text = _win_title()
	_card_words(shown.body)
	card_note.text = shown.note
	card_note.visible = shown.note != ""
	card_crown.visible = not last_win.is_empty() and last_win.crown
	card_cancel.visible = false
	return card.get_combined_minimum_size().y


## The win is saved before it is celebrated: the next level is the one to open, so a player
## who closes the game on the card comes back to it, and the hearts are full. After the last
## level the climb starts again at 1. The test level, 0, stays where it is. The story scene
## after the level, the first time, and the ending after the last are saved as owed.
func _record_win() -> void:
	# A replay's win only keeps its crown and best power, design/crowns-and-outfits-v1.md:
	# no egg crack, no story owed, and the climb stays where it is
	if replaying:
		if level_number > 0 and int(progress.get("level", -1)) == level_number:
			_record_crown()
		progress = {}
		hearts = HEARTS
		_commit()
		return
	# Once a level: a Shockwave's win records it twice, and the first moves the progress on
	if level_number > 0 and int(progress.get("level", -1)) == level_number:
		_crack_egg()
		_record_crown()
		if level_number == levels.size():
			climb_finished += 1
	var next := level_number
	if level_number > 0:
		next = level_number + 1 if level_number < levels.size() else 1
		climb_highest = maxi(climb_highest, next)
	progress = { "level": next }
	hearts = HEARTS
	var scene := str(level_number)
	if story_scenes.has(scene) and not story_seen.has(scene) and not owed.has(scene):
		owed.append(scene)
	if level_number == levels.size():
		# A Shockwave's win records it twice, before and after the count-up
		if not owed.has("ending"):
			owed.append("ending")
		# The next climb finds every chest full again, and shows every tier's banner again
		opened_chests.clear()
		climb_tier = 0
	_commit()


const CROWN_TIP := "Win with the best power, and no Bomb or Wave, for a crown."


## A win's card counts its power up from 0 over 0.5 s with ticks that rise in pitch. Then a
## crowned win stamps its crown 0.15 s later, the icon dropping from 1.6 to 1.0 times in
## 0.15 s with the white star, and "Crown!" shows under the power; a missed crown shows its
## "Best is" line at the end of the count (research/2026-10-30-reward-moments, flags 4 and 7).
## The crown's sting plays for a level's first crown only, a click for the others. Reduce
## motion fades the power in over 0.15 s and the crown in, at the same times.
func _count_card() -> void:
	var run := card_run
	var calm := reduce_motion
	var final := card_body.text
	var power: int = state.power if last_win.is_empty() else int(last_win.power)
	var best: int = 0 if last_win.is_empty() else int(last_win.best)
	var digits := Rules.digits_for(power, [best]) if best > 0 else 3
	var head := "Power " + Rules.format_hero(power, digits)
	if not final.begins_with(head):
		return
	var crown: bool = not last_win.is_empty() and last_win.crown
	var start := Time.get_ticks_msec()
	# The words under the number keep their room, unseen, so the card does not grow as they show
	var number := Rules.format_hero(power, digits)
	card_after.modulate.a = 0.0
	card_body.text = head
	_card_beat("count", start)
	if crown:
		card_crown.visible = true
		card_crown.modulate.a = 0.0
		_place_card()
	if calm:
		card_power.text = number
		card_power_box.modulate.a = 0.0
		card_power_box.create_tween().tween_property(card_power_box, "modulate:a", 1.0, 0.15)
	else:
		var tick := 0
		while _since(start) < 0.5:
			if card_run != run:
				return
			var e := _since(start) / 0.5
			if e * 8.0 >= tick:
				_sfx("click", -6.0, 0.9 + 0.08 * tick)
				tick += 1
			card_power.text = Rules.format_hero(int(power * (1.0 - pow(1.0 - e, 2.0))), digits)
			await get_tree().process_frame
	await _egg_until(start, 0.5)
	if card_run != run:
		return
	card_power.text = number
	_card_beat("counted", start)
	if not crown:
		card_body.text = final
		card_after.modulate.a = 1.0
		return
	await _egg_until(start, 0.65)
	if card_run != run:
		return
	_card_beat("crown", start)
	if last_win.first:
		_sfx("crown")
	else:
		_sfx("click")
	_buzz(20)
	card_crown.pivot_offset = Vector2(card_crown.size.x / 2, card_crown.custom_minimum_size.y / 2)
	var stamp := card_crown.create_tween().set_parallel()
	if calm:
		stamp.tween_property(card_crown, "modulate:a", 1.0, 0.15)
	else:
		card_crown.modulate.a = 1.0
		card_crown.scale = Vector2.ONE * 1.6
		stamp.tween_property(card_crown, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var star := Sprite2D.new()
		star.texture = load("res://sprites/fx/star.png")
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.position = card_crown.size / 2
		star.scale = Vector2.ONE * 60.0 / star.texture.get_width()
		star.modulate.a = 0.0
		card_crown.add_child(star)
		var twinkle := star.create_tween()
		twinkle.tween_interval(0.12)
		twinkle.tween_property(star, "modulate:a", 1.0, 0.04)
		twinkle.tween_property(star, "modulate:a", 0.0, 0.12)
		twinkle.tween_callback(star.queue_free)
	await _egg_until(start, 0.8)
	if card_run != run:
		return
	card_body.text = final
	card_after.modulate.a = 1.0
	_card_beat("crown-word", start)


## The ending's card shows the last win's crown as it is, with no count
func _show_crown() -> void:
	if last_win.is_empty() or not last_win.crown:
		return
	card_crown.visible = true
	_place_card()


## With --cardtimes, prints `card BEAT MS`, MS since the card showed, for the count, the
## crown and the unlock reveal
func _card_beat(beat: String, since: int) -> void:
	if args.has("cardtimes"):
		print("card %s %d" % [beat, Time.get_ticks_msec() - since])


## Art's crown icon, art/overhaul/ui/crown.png, on a crowned win's card and beside the map's
## crown count. It is drawn on the heart's 15 x 15 grid at 8 pixels an art pixel, so it is
## shown at a whole number of points an art pixel, like the heart.
func _crown_texture() -> Texture2D:
	return load("res://sprites/ui/crown.png")


## Whether the last win missed the crown with no Bomb or Wave, so its card says "Best is".
func _crown_missed() -> bool:
	return not last_win.is_empty() and not last_win.crown and not last_win.blasted and last_win.best > 0


## The crown (design/crowns-and-outfits-v1.md): a win at the level's best power with no
## Bomb or Wave in this try earns it. A try starts when the level opens, and again after a
## death, a restart or a Rewind, which gives back the Bomb; `progress.spent` holds what this
## try used, and closing the game keeps it. A Hint is allowed. Every win with no Bomb or
## Wave keeps its power in `crown_power` if it is the level's highest. `last_win` tells
## the card which line to show.
func _record_crown() -> void:
	var spent := _spent_here()
	var blasted := int(spent.get("bomb", 0)) > 0 or int(spent.get("shockwave", 0)) > 0
	var crown: bool = not blasted and level_best > 0 and state.power >= level_best
	last_win = { "power": state.power, "best": level_best, "blasted": blasted, "crown": crown,
		"first": crown and not crowned.has(level_number) }
	if blasted or level_best <= 0:
		return
	var key := str(level_number)
	crown_power[key] = maxi(int(crown_power.get(key, 0)), state.power)
	if crown:
		crowned[level_number] = true


## The line under a win's title: the power, and the crown or how far off it is. Both
## numbers get the digits that tell them apart, so 4,289,000 reads 4.289M against 4.29M.
func _win_line() -> String:
	if last_win.is_empty():
		return "Power " + Rules.format_hero(state.power)
	var power: int = last_win.power
	var best: int = last_win.best
	var digits := Rules.digits_for(power, [best]) if best > 0 else 3
	var line := "Power " + Rules.format_hero(power, digits)
	if last_win.crown:
		return line + ". Crown!"
	if last_win.blasted:
		return line + ".\nA crown needs a win\nwithout a Bomb or Wave."
	if best <= 0:
		return line
	return line + ".\nBest is " + Rules.format_power(best, digits) + "."


## On to the level the win saved: the next one, or level 1 after the last, after what the
## win owes.
func _next_level() -> void:
	var from := level_number
	level_number = int(progress.get("level", level_number + 1))
	if await _pay_owed():
		return
	await _map_walk(from, level_number)
	load_level()
	# After the walk the map fades out over the new level
	if _map_open():
		var closing_at := Time.get_ticks_msec()
		await climb_map.hide_map()
		_map_beat("gone", closing_at)


## Plays what a win still owes, in order: its story scene, then after level 100 the ending.
## Each is crossed off once it has played or been skipped, so a game closed in the middle
## shows it again on the next start. Returns true when it leaves the ending on screen,
## whose Climb again goes on from there.
func _pay_owed() -> bool:
	while not owed.is_empty():
		var key: String = owed[0]
		if key == "ending":
			_show_ending()
			return true
		await _story(key)
		owed.erase(key)
		_commit()
	return false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


## How long a part of a move into a room plays: `seconds` was its length in 1.x. See
## ROOM_PACE and FAST_PACE.
func _beat(seconds: float) -> float:
	return seconds * ROOM_PACE * (FAST_PACE if fast_on else 1.0)


# ---------- looks, the climb map and replays ----------

## A hero drawing in the player's outfit, 3B of design/crowns-and-outfits-v1.md. Art's colour
## swaps are in sprites/outfits/OUTFIT/NAME.png, the same names and sizes as sprites/chars/,
## so chars.json's numbers fit every outfit. The knight is the drawing itself.
func _hero_texture(name: String, which := "") -> Texture2D:
	var look := which if which != "" else outfit
	var path := "res://sprites/outfits/%s/%s.png" % [look, name]
	if look != "knight" and OUTFITS.has(look) and ResourceLoader.exists(path):
		return load(path)
	return load("res://sprites/chars/%s.png" % name)


## The sword cut in a slash colour: art's recolours of the blue cut, sprites/fx/slash-COLOUR.png,
## drawn with SLASH_LIGHT
func _slash_texture(which := "") -> Texture2D:
	var colour := which if which != "" else slash_colour
	var path := "res://sprites/fx/slash-%s.png" % colour
	if colour != "blue" and SLASHES.has(colour) and ResourceLoader.exists(path):
		return load(path)
	return load("res://sprites/fx/slash.png")


## Every reward of the ladder, as [crowns, kind, id], from OUTFITS and SLASHES, fewest first
func _ladder() -> Array:
	var all := []
	for id in OUTFITS:
		if OUTFITS[id] > 0:
			all.append([OUTFITS[id], "outfit", id])
	for id in SLASHES:
		if SLASHES[id] > 0:
			all.append([SLASHES[id], "slash", id])
	all.sort_custom(func(a, b): return a[0] < b[0])
	return all


func _unlocked(kind: String, id: String) -> bool:
	var need: int = (OUTFITS if kind == "outfit" else SLASHES).get(id, 101)
	return crowned.size() >= need


## The map's line about the next reward: "Next: Forest outfit at 12 crowns."
func _next_reward_text() -> String:
	for step in _ladder():
		if step[0] > crowned.size():
			return "Next: %s at %d crowns." % [_reward_name(step[1], step[2]), step[0]]
	return "Every outfit and slash is yours."


func _reward_name(kind: String, id: String) -> String:
	if kind == "outfit":
		return OUTFIT_NAMES[id] if id == "gold" else OUTFIT_NAMES[id] + " outfit"
	return SLASH_NAMES[id] + " slash"


## Rewards unlocked whose card has not shown yet, as "outfit:forest" or "slash:gold"
func _due_rewards() -> Array:
	var due := []
	for step in _ladder():
		var id: String = "%s:%s" % [step[1], step[2]]
		if step[0] <= crowned.size() and not looks_announced.has(id):
			due.append(id)
	return due


## `then`, after a card for each reward the last crown unlocked: "New outfit: Forest" with
## "Wear it" and "Later", once each. The ids shown go in looks/announced.
func _with_rewards(then: Callable) -> Callable:
	return func(): _announce_rewards(then)


func _announce_rewards(then: Callable) -> void:
	var due := _due_rewards()
	if due.is_empty():
		then.call()
		return
	var id: String = due[0]
	looks_announced.append(id)
	_save()
	var kind := id.get_slice(":", 0)
	var which := id.get_slice(":", 1)
	var more := func(): _announce_rewards(then)
	var wear := func():
		_wear(kind, which)
		_announce_rewards(then)
	if kind == "outfit":
		_show_card("New outfit: %s" % OUTFIT_NAMES[which], "Wear it now?", "Wear it", wear, "Later", "", more)
	else:
		_show_card("New slash: %s" % SLASH_NAMES[which], "Use it now?", "Use it", wear, "Later", "", more)
	_unlock_reveal(kind, which)


## The unlock card's moment (research/2026-10-30-reward-moments, flag 3): the new outfit on
## the hero at 3 points an art pixel, or the slash, starts dark, as its Looks tile was while
## locked. At 0.30 s the dark lifts to full colour over 0.40 s under the white star, and a
## slash streaks across the card once. At 0.70 s the name pops with `crown`, and at 1.00 s
## the buttons take taps. Reduce motion fades instead, at the same times.
func _unlock_reveal(kind: String, id: String) -> void:
	var run := card_run
	var calm := reduce_motion
	var start := Time.get_ticks_msec()
	var picture: Texture2D = _hero_texture(_hero_base(), id) if kind == "outfit" else _slash_texture(id)
	card_picture.texture = picture
	card_picture.custom_minimum_size = picture.get_size() * (3.0 if kind == "outfit" else 2.0)
	card_picture.modulate = Color(0.25, 0.24, 0.28)
	card_picture.visible = true
	card_title.modulate.a = 0.0
	for b in [card_button, card_cancel]:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place_card()
	_card_beat("dark", start)
	await _egg_until(start, 0.3)
	if card_run != run:
		return
	_card_beat("lift", start)
	card_picture.create_tween().tween_property(card_picture, "modulate", Color.WHITE, 0.4)
	_sfx("gem", 0.0, 1.0)
	if not calm:
		var middle := card_picture.size / 2
		var star := Sprite2D.new()
		star.texture = load("res://sprites/fx/star.png")
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.position = middle
		star.scale = Vector2.ONE * 80.0 / star.texture.get_width()
		star.modulate.a = 0.0
		card_picture.add_child(star)
		var twinkle := star.create_tween()
		twinkle.tween_property(star, "modulate:a", 1.0, 0.06)
		twinkle.tween_property(star, "modulate:a", 0.0, 0.3)
		twinkle.tween_callback(star.queue_free)
		if kind == "slash":
			# One streak of the slash across the whole card, in its colour
			var streak := TextureRect.new()
			streak.texture = picture
			streak.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			streak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			streak.stretch_mode = TextureRect.STRETCH_SCALE
			streak.size = card_picture.custom_minimum_size
			streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var across := card.size.x
			streak.position = Vector2(-streak.size.x - card_picture.position.x, 0)
			card_picture.add_child(streak)
			var sweep := streak.create_tween().set_parallel()
			sweep.tween_property(streak, "position:x", across, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			sweep.tween_property(streak, "modulate:a", 0.0, 0.1).set_delay(0.2)
			sweep.chain().tween_callback(streak.queue_free)
	await _egg_until(start, 0.7)
	if card_run != run:
		return
	_card_beat("name", start)
	_sfx("crown")
	card_title.pivot_offset = card_title.size / 2
	var pop := card_title.create_tween().set_parallel()
	pop.tween_property(card_title, "modulate:a", 1.0, 0.1 if not calm else 0.15)
	if not calm:
		card_title.scale = Vector2.ONE * 0.6
		pop.tween_property(card_title, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _egg_until(start, 1.0)
	if card_run != run:
		return
	_card_beat("buttons", start)
	for b in [card_button, card_cancel]:
		b.mouse_filter = Control.MOUSE_FILTER_STOP


## Puts on an outfit or a slash colour that is unlocked, and saves it
func _wear(kind: String, id: String) -> void:
	if not _unlocked(kind, id) and id != ("knight" if kind == "outfit" else "blue"):
		return
	if kind == "outfit":
		outfit = id
		_hero_frame(hero_frame)
	else:
		slash_colour = id
	_save()
	if looks_refresh.is_valid():
		looks_refresh.call()


## Settings > Looks, design/crowns-and-outfits-v1.md: the crown count, the five outfits on
## the chosen hero and the five slash colours. A locked one shows how many crowns it needs.
func _build_looks(layer: CanvasLayer, theme: Theme) -> void:
	looks_sheet = ColorRect.new()
	looks_sheet.color = Color(0.04, 0.03, 0.06, 0.75)
	looks_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	looks_sheet.visible = false
	layer.add_child(looks_sheet)
	var holder := MarginContainer.new()
	looks_sheet.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := _pill()
	style.set_content_margin_all(18)
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	panel.add_child(outer)
	outer.add_child(UiKit.title("Looks"))
	outer.add_child(UiKit.divider())
	var count := Label.new()
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.words(count, UiKit.BODY, UiKit.C_SECOND)
	outer.add_child(count)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_keep_fitted(holder, scroll)
	var grids := {}
	for kind in ["outfit", "slash"]:
		var head := Label.new()
		head.text = "Outfit" if kind == "outfit" else "Slash"
		UiKit.words(head, UiKit.BODY, UiKit.C_TITLE)
		box.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		box.add_child(grid)
		grids[kind] = grid
	for kind in ["outfit", "slash"]:
		for id in (OUTFITS if kind == "outfit" else SLASHES):
			var tile := Button.new()
			tile.focus_mode = Control.FOCUS_NONE
			tile.custom_minimum_size = Vector2(92, 114 if kind == "outfit" else 86)
			var inside := VBoxContainer.new()
			inside.set_anchors_preset(Control.PRESET_FULL_RECT)
			inside.offset_top = 6
			inside.offset_bottom = -6
			inside.add_theme_constant_override("separation", 0)
			inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(inside)
			# At 2 points an art pixel, and a slash at 1 point a pixel of its 48 x 48 drawing
			var picture := TextureRect.new()
			picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_SCALE
			picture.custom_minimum_size = _hero_texture(_hero_base()).get_size() * 2.0 if kind == "outfit" else Vector2(48, 48)
			picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			picture.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
			picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inside.add_child(picture)
			var name := Label.new()
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inside.add_child(name)
			tile.pressed.connect(func():
				if not _unlocked(kind, id):
					_refuse_look(tile)
					return
				_sfx("click")
				_wear(kind, id))
			grids[kind].add_child(tile)
			looks_tiles[kind + ":" + id] = [tile, picture, name]
	var close := _done_button()
	close.pressed.connect(func():
		_sfx("click")
		looks_sheet.visible = false)
	outer.add_child(close)
	looks_refresh = func():
		count.text = "Crowns %d of 100" % crowned.size()
		for key in looks_tiles:
			var kind: String = key.get_slice(":", 0)
			var id: String = key.get_slice(":", 1)
			var parts: Array = looks_tiles[key]
			var open := _unlocked(kind, id)
			var worn: bool = (outfit if kind == "outfit" else slash_colour) == id
			parts[1].texture = _hero_texture(_hero_base(), id) if kind == "outfit" else _slash_texture(id)
			# A locked one is a flat silhouette in the kit's dim brown
			parts[1].material = null if open else _silhouette()
			var need: int = (OUTFITS if kind == "outfit" else SLASHES)[id]
			parts[2].text = (OUTFIT_NAMES if kind == "outfit" else SLASH_NAMES)[id] if open else "%d crowns" % need
			# The worn one carries its name on a small gold plate
			UiKit.words(parts[2], UiKit.SMALL, UiKit.C_ON_GOLD if worn else (UiKit.C_BODY if open else UiKit.C_OFF), not worn)
			var plate: StyleBox = UiKit.nine("toggle-on", 4) if worn else StyleBoxEmpty.new()
			plate.content_margin_left = 7
			plate.content_margin_right = 7
			parts[2].add_theme_stylebox_override("normal", plate)
			UiKit.dark_button(parts[0])
			if not open:
				parts[0].add_theme_stylebox_override("normal", UiKit.nine("button-dark-disabled", 6))
				parts[0].add_theme_stylebox_override("hover", UiKit.nine("button-dark-disabled", 6))
				parts[0].add_theme_stylebox_override("pressed", UiKit.nine("button-dark-disabled", 6))


## A locked look's picture: its shape in one flat colour
func _silhouette() -> ShaderMaterial:
	if silhouette == null:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item;\nvoid fragment() { COLOR = vec4(vec3(0.0887, 0.0648, 0.0467), texture(TEXTURE, UV).a); }"
		silhouette = ShaderMaterial.new()
		silhouette.shader = shader
	return silhouette


func _open_looks() -> void:
	if looks_refresh.is_valid():
		looks_refresh.call()
	looks_sheet.visible = true


## A locked look shakes its tile and plays a low click
func _refuse_look(tile: Control) -> void:
	_sfx("click", -6.0, 0.7)
	var x := tile.position.x
	var tween := tile.create_tween()
	for k in 3:
		tween.tween_property(tile, "position:x", x + 5.0, 0.04)
		tween.tween_property(tile, "position:x", x - 5.0, 0.04)
	tween.tween_property(tile, "position:x", x, 0.04)


## The level the climb is on, also while a replay plays
func _climb_level() -> int:
	var at: Dictionary = climb_return.progress if replaying else progress
	return int(at.get("level", level_number))


## Whether a level can be replayed from the map: any level below the highest opened, or all
## 100 after a finished climb, except the one the climb is on. Level 0 is not on the map.
func _replayable(n: int) -> bool:
	if n < 1 or n > levels.size() or n == _climb_level():
		return false
	return n < climb_highest or climb_finished >= 1


## What the map shows for each level
func _map_stones() -> Array:
	var all := []
	var here := _climb_level()
	for n in range(1, levels.size() + 1):
		var data: Dictionary = levels[n - 1]
		var state_name := "locked"
		if n == here:
			state_name = "current"
		elif _replayable(n):
			state_name = "crowned" if crowned.has(n) else "beaten"
		var best := int(data.get("best", -1))
		var line := ""
		if state_name == "current":
			line = "Your climb is here."
		elif crowned.has(n):
			line = "Crowned."
		elif crown_power.has(str(n)) and best > 0:
			var mine := int(crown_power[str(n)])
			var digits := Rules.digits_for(mine, [best])
			line = "Your best %s. Best is %s." % [Rules.format_power(mine, digits), Rules.format_power(best, digits)]
		elif best > 0:
			line = "Best is %s." % Rules.format_power(best)
		all.append({ "state": state_name, "name": str(data.get("name", "")),
			"boss": LIEUTENANTS[n][2] if LIEUTENANTS.has(n) else "", "line": line })
	return all


## The map, 3A: opened from the level box in the top bar, from "Back to map" after a replay,
## and for a moment after each win of the climb.
func _open_map() -> void:
	if climb_map == null:
		var layer := CanvasLayer.new()
		layer.layer = 3
		add_child(layer)
		climb_map = ClimbMap.new()
		climb_map.font = font
		climb_map.theme_for = UiKit.theme(font)
		for n in LIEUTENANTS:
			if char_info.has(LIEUTENANTS[n][0]):
				climb_map.heads[n] = _head(LIEUTENANTS[n][0])
		climb_map.play.connect(_map_play)
		climb_map.closed.connect(_close_map)
		layer.add_child(climb_map)
	climb_map.safe = safe_top
	climb_map.stones = _map_stones()
	climb_map.crowns = crowned.size()
	climb_map.next_reward = _next_reward_text()
	climb_map.climb_words = "Back to it" if replaying else "Play"
	climb_map.hero_picture = _hero_texture(_hero_base())
	climb_map.card.visible = false
	climb_map.stamp_level = 0
	climb_map.get_parent().visible = true
	climb_map._lay_out()
	climb_map.show_map(_climb_level(), reduce_motion)


## The map fades out over the level, in 0.35 s
func _close_map() -> void:
	_sfx("click")
	if climb_map != null:
		climb_map.hide_map()


func _map_open() -> bool:
	return climb_map != null and climb_map.get_parent().visible


## Play on a stone's card: the climb's own level goes back to the climb, any other starts a replay
func _map_play(n: int) -> void:
	_sfx("click")
	climb_map.hide_map()
	if n == _climb_level():
		if replaying:
			_end_replay()
		return
	_start_replay(n)


## A replay, design/crowns-and-outfits-v1.md "Replays": its own 3 hearts, no egg crack, no
## story, nothing kept of it but crowns, chests and power-ups. The climb's progress and
## hearts wait in `climb_return`, and the save keeps them all along, so closing the game in a
## replay comes back to the climb.
func _start_replay(n: int) -> void:
	if not _replayable(n):
		return
	if not replaying:
		climb_return = { "progress": progress.duplicate(true), "hearts": hearts }
	replaying = true
	card.visible = false
	level_number = n
	progress = {}
	hearts = HEARTS
	load_level()


func _end_replay() -> void:
	if not replaying:
		return
	replaying = false
	progress = climb_return.progress
	hearts = climb_return.hearts
	climb_return = {}
	card.visible = false
	level_number = int(progress.get("level", 1))
	_commit()
	load_level()


## "Back to map" after a replay: the climb's level opens under the map
func _back_to_map() -> void:
	_end_replay()
	_open_map()


## Out of hearts in a replay: a free try with 3 new hearts, or back to the map. No ad, no step
## back and no change to the egg.
func _replay_out_of_hearts() -> void:
	_show_card("Out of hearts", "Try again with three hearts,\nor go back to the map.", "Try again", func():
		hearts = HEARTS
		progress = {}
		load_level(), "Back to map", "", _back_to_map)


## After a climb's win the map fades in, the beaten stone takes its mark, the hero hops one
## stone up and lands, and the map fades out over the next level (climb_map.gd has the
## times: 0.4 s in, 0.35 s still, 2.2 s of hops, 0.4 s landing, 0.35 s out). Reduce motion
## leaves it out, as it does other motion for show. A tap anywhere on the map, or Back, skips
## to the end, Tuan's week 4 answer of 2026-10-29. Tuan found the 1.45 s walk of 2026-10-29
## "too fast" on his phone, 2026-10-30.
func _map_walk(from: int, to: int) -> void:
	if reduce_motion or from < 1 or to != from + 1 or args.has("nowalk"):
		return
	busy = true
	var start := Time.get_ticks_msec()
	_open_map()
	climb_map.walking = true
	climb_map.skipping = false
	climb_map.stones[from - 1].state = "crowned" if crowned.has(from) else "beaten"
	# The beaten stone's mark waits for its stamp
	climb_map.stamp_level = from
	climb_map.stamp_alpha = 0.0
	climb_map.refresh()
	climb_map._put_token(climb_map.stone_at(from), from)
	_map_beat("open", start)
	await get_tree().process_frame
	while climb_map.opening() and not climb_map.skipping:
		await get_tree().process_frame
	_map_beat("still", start)
	var hop := func(n: int):
		_map_beat("hop%d" % (n + 1), start)
		_sfx("jump", -8.0, 1.0 + 0.06 * n)
	var landing := func():
		_map_beat("land", start)
		_sfx("land", -6.0)
	climb_map.hopped.connect(hop)
	climb_map.landed.connect(landing)
	await climb_map.walk(from, to)
	climb_map.hopped.disconnect(hop)
	climb_map.landed.disconnect(landing)
	climb_map.walking = false
	_map_beat("close", start)


## With --maptimes, prints `map BEAT MS`, MS since the map walk began
func _map_beat(beat: String, since: int) -> void:
	if args.has("maptimes"):
		print("map %s %d" % [beat, Time.get_ticks_msec() - since])


# ---------- chests and power-ups ----------

## Reads what the player owns and has set: the shake switch, the power-ups, and which
## levels' chests are open. `--nosave` starts from a new player's and writes nothing, and
## `--items=hint:2,bomb:1` sets the power-ups for a test.
func _load_save() -> void:
	items = Rules.STARTER_ITEMS.duplicate()
	var write_now := false
	if not args.has("nosave"):
		_move_old_save()
		# A save that exists but cannot be read is kept aside as .bad before anything writes
		# over it, and the last good copy is tried: the save, the temporary copy a cut-off
		# write leaves, then the backup _save keeps. A damaged save started a new player with
		# no way back until 2026-10-06 (full audit, T3). Since 2.0.1 SaveGuard reads each one
		# and refuses a file holding anything but plain data, such as an object or a file
		# path, the same way (security audit 2026-11-04).
		var settings := ConfigFile.new()
		var loaded := false
		for spare in ["", ".tmp", ".bak"]:
			if loaded:
				break
			var found := SaveGuard.read(save_path + spare)
			loaded = found != null
			if loaded:
				settings = found
				save_source = save_path + spare
			elif FileAccess.file_exists(save_path + spare):
				_keep_aside(save_path + spare)
		var upgrade := loaded and int(_saved(settings, "save", "version", 1)) < SAVE_VERSION
		if upgrade:
			_upgrade_save(settings)
		if loaded:
			# Every value goes through _saved, so one of the wrong type falls back instead of
			# stopping the loading partway (full audit, T4)
			shake_on = _saved(settings, "feel", "shake", true)
			vibrate_on = _saved(settings, "feel", "vibrate", true)
			reduce_motion = _saved(settings, "feel", "reduce_motion", false)
			swiped = _saved(settings, "tips", "swiped", false)
			# Lists are cut to a length no real save comes near, and numbers held in range
			for id in SaveGuard.list(_saved(settings, "tips", "taught", []), 64):
				if typeof(id) == TYPE_STRING:
					taught[id] = true
			# A value of the wrong type, from a damaged save, falls back to a new player's
			# rather than stopping the game
			var owned = _saved(settings, "items", "owned", {})
			for id in Rules.ITEMS:
				if typeof(owned.get(id)) in [TYPE_INT, TYPE_FLOAT]:
					items[id] = SaveGuard.whole(owned[id], 0, 99999, items[id])
			for key in SaveGuard.list(_saved(settings, "chests", "opened", []), 1000):
				var chest := _chest_key_from(key)
				if chest != "":
					opened_chests[chest] = true
			for n in SaveGuard.list(_saved(settings, "crowns", "levels", []), 200):
				if typeof(n) in [TYPE_INT, TYPE_FLOAT] and int(n) >= 1 and int(n) <= 100:
					crowned[int(n)] = true
			var mine: Dictionary = _saved(settings, "crowns", "mine", {})
			if mine.size() <= 200:
				for key in mine:
					var n := str(key)
					if n.is_valid_int() and int(n) >= 1 and int(n) <= 100 and SaveGuard.whole(mine[key], 0, SaveGuard.MAX_POWER, 0) > 0:
						crown_power[n] = SaveGuard.whole(mine[key], 0, SaveGuard.MAX_POWER, 0)
			climb_highest = SaveGuard.whole(_saved(settings, "climb", "highest", 1), 1, 100, 1)
			climb_finished = SaveGuard.whole(_saved(settings, "climb", "finished", 0), 0, 1000000, 0)
			climb_tier = SaveGuard.whole(_saved(settings, "climb", "tier", 0), 0, TIERS.size(), 0)
			outfit = _saved(settings, "looks", "outfit", "knight")
			if not OUTFITS.has(outfit):
				outfit = "knight"
			slash_colour = _saved(settings, "looks", "slash", "blue")
			if not SLASHES.has(slash_colour):
				slash_colour = "blue"
			for id in SaveGuard.list(_saved(settings, "looks", "announced", []), 64):
				if typeof(id) == TYPE_STRING and not looks_announced.has(id):
					looks_announced.append(id)
			fast_on = _saved(settings, "feel", "fast", false)
			# Every field of the level in progress is checked. A bad one starts that level
			# fresh and keeps the rest of the save; a bad level number goes back to the
			# highest level opened (security audit 2026-11-04)
			var saved_level = _saved(settings, "progress", "level", {})
			progress = SaveGuard.clean_progress(saved_level, Rules.ITEMS)
			if progress.is_empty() and not saved_level.is_empty():
				progress = { "level": climb_highest }
			if progress.size() != saved_level.size():
				_keep_damaged()
			# Nothing left stays nothing: the level opens with the out-of-hearts choice
			hearts = SaveGuard.whole(_saved(settings, "progress", "hearts", HEARTS), 0, HEARTS, HEARTS)
			egg = SaveGuard.whole(_saved(settings, "egg", "cracks", 0), 0, EGG_CRACKS, 0)
			# A save from before 2026-10-30 has no count, and reads as 0 eggs opened
			egg_opened = SaveGuard.whole(_saved(settings, "egg", "opened", 0), 0, 1000000, 0)
			hero_kind = _saved(settings, "hero", "kind", "")
			if not (hero_kind in ["boy", "girl"]):
				hero_kind = ""
			for key in SaveGuard.list(_saved(settings, "story", "seen", []), 64):
				if typeof(key) in [TYPE_STRING, TYPE_INT]:
					story_seen[str(key)] = true
			owed.clear()
			for key in SaveGuard.list(_saved(settings, "story", "owed", []), 32):
				if typeof(key) in [TYPE_STRING, TYPE_INT]:
					owed.append(str(key))
			# A code the game made: eight of its letters and digits. Anything else is made
			# again below
			player_id = _saved(settings, "player", "id", "")
			if player_id.length() > 16 or not RegEx.create_from_string("^[A-Z0-9]*$").search(player_id):
				player_id = ""
			label_style = _saved(settings, "feel", "labels", "icons")
			if not (label_style in ["icons", "plates", "plain"]):
				label_style = "icons"
			sound_volume = SaveGuard.fraction(_saved(settings, "feel", "sound", 1.0), 0.0, 1.0, 1.0)
			music_volume = SaveGuard.fraction(_saved(settings, "feel", "music", 0.7), 0.0, 1.0, 0.7)
		# A version 1 save moved on is written as version 2 at once, after the steps below
		write_now = upgrade
	# --crowns=30 crowns levels 1 to 30 and --highest=40 opens the climb to 40, for tests of
	# the map and the looks; --outfit=forest and --slash=gold wear one if the crowns allow
	if args.get("crowns", "").is_valid_int():
		for n in range(1, clampi(int(args.crowns), 0, 100) + 1):
			crowned[n] = true
	if args.get("highest", "").is_valid_int():
		climb_highest = clampi(int(args.highest), 1, 100)
	if args.has("outfit"):
		outfit = args.outfit
	if args.has("slash"):
		slash_colour = args.slash
	if int(OUTFITS.get(outfit, 101)) > crowned.size():
		outfit = "knight"
	if int(SLASHES.get(slash_colour, 101)) > crowned.size():
		slash_colour = "blue"
	if player_id == "":
		var letters := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
		for i in 8:
			player_id += letters[randi() % letters.length()]
	# --hero=boy or --hero=girl picks the hero for a test
	if args.get("hero", "") in ["boy", "girl"]:
		hero_kind = args.hero
	if args.has("noshake"):
		shake_on = false
	if args.has("mute"):
		sound_volume = 0.0
		music_volume = 0.0
	if args.has("calm"):
		reduce_motion = true
	# A test option, so a bad part such as `hint` without a count is skipped rather than
	# stopping the game
	for part in args.get("items", "").split(",", false):
		var pair: PackedStringArray = part.split(":")
		if pair.size() == 2 and pair[0] in Rules.ITEMS and pair[1].is_valid_int():
			items[pair[0]] = clampi(int(pair[1]), 0, 999)
	# --egg=3 sets the egg's cracks, so a test can open it at once
	if args.get("egg", "").is_valid_int():
		egg = clampi(int(args.egg), 0, EGG_CRACKS)
	# --eggopened=3 sets the eggs opened, so a test can try the hurry taps and the odds
	if args.get("eggopened", "").is_valid_int():
		egg_opened = maxi(0, int(args.eggopened))
	if args.has("fast"):
		fast_on = true
	_commit(write_now)


## Keeps a copy of the save file the game was read from, as FILE.bad, when part of it was
## damaged and left out, so a player who writes in can send it.
func _keep_damaged() -> void:
	if save_source != "" and FileAccess.file_exists(save_source):
		_keep_aside(save_source)


## How many older .bad copies of one file are kept, besides the newest
const BAD_COPIES := 5


## Copies a file the game could not use to FILE.bad. An older FILE.bad is first renamed to
## FILE.bad.<unix time>, so a second refusal never erases the only copy of the first, and
## only the newest BAD_COPIES of those are kept (QA 2026-11-04).
func _keep_aside(path: String) -> void:
	var bad := path + ".bad"
	if FileAccess.file_exists(bad):
		DirAccess.rename_absolute(bad, "%s.%d" % [bad, int(Time.get_unix_time_from_system() * 1000.0)])
		var folder := path.get_base_dir()
		var older: Array[String] = []
		for name in DirAccess.get_files_at(folder):
			if name.begins_with(bad.get_file() + "."):
				older.append(name)
		older.sort()
		while older.size() > BAD_COPIES:
			DirAccess.remove_absolute(folder.path_join(older.pop_front()))
	DirAccess.copy_absolute(path, bad)


## The save moved on 2026-10-06 from Godot's folder for a game called "Tower Climb" to a
## folder of its own, "tuanopoly-tower-climb". On itch.io every browser game shares one
## origin, so another game of the same name would have shared the save, and a new name
## for the game would have lost it. A save in the old folder is copied over once. Phones
## keep the save inside the app either way.
func _move_old_save() -> void:
	if FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".tmp"):
		return
	# On a computer the old folder is under the system's data folder; in a browser it sits
	# beside the new one in /userfs
	for root in [OS.get_data_dir(), OS.get_user_data_dir().get_base_dir()]:
		for engine in ["Godot", "godot"]:
			var old: String = root.path_join(engine).path_join("app_userdata/Tower Climb/settings.cfg")
			if FileAccess.file_exists(old):
				DirAccess.copy_absolute(old, ProjectSettings.globalize_path(save_path))
				return


## Moves a version 1 save, from 1.0 or 1.1, on to version 2, as
## design/crowns-and-outfits-v1.md says. The file is first copied to settings-v1.cfg, once,
## so a bad move can be undone by hand. Every version 1 key stays as it is. What is new:
## the highest level opened is the level in progress, or 100 for a player who has seen the
## scene after level 100, which plays or is skipped only after winning it. Each opened chest
## becomes the level's first chest. No crowns come back: 1.x kept no record of how a level
## was won. Looks start at the knight and the blue slash. _load_save writes it at once.
func _upgrade_save(settings: ConfigFile) -> void:
	var backup := save_path.get_base_dir().path_join("settings-v1.cfg")
	if FileAccess.file_exists(save_path) and not FileAccess.file_exists(backup):
		DirAccess.copy_absolute(save_path, backup)
	var level = _saved(settings, "progress", "level", {}).get("level", 1)
	var highest := int(level) if typeof(level) in [TYPE_INT, TYPE_FLOAT] and int(level) >= 1 and int(level) <= 100 else 1
	var finished := 0
	if "100" in _saved(settings, "story", "seen", []).map(func(key): return str(key)):
		highest = 100
		finished = 1
	settings.set_value("climb", "highest", highest)
	settings.set_value("climb", "finished", finished)
	# The 2.0 scenes after levels already won are seen, not owed, so they show in Settings >
	# Story and none is forced on a player in the middle of the climb
	var seen: Array = _saved(settings, "story", "seen", []).map(func(key): return str(key))
	var added := false
	for key in STORY_BEATS:
		if int(key) < highest and not seen.has(key):
			seen.append(key)
			added = true
	if added:
		settings.set_value("story", "seen", seen)
	var chests := []
	for n in _saved(settings, "chests", "opened", []):
		var key := _chest_key_from(n)
		if key != "" and not chests.has(key):
			chests.append(key)
	settings.set_value("chests", "opened", chests)
	settings.set_value("crowns", "levels", [])
	settings.set_value("crowns", "mine", {})
	settings.set_value("looks", "outfit", "knight")
	settings.set_value("looks", "slash", "blue")
	settings.set_value("looks", "announced", [])
	settings.set_value("save", "version", SAVE_VERSION)


## An opened chest's key, "LEVEL:INDEX", from what a save holds: the key itself, or a
## version 1 level number, which meant the level's only chest. "" if it is neither.
func _chest_key_from(value: Variant) -> String:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT]:
		return "%d:0" % int(value) if int(value) >= 0 else ""
	if typeof(value) == TYPE_STRING:
		var parts: PackedStringArray = value.split(":")
		if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
			return "%d:%d" % [int(parts[0]), int(parts[1])]
		if value.is_valid_int():
			return "%d:0" % int(value)
	return ""


## The key of the chest on floor f of tower t of this level: see `opened_chests`.
func _chest_key(t: int, f: int) -> String:
	var index := 0
	for tower in t + 1:
		var floors: Array = level_start.towers[tower]
		for floor in (f if tower == t else floors.size()):
			if floors[floor].kind == "chest":
				index += 1
	return "%d:%d" % [level_number, index]


## Takes the game as it stands now as the copy to save, see `kept`, and saves it unless
## `write` is false.
func _commit(write := true) -> void:
	kept = {
		# A replay is not saved: the save keeps the climb's level and hearts throughout
		"items": items, "opened": opened_chests.keys(), "progress": climb_return.progress if replaying else progress,
		"hearts": climb_return.hearts if replaying else hearts, "seen": story_seen.keys(), "owed": owed, "egg": egg, "egg_opened": egg_opened,
		"crowned": crowned.keys(), "crown_power": crown_power, "highest": climb_highest,
		"finished": climb_finished, "tier": climb_tier,
	}.duplicate(true)
	if write:
		_save()


## Writes the settings as they are now and the game as last committed.
func _save() -> void:
	if args.has("nosave"):
		return
	var settings := ConfigFile.new()
	# The save's format, so a later update can tell an old save and move it on (full audit,
	# T5). Version 1 is the format of 2026-10-06, version 2 of 2.0.
	settings.set_value("save", "version", SAVE_VERSION)
	settings.set_value("feel", "shake", shake_on)
	settings.set_value("feel", "vibrate", vibrate_on)
	settings.set_value("feel", "reduce_motion", reduce_motion)
	settings.set_value("tips", "swiped", swiped)
	settings.set_value("tips", "taught", taught.keys())
	settings.set_value("items", "owned", kept.items)
	settings.set_value("chests", "opened", kept.opened)
	settings.set_value("progress", "level", kept.progress)
	settings.set_value("progress", "hearts", kept.hearts)
	settings.set_value("egg", "cracks", kept.egg)
	settings.set_value("egg", "opened", kept.egg_opened)
	settings.set_value("hero", "kind", hero_kind)
	settings.set_value("story", "seen", kept.seen)
	settings.set_value("story", "owed", kept.owed)
	settings.set_value("player", "id", player_id)
	settings.set_value("feel", "labels", label_style)
	settings.set_value("feel", "sound", sound_volume)
	settings.set_value("feel", "music", music_volume)
	settings.set_value("feel", "fast", fast_on)
	settings.set_value("crowns", "levels", kept.crowned)
	settings.set_value("crowns", "mine", kept.crown_power)
	settings.set_value("climb", "highest", kept.highest)
	settings.set_value("climb", "finished", kept.finished)
	settings.set_value("climb", "tier", kept.tier)
	settings.set_value("looks", "outfit", outfit)
	settings.set_value("looks", "slash", slash_colour)
	settings.set_value("looks", "announced", looks_announced)
	# Written to a temporary file, read back, then renamed over the save, so a write cut off
	# by the game closing leaves the last good save in place (QA 2026-10-03, #27)
	var temporary := save_path + ".tmp"
	# Read back the way _load_save reads it, so the game never keeps a save it would refuse
	var check: ConfigFile = SaveGuard.read(temporary) if settings.save(temporary) == OK else null
	if check == null or check.get_value("player", "id", "") != player_id:
		push_error("Could not write the save to %s" % temporary)
		return
	# The save it replaces is kept as the backup _load_save falls back to
	if FileAccess.file_exists(save_path):
		DirAccess.copy_absolute(save_path, save_path + ".bak")
	var error := DirAccess.rename_absolute(temporary, save_path)
	if error != OK:
		push_error("Could not move the save into place: %s" % error_string(error))


## A value from the save, or `fallback` if it is missing or of another type, so a damaged
## save cannot stop the game.
func _saved(settings: ConfigFile, section: String, key: String, fallback: Variant) -> Variant:
	var value = settings.get_value(section, key, fallback)
	var number := [TYPE_INT, TYPE_FLOAT]
	if typeof(value) == typeof(fallback) or (typeof(value) in number and typeof(fallback) in number):
		return value
	return fallback


## Saves the level as it stands now, after a move has finished playing. A move cut off
## halfway by the game closing is played again from before it, except a death, whose heart
## is already gone.
func _keep_progress() -> void:
	progress = {
		"level": level_number,
		"id": level_id,
		"now": _snapshot(state, hero_at),
		"hint": is_instance_valid(hint_marker),
		"spent": _spent_here(),
		"refilled": bool(progress.get("refilled", false)) and int(progress.get("level", -1)) == level_number,
	}
	_commit()


## The power-ups spent on this try of the level, which a Rewind gives back. A win, a death
## or a new level saves the progress without them, so they start again from none.
func _spent_here() -> Dictionary:
	if progress.get("level", -1) != level_number or progress.get("id", 0) != level_id:
		return {}
	var spent = progress.get("spent", {})
	return spent.duplicate() if typeof(spent) == TYPE_DICTIONARY else {}


## What the save keeps of a state. The rest comes from the level itself. A copy, because
## the state goes on changing and the save is written again on a swipe or a chest.
func _snapshot(from: Dictionary, at: Dictionary) -> Dictionary:
	return { "power": from.power, "tower": from.tower, "cleared": from.cleared, "doors": from.doors, "hero_at": at }.duplicate(true)


## Puts back the level in progress, if the save holds one for this level as it is now. A
## level made again since then starts over, and so does a snapshot that does not fit the
## level (a damaged save), without the Hint or the power-ups it says were spent.
func _resume() -> bool:
	if progress.get("level", -1) != level_number or progress.get("id", 0) != level_id:
		return false
	if typeof(progress.get("now")) != TYPE_DICTIONARY or not SaveGuard.fits_level(progress.now, state.level):
		progress = { "level": level_number, "refilled": bool(progress.get("refilled", false)) }
		_keep_damaged()
		return false
	state = _restored(progress.now)
	hero_at = progress.now.hero_at.duplicate()
	return true


## The fresh level's state with a saved snapshot's moves put back.
func _restored(saved: Dictionary) -> Dictionary:
	var out := Rules.copy_state(state)
	out.power = int(saved.power)
	out.tower = int(saved.tower)
	out.cleared = saved.cleared.duplicate(true)
	out.doors = saved.doors.duplicate()
	return out


## The line a level opens with: its rule, or how to look across a level that has none.
func _opening_line() -> String:
	if level_hint == "" and not swiped and state.level.towers.size() > 1:
		return SWIPE_TIP
	return level_hint


## Shows the level's opening line, and leaves room for it in the view
func _say_opening() -> void:
	var line := _opening_line()
	tip_reserve = _advice_height(line)
	_say(line, line == level_hint and level_number <= TEACHING_LEVELS)


## How tall the advice box stands with this line in it, worked out before it shows. The box itself
## is one word wide and very tall for the first frame of a new line.
func _advice_height(line: String) -> float:
	if line == "":
		return 0.0
	var frame := hint_panel.get_theme_stylebox("panel").get_minimum_size()
	advice_ruler.text = line
	# As wide as the top bar, as _place_top_bar makes it. The first level opens before the bar's layout
	var wide := minf(get_viewport().get_visible_rect().size.x - 20.0, hud_top.get_combined_minimum_size().x)
	advice_ruler.size.x = wide - frame.x
	return advice_ruler.get_minimum_size().y + frame.y


## The line of advice above the power-ups. An empty text hides it.
func _say(text: String, stay := false) -> void:
	tip_count += 1
	if text == "":
		_hide_tip()
		return
	hint_text.text = text
	tip_up = true
	# A line hidden a moment ago, as a replay opens over the climb's level, is still fading:
	# its end would hide this one
	if tip_fade != null and tip_fade.is_valid():
		tip_fade.kill()
	hint_panel.visible = true
	var tween := create_tween().set_parallel()
	tween.tween_property(hint_panel, "modulate:a", 1.0, 0.2)
	if not reduce_motion:
		var top := _hud_bottom() + 10
		tip_holder.offset_top = top - 12
		tween.tween_property(tip_holder, "offset_top", top, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if stay:
		return
	# Long enough to read: 4 seconds, and more for a longer line, up to 7
	var shown := tip_count
	get_tree().create_timer(clampf(2.0 + text.length() * 0.05, 4.0, 7.0)).timeout.connect(func():
		if shown == tip_count:
			_hide_tip())


func _hide_tip() -> void:
	tip_count += 1
	tip_up = false
	if tip_fade != null and tip_fade.is_valid():
		tip_fade.kill()
	tip_fade = create_tween()
	tip_fade.tween_property(hint_panel, "modulate:a", 0.0, 0.3)
	tip_fade.tween_callback(func(): hint_panel.visible = false)


## Each power-up button shows how many are left. With none it fades, and on a boss level
## all four go grey.
func _show_powers() -> void:
	var locked := Rules.is_boss_level(level_number)
	for id in power_buttons:
		var button: Button = power_buttons[id]
		# A chest's power-up counts once its icon has landed on the button
		var n: int = maxi(0, int(items.get(id, 0)) - int(chest_pending.get(id, 0)))
		var count: Label = button.get_node("count")
		count.text = str(n)
		count.visible = not locked
		_badge_look(count, n)
		button.get_node("lock").visible = locked
		button.modulate = Color(0.42, 0.42, 0.48) if locked else (Color.WHITE if n > 0 else Color(1, 1, 1, 0.5))


## A count's badge: a gold number on the dark plate, dimmed at 0
func _badge_look(count: Label, n: int) -> void:
	count.add_theme_color_override("font_color", UiKit.C_TITLE if n > 0 else UiKit.C_OFF)
	count.get_node("badge").add_theme_stylebox_override("panel", UiKit.nine("badge" if n > 0 else "badge-dim", 4))


## A chest opens once, hands over its power-up and stands open and empty on every later try,
## as Tuan asked on 2026-09-29. Since 2026-10-30 it plays design/mystery-chests-v1.md: opened
## by the hero (`by_hero`), it rattles twice and locks in at 0.30 s with a white star, a ring
## and the prize's icon, which flies to its button by 0.90 s. A Bomb or the Wave's blast is
## its build-up, so a blasted chest locks in at once. The power-up is the player's, and goes
## in the save with the rest of the move, from now; its button counts it when the icon lands.
## Returns how long the hero's move holds input for it, from now.
func _open_chest(option: Dictionary, item: String, chest: String, by_hero := false) -> float:
	var start := Time.get_ticks_msec()
	if item == "":
		# Opened before: it gives nothing again, and only stands open
		_chest_swap(option, false)
		return 0.0
	_gain_item(item, chest)
	if not by_hero:
		_chest_blasted(option, item, start)
		return 0.0
	_chest_opening(option, item, start)
	return _chest_free(item, fast_on)


## How long after the hero lands in a chest's room the move gives input back
func _chest_free(item: String, fast: bool) -> float:
	return (0.75 if item == "shockwave" else 0.55) - (0.15 if fast else 0.0)


## With --chesttimes, prints `chest BEAT MS`, MS since `since`, for QA to hold against the
## tables in design/mystery-chests-v1.md.
func _chest_beat(beat: String, since: int) -> void:
	if args.has("chesttimes"):
		print("chest %s %d" % [beat, Time.get_ticks_msec() - since])


## The hero opens a chest: the "?" pops, the chest squashes and rattles twice (once with Fast
## play), then the lock-in. Reduce motion keeps every beat's time and sound and moves nothing.
func _chest_opening(option: Dictionary, item: String, start: int) -> void:
	var calm := reduce_motion
	var fast := fast_on
	var old: Node3D = option.node
	var label: WorldLabel = option.label
	_chest_beat("land", start)
	var pop := label.create_tween().set_parallel()
	if not calm:
		pop.tween_property(label, "zoom", 1.25, 0.06)
	pop.tween_property(label, "modulate:a", 0.0, 0.12)
	pop.chain().tween_callback(_empty_label.bind(label))
	var glow := _chest_glow(old)
	glow.create_tween().tween_method(func(a: float): glow.transparency = 1.0 - a, 0.0, 0.35, 0.3)
	option.glow = glow
	_sfx("click", 0.0, 0.9)
	_buzz(8)
	var lid: Sprite3D = null
	if not calm and old is Sprite3D and char_info.has("chest"):
		var base: Vector3 = old.scale
		lid = _split_lid(old)
		var squash := old.create_tween()
		squash.tween_property(old, "scale", base * Vector3(1.08, 0.92, 1.0), 0.05)
		squash.tween_property(old, "scale", base, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rattles := [[0.05, -7.0, 1.15]] if fast else [[0.08, -7.0, 1.15], [0.19, 7.0, 1.4]]
	for k in rattles.size():
		await _egg_until(start, rattles[k][0])
		if not is_instance_valid(old):
			return
		_chest_beat("rattle%d" % (k + 1), start)
		_sfx("click", 0.0, rattles[k][2])
		_buzz(8)
		if lid != null:
			var tip := old.create_tween()
			tip.tween_property(old, "rotation:z", deg_to_rad(rattles[k][1]), 0.055).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
			tip.tween_property(old, "rotation:z", 0.0, 0.055).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
			var rest := lid.offset.y
			var lift := lid.create_tween()
			lift.tween_property(lid, "offset:y", rest + 1.0, 0.04)
			lift.tween_property(lid, "offset:y", rest, 0.05)
			_chest_motes(_chest_mouth(old), 2)
	var lock := 0.15 if fast else 0.3
	await _egg_until(start, lock)
	if not is_instance_valid(old):
		return
	await _chest_reveal(option, item, start, lock, _chest_free(item, fast), 1.0, true)


## The chest's mouth, where its lid meets its body: CHEST_LID_ROWS down its 21 rows
func _chest_mouth(chest: Node3D) -> Vector3:
	return chest.position + Vector3(0, 0.6 * float(chest.get_meta("height", 0.9)) * chest.scale.y, 0.3)


## A chest a Bomb or the Wave takes locks in when the blast reaches it, or 0.25 s after the
## last chest the blast opened, whose chime it tops. Its icon flies 0.25 s later (0.45 s for
## a Wave) and lands 0.35 s after that. Nothing waits for it.
func _chest_blasted(option: Dictionary, item: String, start: int) -> void:
	# The Wave reaches every room in the same frame, so its chests share one clock: the
	# second one's started a few milliseconds late while the first built its opening
	if Engine.get_process_frames() == chest_blast_frame:
		start = chest_blast_start
	else:
		chest_blast_frame = Engine.get_process_frames()
		chest_blast_start = start
	var second := start - chest_lock_at < 1000
	var lock_ms := maxi(start, chest_lock_at + CHEST_LOCK_GAP_MS) if second else start
	chest_lock_at = lock_ms
	var glow := _chest_glow(option.node)
	glow.transparency = 0.65
	option.glow = glow
	_empty_label(option.label)
	var lock := (lock_ms - start) / 1000.0
	await _egg_until(start, lock)
	if not is_instance_valid(option.node):
		return
	await _chest_reveal(option, item, start, lock, lock + (0.45 if item == "shockwave" else 0.25), 1.18 if second else 1.0)


## The lock-in, at `lock` seconds after `start`: the chest swaps to its open picture, the
## prize's icon pops out of its mouth with a white star, a ring in its colour, turning rays
## and gold squares, and the word above it. At `fly` the icon flies to its button and lands
## 0.35 s later. A Wave adds a second purple ring, "Rare!" and the Wave's boom. `by_hero`
## steps the hero's number back meanwhile.
func _chest_reveal(option: Dictionary, item: String, start: int, lock: float, fly: float, pitch: float, by_hero := false) -> void:
	var calm := reduce_motion
	var wave := item == "shockwave"
	var colour: Color = EGG_COLOURS[item]
	_chest_beat("lock", start)
	# The hero stands beside the chest, so his number steps back while the prize rises over
	# it, and comes back as the icon flies. It sat under the icon in the first web test.
	if by_hero:
		hero_label.create_tween().tween_property(hero_label, "modulate:a", 0.0, 0.06)
	var glow: Sprite3D = option.get("glow")
	var node := _chest_swap(option, calm)
	_sfx("chest")
	_buzz(20)
	get_tree().create_timer(0.03).timeout.connect(func(): _sfx("gem", 0.0, pitch))
	if is_instance_valid(glow):
		glow.transparency = 0.3
	var mouth := _chest_mouth(node)
	if not calm:
		_burst(mouth, BURST.chest, 18)
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var at := camera.unproject_position(mouth)
	# The icon rises CHEST_RISE, or less from a top floor on a short screen, so its words stay
	# under the top bar: at 320 x 568 a Wave's "Rare!" rose over the hearts
	var words_tall := 26 * 1.25 + (16 * 1.25 if wave else 0.0)
	var highest := _hud_bottom() + 4.0 + words_tall + CHEST_ICON / 2 - 2.0
	var up := Vector2(at.x, minf(at.y, maxf(at.y - CHEST_RISE, highest)))
	var shown := []
	if calm:
		var soft := Sprite2D.new()
		soft.texture = _soft_dot()
		soft.position = up
		soft.scale = Vector2.ONE * 90.0 / 64.0
		soft.modulate = Color(colour, 0.0)
		layer.add_child(soft)
		soft.create_tween().tween_property(soft, "modulate:a", 0.5, 0.15)
		shown.append(soft)
	else:
		var rays := Sprite2D.new()
		rays.texture = load("res://sprites/fx/rays.png")
		rays.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rays.position = at
		rays.scale = Vector2.ONE * 2.2
		rays.modulate = Color(colour, 0.7)
		layer.add_child(rays)
		rays.create_tween().tween_property(rays, "position", up, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		shown.append(rays)
		# Bound to the layer, so the endless turn ends with it
		var turn := layer.create_tween().set_loops()
		turn.tween_property(rays, "rotation", TAU, 9.0).from(0.0)
		if wave:
			turn.set_speed_scale(4.0)
			get_tree().create_timer(0.4).timeout.connect(func():
				if turn.is_valid():
					turn.set_speed_scale(1.0))
		_egg_ring(layer, at, colour, 0.0, 80.0)
		if wave:
			_egg_ring(layer, at, colour, 0.1, 80.0)
	var icon := Sprite2D.new()
	icon.texture = load("res://sprites/ui/power-%s.png" % item)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var unit := CHEST_ICON / icon.texture.get_width()
	layer.add_child(icon)
	var rise := icon.create_tween().set_parallel()
	if calm:
		icon.position = up
		icon.scale = Vector2.ONE * unit
		icon.modulate.a = 0.0
		rise.tween_property(icon, "modulate:a", 1.0, 0.15)
	else:
		icon.position = at
		icon.scale = Vector2.ONE * unit * 0.5
		rise.tween_property(icon, "scale", Vector2.ONE * unit, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(icon, "position", up, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		var star := Sprite2D.new()
		star.texture = load("res://sprites/fx/star.png")
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.position = at
		star.scale = Vector2.ONE * 60.0 / star.texture.get_width()
		star.modulate.a = 0.0
		layer.add_child(star)
		var twinkle := star.create_tween()
		twinkle.tween_property(star, "modulate:a", 1.0, 0.04)
		twinkle.tween_property(star, "modulate:a", 0.0, 0.12)
		twinkle.tween_callback(star.queue_free)
	if wave:
		get_tree().create_timer(0.05).timeout.connect(func(): _sfx("shockwave", -10.0))
	# The word, and a Wave's "Rare!" above it, 0.08 s after the lock-in
	await _egg_until(start, lock + 0.08)
	_chest_beat("word", start)
	var words := []
	var word := _gold_words("+" + Rules.CHEST_LABELS[item], UiKit.BODY, 160.0)
	word.label_settings.font_color = colour
	words.append(word)
	if wave:
		var rare := _gold_words("Rare!", UiKit.SMALL, 100.0)
		rare.label_settings.font_color = colour
		words.append(rare)
	var y := up.y - CHEST_ICON / 2 + 2
	for w in words:
		w.size = Vector2(160, w.label_settings.font_size * 1.25)
		y -= w.size.y
		w.position = Vector2(up.x - 80, y)
		w.pivot_offset = w.size / 2
		layer.add_child(w)
		if calm:
			w.modulate.a = 0.0
			w.create_tween().tween_property(w, "modulate:a", 1.0, 0.15)
		else:
			w.scale = Vector2.ONE * 0.5
			w.create_tween().tween_property(w, "scale", Vector2.ONE, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	# A chest on a top floor lifts its words over the advice box, which steps out of their
	# way until they have gone, as it does for the egg's opening
	var over_tip := false
	if is_instance_valid(hint_panel) and hint_panel.is_visible_in_tree() and tip_holder.modulate.a > 0.5:
		var tip := hint_panel.get_global_rect()
		for w in words:
			if Rect2(w.position, w.size).intersects(tip):
				over_tip = true
		if over_tip:
			tip_holder.create_tween().tween_property(tip_holder, "modulate:a", 0.0, 0.1)
	# The flight to its button
	await _egg_until(start, fly)
	_chest_beat("fly", start)
	if over_tip:
		var tip_back := tip_holder.create_tween()
		tip_back.tween_interval(0.2)
		tip_back.tween_property(tip_holder, "modulate:a", 1.0, 0.2)
	if by_hero:
		hero_label.create_tween().tween_property(hero_label, "modulate:a", 1.0, 0.15)
	var button: Button = power_buttons[item]
	var home := button.get_global_rect().get_center()
	for w in words:
		w.create_tween().tween_property(w, "modulate:a", 0.0, 0.2)
	for part in shown:
		part.create_tween().tween_property(part, "modulate:a", 0.0, 0.15)
	if is_instance_valid(glow):
		glow.create_tween().tween_property(glow, "transparency", 1.0, 0.15)
	var flight := icon.create_tween()
	if calm:
		# It fades out over the chest and in on its button
		flight.tween_property(icon, "modulate:a", 0.0, 0.12)
		flight.tween_callback(func():
			icon.position = home
			icon.scale = Vector2.ONE * unit * 0.6)
		flight.tween_property(icon, "modulate:a", 1.0, 0.12).set_delay(0.11)
	else:
		var from := icon.position
		flight.set_parallel()
		flight.tween_property(icon, "scale", Vector2.ONE * unit * 0.6, 0.35)
		# A low arc: up a little, then down onto the button
		flight.tween_method(func(e: float):
			icon.position = from.lerp(home, e) + Vector2(0, -50.0 * sin(PI * e)), 0.0, 1.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		for k in 4:
			# On the icon's own clock: the flight runs on real time and a timer on game time, so in
			# slow motion a timer outlived the icon and its lambda printed an error
			var mote := icon.create_tween()
			mote.tween_interval(0.06 + 0.07 * k)
			mote.tween_callback(func(): _trail_mote(layer, icon.position))
	await _egg_until(start, fly + 0.35)
	_chest_beat("home", start)
	icon.queue_free()
	_item_lands(item)
	get_tree().create_timer(0.3).timeout.connect(layer.queue_free)
	if is_instance_valid(glow):
		glow.queue_free()


## One gold mote left behind the flying icon, fading as it falls a little
func _trail_mote(layer: CanvasLayer, at: Vector2) -> void:
	var mote := ColorRect.new()
	mote.color = GOLD.lightened(0.3)
	mote.size = Vector2(6, 6)
	mote.position = at - mote.size / 2
	mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(mote)
	var fade := mote.create_tween().set_parallel()
	fade.tween_property(mote, "position:y", mote.position.y + 14.0, 0.3)
	fade.tween_property(mote, "modulate:a", 0.0, 0.3)
	fade.chain().tween_callback(mote.queue_free)


## Gold motes slipping out of the lid's seam
func _chest_motes(at: Vector3, amount: int) -> void:
	var p := _burst(at, Color("ffd23f"), amount, 0.4)
	p.scale_amount_min = 0.4
	p.scale_amount_max = 0.6


## A soft gold glow behind a chest, 1.6 times its width, at nothing until faded in. Its fade
## is the sprite's transparency, and it stands outside the tower, so _dim leaves it alone.
func _chest_glow(chest: Node3D) -> Sprite3D:
	var glow := Sprite3D.new()
	_flat(glow)
	glow.texture = _soft_dot()
	var wide := 1.4
	if chest is Sprite3D:
		wide = chest.texture.get_width() * chest.pixel_size * chest.scale.x
	glow.pixel_size = wide * 1.6 / 64.0
	glow.modulate = Color("ffd23f")
	glow.transparency = 1.0
	level_root.add_child(glow)
	glow.global_position = chest.global_position + Vector3(0, float(chest.get_meta("height", 0.9)) * 0.5, -0.08)
	return glow


## Cuts the closed chest's picture in two along its lid's seam, so the lid can lift a pixel
## on each rattle. Returns the lid.
func _split_lid(chest: Sprite3D) -> Sprite3D:
	var info: Dictionary = char_info["chest"]
	var size := chest.texture.get_size()
	var foot := Vector2(info.size[0] / 2.0, info.pad + info.body_h)
	var seam := float(CHEST_LID_ROWS)
	chest.region_enabled = true
	chest.region_rect = Rect2(0, seam, size.x, size.y - seam)
	chest.offset = Vector2(size.x / 2 - foot.x, (foot.y - seam) - (size.y - seam) / 2)
	var lid := Sprite3D.new()
	_flat(lid)
	lid.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lid.texture = chest.texture
	lid.pixel_size = chest.pixel_size
	lid.region_enabled = true
	lid.region_rect = Rect2(0, 0, size.x, seam)
	lid.offset = Vector2(size.x / 2 - foot.x, foot.y - seam / 2)
	lid.modulate = chest.modulate
	lid.set_meta("tint", chest.get_meta("tint", Color.WHITE))
	lid.position = Vector3(0, 0, 0.001)
	chest.add_child(lid)
	return lid


## The chest stands open: its open picture takes the closed one's place, at once or, with
## `fade`, in a 0.1 s cross-fade. Returns the open chest.
func _chest_swap(option: Dictionary, fade: bool) -> Node3D:
	var old: Node3D = option.node
	var opened: Dictionary = option.cell.duplicate()
	opened.opened = true
	var node := _thing(opened, 0.0, 1.0)
	node.position = old.position
	node.set_meta("base_y", old.position.y)
	old.get_parent().add_child(node)
	if fade and node is GeometryInstance3D and old is GeometryInstance3D:
		node.transparency = 1.0
		var swap := node.create_tween().set_parallel()
		swap.tween_property(node, "transparency", 0.0, 0.1)
		swap.tween_property(old, "transparency", 1.0, 0.1)
		swap.chain().tween_callback(old.queue_free)
	else:
		old.queue_free()
	option.node = node
	_empty_label(option.label)
	return node


## A power-up from a chest, whose key goes in `opened_chests` so it pays once a climb. Its
## button counts it when the icon lands (_item_lands).
func _gain_item(id: String, chest: String) -> void:
	items[id] = int(items.get(id, 0)) + 1
	opened_chests[chest] = true
	chest_pending[id] = int(chest_pending.get(id, 0)) + 1
	_show_powers()


## A chest's icon lands on its button: the button pops and shows the new count.
func _item_lands(id: String) -> void:
	chest_pending[id] = maxi(0, int(chest_pending.get(id, 0)) - 1)
	_show_powers()
	_sfx("click")
	_buzz(15)
	var button: Button = power_buttons[id]
	var tween := create_tween()
	tween.tween_property(button, "scale", Vector2.ONE * 1.3, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", Vector2.ONE, 0.18)


func _spend(id: String) -> void:
	items[id] = int(items[id]) - 1
	if id != "rewind":
		var spent := _spent_here()
		spent[id] = int(spent.get(id, 0)) + 1
		progress.spent = spent
	_show_powers()


## The button wags to say no.
func _refuse(id: String) -> void:
	_sfx("refuse")
	var button: Button = power_buttons[id]
	var tween := create_tween()
	for turn in [0.2, -0.2, 0.12, 0.0]:
		tween.tween_property(button, "rotation", turn, 0.06)


## A tap on a power-up button. Boss levels lock them all.
func _use_power(id: String) -> void:
	if card.visible or state.is_empty() or busy:
		return
	if not state.won and Rules.is_boss_level(level_number):
		_refuse(id)
		_say("Power-ups are locked on a boss level.")
		return
	if int(items.get(id, 0)) <= 0:
		_refuse(id)
		_say("No %s left. Chests hold more." % POWER_NAMES[id])
		return
	if not taught.has(id):
		taught[id] = true
		_save()
		_show_card(POWER_NAMES[id], POWER_TIPS[id], "Use it", _use_power.bind(id), "Not now")
		return
	match id:
		"hint": _use_hint()
		"rewind": _use_rewind()
		"bomb": _use_bomb()
		"shockwave": _use_shockwave()


## Hint: a gold disc glows on the floor under the first thing to take in a winning order,
## as in the web game. Tuan did not like a ring drawn round the enemy, 2026-10-01. It costs
## nothing when no order wins from here.
func _use_hint() -> void:
	if is_instance_valid(hint_marker):
		_refuse("hint")
		return
	# A tower with only its chest left needs no Hint: the tap is free (full audit, R4)
	var plan := Rules.plan_tower(state)
	if not plan.is_empty() and Rules.only_chests(plan.rooms):
		_refuse("hint")
		_say("Only the chest is left. Tap it.")
		return
	var move := Rules.next_move(state)
	if move.is_empty():
		_refuse("hint")
		# In words too, since the pulse on Restart is at the other end of the screen
		if int(items.get("rewind", 0)) > 0 and not Rules.is_boss_level(level_number):
			_say("No way to win from here. Rewind starts the level over, free.")
		else:
			_say("No way to win from here. Tap Restart to try again.")
		_warn_if_lost()
		return
	_place_hint(move)
	_sfx("hint")
	progress.hint = true
	_spend("hint")
	_commit()


## The Hint's disc, under the option a move takes.
func _place_hint(move: Dictionary) -> void:
	var option: Dictionary = rooms[move.t][move.f].options[move.side]
	var node: Node3D = option.node
	# A little wider than what stands on it, so it shows on both sides
	var across: float = node.get_meta("height") * node.scale.y * 0.9
	if node is Sprite3D:
		across = node.texture.get_width() * node.pixel_size * node.scale.x
	# A little wider since 2026-10-05, since what stands on it hid most of it (QA,
	# 2026-10-03), but kept inside the room
	var wide: float = clampf(across * 1.45 / 2.0, 0.7, 1.35)
	hint_marker = Sprite3D.new()
	_flat(hint_marker)
	hint_marker.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	hint_marker.texture = _disc_texture()
	hint_marker.pixel_size = 2.0 / hint_marker.texture.get_width()
	# On the floor, behind the enemy's feet and in front of the room
	hint_marker.position = Vector3(node.position.x, rooms[move.t][move.f].anchor.y + 0.08, node.position.z - 0.015)
	# Gold. It was (2.4, 1.9, 0.7) until 2026-10-05, which the glow made gold on the desktop,
	# but the web build has no glow and clips it to a pale cream.
	hint_marker.modulate = Color(1.3, 0.92, 0.18, 1.0)
	# The oval is drawn squashed, so its pixels stay square
	hint_marker.scale = Vector3(wide, wide, 1)
	level_root.add_child(hint_marker)
	# The disc breathes, unless motion is reduced, when it glows steady. It no longer fades
	# below two thirds, where it was hard to see.
	if not reduce_motion:
		var pulse := hint_marker.create_tween().set_loops()
		pulse.tween_property(hint_marker, "modulate:a", 0.65, 0.45).set_trans(Tween.TRANS_SINE)
		pulse.tween_property(hint_marker, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _clear_hint() -> void:
	if is_instance_valid(hint_marker):
		hint_marker.queue_free()
	hint_marker = null


## Rewind: starts the level over and costs no heart. Until 2026-10-01 it went back to the
## start of the open tower, which could not undo a mistake made in an earlier tower. Tuan
## got stuck that way on level 60 and asked for this instead: "rewind will rewind the
## entire level not just one tower because it makes it so way more complicated".
func _use_rewind() -> void:
	if state.dead or state.won:
		_refuse("rewind")
		return
	var fresh := _fresh_state()
	if state.cleared == fresh.cleared:
		_refuse("rewind")
		_say("Nothing to rewind yet. Take a room first.")
		return
	_spend("rewind")
	_sfx("rewind")
	# The level goes back to its start, and so does everything spent on it, Tuan's call on
	# 2026-10-02 after a Bomb he used stayed gone. Power-ups taken from its chest stay, since
	# the chest stays open. A Hint is not given back: what it showed cannot be unseen, and
	# getting it back "feels like a cheat", Tuan, 2026-10-02.
	var spent := _spent_here()
	for id in spent:
		if id != "hint":
			items[id] = int(items.get(id, 0)) + int(spent[id])
	progress.spent = {}
	_show_powers()
	state = fresh
	hero_at = {}
	tip_reserve = _advice_height(level_hint)
	_say(level_hint, level_number <= TEACHING_LEVELS)
	_flash_screen()
	_show_level()
	_keep_progress()


## The moment no order of play can win the level any more, Restart beside the hearts pulses,
## and so does Rewind if there is one to hand, instead of letting the player find out
## towers later, Tuan's call on 2026-10-01. Until 2026-10-02 a line said so, or a card
## offered to start over; Tuan asked for no words, only the button.
func _warn_if_lost() -> void:
	if state.dead or state.won or not Rules.next_move(state).is_empty():
		return
	_pulse(restart_button)
	if int(items.get("rewind", 0)) > 0 and not Rules.is_boss_level(level_number):
		_pulse(power_buttons.rewind)


## Draws the eye to a button: it swells three times, or with Reduce motion, it brightens.
func _pulse(button: Control) -> void:
	button.pivot_offset = button.size / 2
	var tween := create_tween()
	for i in 3:
		if reduce_motion:
			tween.tween_property(button, "modulate", Color(1.8, 1.6, 1.0), 0.2)
			tween.tween_property(button, "modulate", Color.WHITE, 0.3)
		else:
			tween.tween_property(button, "scale", Vector2.ONE * 1.3, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.tween_property(button, "scale", Vector2.ONE, 0.18)


## Restart asks first, since it costs a heart. Before the first room is taken there is
## nothing to start over, so it only shakes.
func _ask_restart() -> void:
	if busy or card.visible or state.is_empty() or state.dead or state.won:
		return
	_sfx("click")
	if state.cleared == _fresh_state().cleared:
		restart_button.pivot_offset = restart_button.size / 2
		var shake_it := create_tween()
		for side in [-0.25, 0.25, 0.0]:
			shake_it.tween_property(restart_button, "rotation", side, 0.06)
		return
	_say("")
	var left := "This is your last heart." if hearts <= 1 else "You have %d hearts." % hearts
	_show_card("Restart?", "Start this level again\nfor 1 heart.\n" + left, "Restart", _give_up, "Keep playing")


## Starts a lost level over for a heart. The last heart brings the out-of-hearts choice.
func _give_up() -> void:
	_lose_heart()
	if hearts <= 0:
		_out_of_hearts()
		return
	load_level()


## Bomb: clears the open tower the best way possible.
func _use_bomb() -> void:
	var plan := Rules.plan_tower(state)
	if plan.is_empty():
		_refuse("bomb")
		return
	# A tower with only its chest left is refused, since a tap takes the chest for free
	# (QA 2026-10-03, #24)
	if Rules.only_chests(plan.rooms):
		_refuse("bomb")
		_say("Only the chest is left. Tap it.")
		return
	await _blast("bomb", [{ "t": state.tower, "rooms": plan.rooms }], func(): return Rules.bomb(state))


## Shockwave: clears every tower left, which wins the level.
func _use_shockwave() -> void:
	var plan := Rules.plan_level(state)
	if plan.is_empty():
		_refuse("shockwave")
		return
	await _blast("shockwave", plan.towers, func(): return Rules.shockwave(state))


## Plays a Bomb or a Shockwave. The Bomb is thrown into the tower and goes off; the tower
## shudders, and room by room enemies fall, potions and gems are taken, traps break and
## chests open. The power-up is spent only once the blast has played, and saved with the
## blast's result and its chests' power-ups.
func _blast(id: String, blasted: Array, apply: Callable) -> void:
	busy = true
	_clear_hint()
	_say("")
	var before: int = state.power
	# The Wave hits every tower at once, Tuan on 2026-10-05: "it's like a major impact and
	# it's not like destroy tower by tower but like destroy all towers at the same time"
	if id == "shockwave":
		await _wave(blasted)
	else:
		for tower in blasted:
			# The view centres each tower before its blast, so the whole of it shows. Until
			# 2026-10-05 it framed it as the next tower over, half off the screen (QA, 2026-10-03).
			if view != "all" and _portrait():
				look_x = _tower_x(tower.t)
				_frame_view()
				var waited := 0.0
				while absf(cam_now.x - cam_target.x) > 0.2 and waited < 0.7:
					await get_tree().process_frame
					waited += get_process_delta_time()
			_dim(tower.t, Color.WHITE, 0.2)
			var floors: Array = towers[tower.t].floors
			var middle := Vector3(_tower_x(tower.t), (floors[0].feet + floors[-1].rect.end.y) / 2, _tower_z(tower.t) + 1.0)
			if id == "bomb":
				# The Bomb's sound opens with 0.86 seconds of fuse, as long as the throw and the
				# fuse here, so it starts with the throw and its bang lands on the blast. Until
				# 2026-10-02 it started at the blast, and the bang came after the enemies' cries.
				_sfx("bomb")
				await _throw_bomb(middle)
			else:
				_sfx("shockwave")
			_explode(middle)
			_rumble(tower.t, 0.7 + 0.16 * tower.rooms.size())
			await _wait(0.18)
			for r in tower.rooms:
				_blast_room(tower.t, r)
				await _wait(0.16)
			await _wait(0.3)
	_spend(id)
	var result: Dictionary = apply.call()
	if result.won:
		_record_win()
	else:
		_keep_progress()
	_float_by_hero("+" + Rules.format_power(state.power - before), LABEL.win)
	await _count_up(before, state.power)
	_refresh_labels()
	if result.won:
		await _win()
		return
	_sfx("gate")
	if look_x != null:
		_set_view("focus")
	_open_tower(state.tower)
	busy = false
	_warn_if_lost()


## One room a Bomb or the Wave takes: its enemy falls, its potion, gem or chest is taken, or
## its trap breaks, and the gate to the other side of a fork closes.
func _blast_room(t: int, r: Dictionary) -> void:
	var room: Dictionary = rooms[t][r.f]
	var option: Dictionary = room.options[r.side]
	if room.fork:
		_close_gate(room, 1 - r.side)
		var other: Dictionary = room.options[1 - r.side]
		_vanish(other.node, other.label)
	var at: Vector3 = option.node.position + Vector3(0, 0.4, 0.3)
	match r.effect:
		"kill":
			_hit(option.node, Color("fff2c0"))
			_falls(option.node, option.label)
		"take":
			if r.cell.kind == "chest":
				# A chest opened before gives nothing again, as a move into it does
				_open_chest(option, "" if r.cell.get("opened", false) else r.cell.item, _chest_key(t, r.f))
			else:
				_blast_sfx(r.cell.kind)
				_burst(at, BURST.get(r.cell.kind, Color.WHITE), 22)
				_vanish(option.node, option.label)
		_:
			_blast_sfx(r.cell.kind)
			_burst(at, Color("8a8494"), 16)
			_vanish(option.node, option.label)


## The Wave: the view steps back to show the whole level, a purple glow gathers round the
## hero, and the blast goes off in every tower at once. One ring sweeps out from the hero
## across the level, every tower shakes, and every room left is taken together.
func _wave(blasted: Array) -> void:
	if _portrait() and view != "all":
		_set_view("all")
		var waited := 0.0
		while (cam_now - cam_target).length() > 0.3 and waited < 0.9:
			await get_tree().process_frame
			waited += get_process_delta_time()
	var centre := hero.position + Vector3(0, 1.0, 0.4)
	_sfx("shockwave")
	# The charge: purple light gathers round the hero
	if not reduce_motion:
		_burst(centre, Color("b77dff"), 30, 0.6)
		_shockwave(centre, 0.0)
		await _wait(0.35)
	# The impact, everywhere at once
	_flash_screen()
	_buzz(150)
	shake = 1.4
	# Two purple shock rings sweep out from the hero over the whole screen, drawn smooth on
	# the screen: a pixel ring blown up that far turned into white blocks
	var screen := get_viewport().get_visible_rect().size
	var from := camera.unproject_position(centre)
	var overlay := CanvasLayer.new()
	overlay.layer = 3
	add_child(overlay)
	var tint := ColorRect.new()
	tint.color = Color(0.55, 0.3, 0.95, 0.0 if reduce_motion else 0.35)
	tint.size = screen
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(tint)
	var fade := overlay.create_tween()
	fade.tween_property(tint, "color:a", 0.0, 0.5)
	var far := screen.length() * 1.1
	for k in 2:
		var shock := Control.new()
		shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shock.set_meta("r", 0.0)
		shock.draw.connect(func():
			var r: float = shock.get_meta("r")
			# Nothing at a size of nothing, as the egg's ring
			if r > 8.0:
				var a := 1.0 - r / far
				shock.draw_arc(from, r, 0.0, TAU, 96, Color(0.72, 0.45, 1.0, 0.8 * a), 36.0 - 12.0 * k)
				shock.draw_arc(from, r, 0.0, TAU, 96, Color(1, 1, 1, a), 8.0))
		overlay.add_child(shock)
		var sweep := overlay.create_tween()
		sweep.tween_interval(0.1 * k)
		sweep.tween_method(func(r: float):
			shock.set_meta("r", r)
			shock.queue_redraw(), 0.0, far, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	get_tree().create_timer(0.9).timeout.connect(overlay.queue_free)
	for tower in blasted:
		var floors: Array = towers[tower.t].floors
		var middle := Vector3(_tower_x(tower.t), (floors[0].feet + floors[-1].rect.end.y) / 2, _tower_z(tower.t) + 1.0)
		_burst(middle, Color("b77dff"), 40, 2.4)
		_burst(middle, Color("ffffff"), 24, 2.8)
		_burst(middle, Color("3a3440"), 20, 1.3)
		_shockwave(middle, 0.05)
		_rumble(tower.t, 1.1)
		# Each tower flashes purple and fades back
		_dim(tower.t, Color(1.6, 1.1, 2.2))
		_dim(tower.t, Color.WHITE, 0.6)
	await _wait(0.15)
	for tower in blasted:
		for r in tower.rooms:
			_blast_room(tower.t, r)
	await _wait(0.9)


## A potion, gem or trap taken by a blast makes the sound a move into it makes, 4 dB
## quieter and a little higher or lower each time. The rooms go 0.16 seconds apart, so a
## blast through a full tower stays a quick run of small sounds under the bang. Until
## 2026-10-05 a blast's pickups and traps made no sound.
func _blast_sfx(kind: String) -> void:
	_sfx(PICKUP_SOUND.get(kind, "potion"), -4.0, randf_range(0.92, 1.08))


## The Bomb flies up from its button in an arc, turning over, and lands in the middle of
## the tower. Its fuse burns for a moment, the bomb swelling twice, before it goes off.
func _throw_bomb(to: Vector3) -> void:
	var button: Button = power_buttons.bomb
	var from := camera.project_position(button.global_position + button.size / 2, camera.position.z - to.z)
	# 26 art pixels over the hero's 39, so its pixels match his. It was 1.1 metres until
	# 2026-10-05, a little small.
	var bomb := _character("bomb", 1.233 / CHARACTER_H)
	bomb.get_child(0).visible = false
	bomb.offset.y -= bomb.texture.get_height() / 2.0
	bomb.position = from
	add_child(bomb)
	var flight := create_tween()
	flight.tween_method(func(e: float):
		var p := from.lerp(to, e)
		p.y += sin(e * PI) * 2.2
		bomb.position = p
		bomb.rotation.z = -e * TAU, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await flight.finished
	var fuse := create_tween()
	for i in 2:
		fuse.tween_property(bomb, "scale", Vector3.ONE * 1.3, 0.09)
		fuse.tween_property(bomb, "scale", Vector3.ONE, 0.09)
	await fuse.finished
	bomb.queue_free()


## The blast: a flash, fire and smoke thrown out from the middle, and two rings of light.
func _explode(at: Vector3) -> void:
	_flash_screen()
	_buzz(80)
	shake = 0.9
	_burst(at, Color("ff8a2a"), 44, 2.2)
	_burst(at, Color("ffe066"), 30, 2.8)
	_burst(at, Color("3a3440"), 28, 1.3)
	_shockwave(at, 0.0)
	_shockwave(at, 0.1)


## The tower shudders so the player sees which one the blast took: it jitters sideways and
## settles, and dust drops from every floor. Tuan asked for the rumble on 2026-10-01.
func _rumble(t: int, seconds: float) -> void:
	var group: Node3D = towers[t].group
	var tween := group.create_tween()
	tween.tween_method(func(left: float):
		group.position.x = 0.0 if reduce_motion else sin(clock * 75.0) * 0.08 * left, 1.0, 0.0, seconds)
	tween.tween_callback(func(): group.position.x = 0.0)
	for floor in towers[t].floors:
		for side in [-1.0, 1.0]:
			_burst(Vector3(_tower_x(t) + side * randf_range(0.4, 1.4), floor.feet + 2.0, _tower_z(t) + 0.4), Color("b8ab98"), 5, 0.3)


## A gold oval with a brighter rim, laid flat under whatever the Hint points at, in pixels
## like the other effects: art/tools/pixel_effects.py. It was a smooth disc until 2026-10-02.
func _disc_texture() -> Texture2D:
	if disc_texture == null:
		disc_texture = load("res://sprites/fx/disc.png")
	return disc_texture


# ---------- settings ----------

## Holds a sound SOUND_DUCK_DB under its own loudness for `seconds`, then lets it back up.
## Its own loudness is kept on the player when it starts, and a new dip replaces the one
## before. Until 2026-10-05 a dip started from the sound's loudness at that moment, so a
## second dip inside 0.3 seconds came back to the first dip's level and left the sound
## 8 dB down, at every death.
func _duck(player: AudioStreamPlayer, seconds: float) -> void:
	var back_to: float = player.get_meta("base", player.volume_db)
	if player.has_meta("duck") and is_instance_valid(player.get_meta("duck")):
		player.get_meta("duck").kill()
	player.volume_db = back_to - SOUND_DUCK_DB
	var tween := create_tween()
	tween.tween_interval(seconds)
	tween.tween_property(player, "volume_db", back_to, 0.12)
	player.set_meta("duck", tween)


## Plays a sound effect from res://sounds, a few decibels quieter or louder with `db` and
## higher or lower with `pitch`. The sounds were made with ElevenLabs on 2026-10-02, four
## takes of each, and Tuan picked one of each by ear. A sound not made yet stays silent.
## It follows audio/SOUND_RULES.md, which Tuan agreed on 2026-10-02: a sound's level sets
## how loud it is, a level 1 sound holds the others down for a moment, and a sound cannot
## start twice at once.
func _sfx(name: String, db := 0.0, pitch := 1.0) -> void:
	# A hidden page plays nothing new, or a sound that started then would play on
	if sound_volume <= 0.0 or page_hidden:
		return
	var now := Time.get_ticks_msec()
	if now - int(sound_last.get(name, -1000)) < SOUND_REPEAT_MS:
		return
	sound_last[name] = now
	if not sounds.has(name):
		var path := "res://sounds/%s.mp3" % name
		sounds[name] = load(path) if ResourceLoader.exists(path) else null
		# An empty sound plays as silence on a computer, but in a browser it throws, which
		# stopped every button that clicks. The click was empty until 2026-10-02.
		if sounds[name] != null and sounds[name].get_length() < 0.01:
			push_warning("Sound %s is empty" % name)
			sounds[name] = null
	if sounds[name] == null:
		return
	var level: int = SOUND_LEVEL.get(name, 2)
	if level > 1:
		sound_starts = sound_starts.filter(func(t: int): return now - t < SOUND_BURST_MS)
		if sound_starts.size() >= SOUND_BURST:
			return
		sound_starts.append(now)
	if sound_players.is_empty():
		for i in SOUND_PLAYERS:
			var player := AudioStreamPlayer.new()
			add_child(player)
			sound_players.append(player)
	# A free player first, then one playing a quieter sound. A loud sound still playing is
	# never cut: the Wave's 8th room sound stopped its boom 0.65 s in.
	var player: AudioStreamPlayer = null
	for pass_ in 2:
		for i in sound_players.size():
			var p: AudioStreamPlayer = sound_players[(sound_next + i) % sound_players.size()]
			if not p.playing or (pass_ == 1 and int(p.get_meta("level", 2)) > 1):
				player = p
				sound_next = (sound_players.find(p) + 1) % sound_players.size()
				break
		if player != null:
			break
	if player == null:
		return
	var base: float = db + linear_to_db(sound_volume)
	if player.has_meta("duck") and is_instance_valid(player.get_meta("duck")):
		player.get_meta("duck").kill()
	player.stream = sounds[name]
	player.volume_db = base
	player.pitch_scale = pitch
	player.set_meta("level", level)
	player.set_meta("base", base)
	if level == 1:
		# The quieter sounds already playing step down, and come back after the window
		sound_duck_until = now + SOUND_DUCK_MS
		for other in sound_players:
			if other != player and other.playing and int(other.get_meta("level", 2)) > 1:
				_duck(other, SOUND_DUCK_MS / 1000.0)
	elif now < sound_duck_until:
		_duck(player, (sound_duck_until - now) / 1000.0)
	player.play()


## The track for level n: one for each chapter of 25 levels, from morning to night, and
## the boss track on 25, 50, 75 and 100. From Cristian Escalona's free Orchestral Music Pro,
## picked by Tuan on 2026-10-07 to replace the ElevenLabs music (audio/SOURCES.md).
func _music_for(n: int) -> String:
	if Rules.is_boss_level(n):
		return "boss"
	return "chapter%d" % clampi(ceili(maxi(n, 1) / 25.0), 1, 4)


## Starts level n's track, fading out the one before, unless it is already playing. With
## the Music slider at 0 nothing plays; until 2026-10-05 the music went on at -86 dB.
func _play_music(n: int) -> void:
	var track := _music_for(n)
	if music == null:
		music = AudioStreamPlayer.new()
		# Mixed by the engine, so it loops sample by sample. As a web "sample" the browser
		# restarted the track after each end, with a gap (full audit 2026-10-06, AU3).
		music.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(music)
	if track == music_track and music.playing:
		return
	var path := "res://music/%s.mp3" % track
	if not ResourceLoader.exists(path):
		return
	music_track = track
	if music_volume <= 0.0:
		music.stop()
		return
	var stream: AudioStreamMP3 = load(path)
	stream.loop = true
	var tween := _music_fade()
	if music.playing:
		tween.tween_method(_set_music_dip, music_dip, -40.0, 0.6)
	music_next = stream
	tween.tween_callback(_start_next_track)
	tween.tween_method(_set_music_dip, -40.0, 0.0, 0.8)


## Swaps in the track waiting for the fade out.
func _start_next_track() -> void:
	if music_next == null:
		return
	music.stream = music_next
	music_next = null
	_set_music_dip(-40.0)
	music.play()


## Stops the music fade under way and returns a new one. A fade cut off before its track
## came in swaps the track in now, so the right track still plays.
func _music_fade() -> Tween:
	if music_tween != null and music_tween.is_valid():
		music_tween.kill()
	_start_next_track()
	music_tween = create_tween()
	return music_tween


func _set_music_dip(db: float) -> void:
	music_dip = db
	if music != null:
		music.volume_db = _music_db() + music_dip


func _music_db() -> float:
	return linear_to_db(maxf(music_volume, 0.0001)) - 6.0


## The Music slider moved: the music follows it, stops at 0 and starts again above it.
func _music_slider_moved() -> void:
	if music == null:
		return
	if music_volume <= 0.0:
		if music_tween != null and music_tween.is_valid():
			music_tween.kill()
		music_next = null
		music.stop()
	elif not music.playing:
		_play_music(level_number)
	else:
		_set_music_dip(music_dip)


## Quiets the music for `seconds`, so a fanfare or sting is heard over it.
func _duck_music(seconds: float) -> void:
	if music == null or not music.playing:
		return
	var tween := _music_fade()
	tween.tween_method(_set_music_dip, music_dip, -14.0, 0.2)
	tween.tween_interval(seconds)
	tween.tween_method(_set_music_dip, -14.0, 0.0, 1.0)


## A short buzz on phones that can, unless the player turned vibration off.
func _buzz(milliseconds: int) -> void:
	if vibrate_on:
		Input.vibrate_handheld(milliseconds)


## Reduce motion stills what moves by itself and keeps what the player causes: no screen
## shake, no flashes, no zoom on the boss or the win, and grass that stands still.
func _apply_motion() -> void:
	grass_material.set_shader_parameter("sway_angle", 0.0 if reduce_motion else 50.0)
	grass_material.set_shader_parameter("flutter_angle", 0.0 if reduce_motion else 10.0)
	if is_instance_valid(air):
		air.visible = not reduce_motion
		air.emitting = not reduce_motion
	if boss_bar != null:
		boss_bar.calm = reduce_motion


## The settings card: three switches for now, opened by the gear in the top bar. A dark
## sheet behind it takes every tap, so the game waits while it is open.
func _build_settings(layer: CanvasLayer, theme: Theme) -> void:
	settings_sheet = ColorRect.new()
	settings_sheet.color = Color(0.04, 0.03, 0.06, 0.6)
	settings_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	settings_sheet.visible = false
	layer.add_child(settings_sheet)
	var holder := MarginContainer.new()
	settings_sheet.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := _pill()
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	# As wide as the holder's 390 less its margins. At 370 it pushed the holder 12 past the
	# screen, and the card sat 6 points right of the middle until 2026-10-30.
	panel.custom_minimum_size.x = 358
	settings_panel = panel
	holder.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	panel.add_child(outer)
	outer.add_child(UiKit.title("Settings"))
	outer.add_child(UiKit.divider())
	# The switches and sliders scroll on a short screen, under the title and over Done
	var scroll := ScrollContainer.new()
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A gap on the right for the scroll bar, which lay over the switches' edges before
	# 2026-10-07 on a short screen
	var beside_bar := MarginContainer.new()
	beside_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# 10, and the bar's own 4 that the ScrollContainer keeps for it, so the widest row just fits
	beside_bar.add_theme_constant_override("margin_right", 10)
	beside_bar.add_child(box)
	scroll.add_child(beside_bar)
	_keep_fitted(holder, scroll)
	var rows := [
		["Screen shake", func(): return shake_on, func(): shake_on = not shake_on],
		["Vibration", func(): return vibrate_on, func():
			vibrate_on = not vibrate_on
			_buzz(20)],
		["Reduce motion", func(): return reduce_motion, func():
			reduce_motion = not reduce_motion
			_apply_motion()],
		# Moves into rooms at double speed (2B, 2026-10-29). "Fast play", the producer's
		# call of 2026-10-29, since every other row is a clear word or two.
		["Fast play", func(): return fast_on, func(): fast_on = not fast_on],
		["Number plates", func(): return label_style == "plates", func():
			label_style = "icons" if label_style == "plates" else "plates"
			_apply_plates()],
		["Hero", func(): return true, _open_hero_picker, ["Change", ""]],
		# Outfits and slash colours, 3B
		["Looks", func(): return true, _open_looks, ["Change", ""]],
	]
	for row in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 18)
		var name := Label.new()
		name.text = row[0]
		name.custom_minimum_size = Vector2(170, 0)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name)
		var switch := Button.new()
		switch.custom_minimum_size = Vector2(80, TAP_MIN)
		switch.focus_mode = Control.FOCUS_NONE
		# A switch shows On or Off on its plate; the hero row names the hero instead
		var show := func():
			var on: bool = row[1].call()
			if row.size() > 3:
				switch.text = row[3][0] if on else row[3][1]
				UiKit.dark_button(switch)
				return
			switch.text = "On" if on else "Off"
			UiKit.toggle(switch, on)
		switch.pressed.connect(func():
			_sfx("click")
			row[2].call()
			_save()
			show.call())
		if row.size() > 3:
			switch.custom_minimum_size.x = 112
		show.call()
		line.add_child(switch)
		box.add_child(line)
	# How loud the sounds and the music are. Letting go of the Sounds slider plays a sound
	# at the new level; the music follows its slider as it moves.
	var sliders := [
		["Sounds", sound_volume, func(v: float): sound_volume = v, func(): _sfx("hit")],
		["Music", music_volume, func(v: float):
			music_volume = v
			_music_slider_moved(), func(): pass],
	]
	for row in sliders:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 18)
		var name := Label.new()
		name.text = row[0]
		name.custom_minimum_size = Vector2(120, 0)
		line.add_child(name)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.1
		slider.value = row[1]
		slider.custom_minimum_size = Vector2(150, TAP_MIN)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_NONE
		# A dark track 16 points tall, gold up to the knob, and the warm knob
		var track := UiKit.nine("toggle-off", 4)
		var filled := UiKit.nine("toggle-on", 4)
		for plate: StyleBoxTexture in [track, filled]:
			plate.content_margin_top = 8
			plate.content_margin_bottom = 8
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", filled)
		slider.add_theme_stylebox_override("grabber_area_highlight", filled)
		slider.add_theme_icon_override("grabber", load("res://sprites/ui/knob-warm.png"))
		slider.add_theme_icon_override("grabber_highlight", load("res://sprites/ui/knob-warm-held.png"))
		slider.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slider.value_changed.connect(row[2])
		slider.drag_ended.connect(func(_changed: bool):
			_save()
			row[3].call())
		line.add_child(slider)
		box.add_child(line)
	# Story, credits, privacy and help: two rows of two, since the body size's words do not fit
	# four across
	var about_row := GridContainer.new()
	about_row.columns = 2
	about_row.add_theme_constant_override("h_separation", 10)
	about_row.add_theme_constant_override("v_separation", 10)
	for item in [["Story", func(): _open_story_list(layer, theme)], ["Credits", func(): credits_sheet.visible = true], ["Privacy", func(): privacy_sheet.visible = true], ["Help", _email_support]]:
		var link := Button.new()
		link.text = item[0]
		link.custom_minimum_size = Vector2(0, TAP_MIN)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.focus_mode = Control.FOCUS_NONE
		UiKit.dark_button(link)
		link.pressed.connect(func():
			_sfx("click")
			item[1].call())
		about_row.add_child(link)
	box.add_child(about_row)
	var close := _done_button()
	close.pressed.connect(func():
		_sfx("click")
		settings_sheet.visible = false)
	outer.add_child(close)
	# The version and the player's code, small, for a player writing in for help
	var about := Label.new()
	about.text = "Version %s   Player %s" % [ProjectSettings.get_setting("application/config/version", "0"), player_id]
	UiKit.words(about, UiKit.SMALL, UiKit.C_SECOND)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(about)


## A narrower card opened from Settings hides Settings' panel, whose frame and scroll bar stood
## as a dim strip on each side of it until 2026-10-30.
func _settings_behind() -> void:
	if not is_instance_valid(settings_panel):
		return
	settings_panel.visible = not (hero_picker.visible or looks_sheet.visible or credits_sheet.visible
		or privacy_sheet.visible or licences_sheet.visible or (is_instance_valid(story_sheet) and not story_sheet.is_queued_for_deletion()))


## The first thing a new player sees, and what Settings opens to change hero: the boy and
## the girl side by side, tap one to play as them. A dark sheet behind takes every tap until
## then. Both are drawn at the same scale, so they stand the same height, Tuan's call on
## 2026-10-02, and the one chosen has a bright frame.
func _build_hero_picker(layer: CanvasLayer, theme: Theme) -> void:
	hero_picker = ColorRect.new()
	hero_picker.color = Color(0.04, 0.03, 0.06, 0.75)
	hero_picker.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_picker.visible = false
	layer.add_child(hero_picker)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero_picker.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	var style := _pill()
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiKit.title("Choose your hero"))
	box.add_child(UiKit.divider())
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 16)
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(pair)
	var choices := [["boy", "hero", "Boy"], ["girl", "heroine", "Girl"]].filter(func(c): return char_info.has(c[1]))
	# One scale for both, the largest whole number of times each fits a picture box 122 by
	# 190, so the small pixel sprites are blown up with every art pixel the same size
	var scale := 99.0
	for choice in choices:
		var size: Vector2 = load("res://sprites/chars/%s.png" % choice[1]).get_size()
		scale = minf(scale, minf(122.0 / size.x, 190.0 / size.y))
	scale = maxf(1.0, floorf(scale))
	for choice in choices:
		var button := Button.new()
		button.custom_minimum_size = Vector2(150, 250)
		button.focus_mode = Control.FOCUS_NONE
		hero_buttons[choice[0]] = button
		# The picture in a box of its own, so both names sit on the same line
		var inside := VBoxContainer.new()
		inside.set_anchors_preset(Control.PRESET_FULL_RECT)
		inside.offset_top = 16
		inside.offset_bottom = -12
		inside.offset_left = 14
		inside.offset_right = -14
		inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(inside)
		var picture := TextureRect.new()
		picture.texture = _hero_texture(choice[1])
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_SCALE
		picture.custom_minimum_size = picture.texture.get_size() * scale
		# Feet on the same line, just above the name
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(picture)
		var name := Label.new()
		name.text = choice[2]
		UiKit.words(name, UiKit.TITLE, UiKit.C_TITLE)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inside.add_child(name)
		button.pressed.connect(func():
			_sfx("click")
			var first := hero_kind == ""
			_set_hero(choice[0])
			hero_picker.visible = false
			# On a first start the story begins, and the level's advice, which faded behind
			# the picker, comes again
			if first:
				if level_number == 1:
					await _story("intro")
				_say_opening())
		pair.add_child(button)
	var note := Label.new()
	note.text = "You can switch in Settings at any time."
	UiKit.words(note, UiKit.BODY, UiKit.C_SECOND)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size.x = 316
	box.add_child(note)


## Who and what made the game. The CC BY licence of Dylearn's grass asks for the credit
## and a link to the licence, and the FreeType licence, inside Godot, for its line; the
## rest are thanks.
const CREDITS := """Made by Tuan Nguyen

Characters, the egg and the story pictures drawn with GPT Image 2 and GPT Image 2.5, and cut out with Qwen Image 2.1
Towers and rooms built in Blender
Sound effects made with ElevenLabs
Music by Cristian Escalona (VGComposer), from Orchestral Music Pro

Grass assets by Dylearn (github.com/DylearnDev), recoloured, under CC BY 4.0
creativecommons.org/
licenses/by/4.0

Textures, models and sky from Poly Haven, under CC0, by Rob Tuytel, Guillaume Monsergent, Amal Kumar, Sơn Nguyễn, Rico Cilliers, Charlotte Baglioni, James Ray Cock, Josh Dean, Ulan Cabanilla, Kuutti Siitonen, Kless Gyzen, Greg Zaal and Jarod Guest

Baloo 2 by the Baloo 2 Project Authors, Jersey 10 by the Soft Type Project Authors, Bubble Sans by the Bubble Sans Project Authors and Bangers by the Bangers Project Authors, under the SIL Open Font License

Made with the Godot Engine, under the MIT licence
godotengine.org/license
Every licence in full is under Licences below.
Portions of this software are copyright © 2026 The FreeType Project (www.freetype.org). All rights reserved."""


## What the game keeps about a player, and the terms of playing it. The game keeps
## nothing anywhere but on the player's own device, as of 2026-10-02: no accounts, no ads,
## no tracking. Change this before anything that sends data is added.
const PRIVACY := """Spire Eater keeps your progress, settings and power-ups on this device only. It has no accounts, no tracking and no ad networks, and it sends nothing over the internet. Your player code is made at random on this device, so we can find your message if you write to us.

The game is free to play. You may play it for your own fun. Please do not copy, sell or share its art, sounds or music on their own.

Questions: contact@tuanopoly.com"""
## The iPhone app's version from 1.1, which has the one rewarded ad
const PRIVACY_IOS := """Spire Eater keeps your progress, settings and power-ups on this device only. It has no accounts and no analytics. Your player code is made at random on this device, so we can find your message if you write to us.

When you run out of hearts, you can choose to watch one video ad from Google AdMob. Each time the game opens, it asks Google's consent service for your answer. Once your answer allows ads, Google's ad software starts when the game opens and loads that ad in advance, before you choose to watch it. It sends Google your IP address, device identifiers and details, diagnostic data and how you use the ad. The game asks before Google can use your advertising ID. You can change that in your phone's Settings, under Privacy & Security, Tracking.

The game is free to play. You may play it for your own fun. Please do not copy, sell or share its art, sounds or music on their own.

Questions: contact@tuanopoly.com"""
const SUPPORT_EMAIL := "contact@tuanopoly.com"
## The full policy on the web, which the app stores ask the game to link to
const PRIVACY_URL := "https://towerclimb.tuanopoly.com/privacy.html"


## Opens the player's mail app with the support address and their player code filled in.
func _email_support() -> void:
	OS.shell_open("mailto:%s?subject=%s" % [SUPPORT_EMAIL, ("Spire Eater help, player %s" % player_id).uri_encode()])


func _build_credits(layer: CanvasLayer, theme: Theme) -> void:
	credits_sheet = _text_sheet(layer, theme, "Credits", CREDITS, "Licences", _open_licences)
	# Names such as Sơn Nguyễn. The line step stays the body's, under Baloo's taller line.
	var credit_words: Label = credits_sheet.get_meta("text")
	credit_words.add_theme_font_override("font", font_vietnamese)
	credit_words.add_theme_constant_override("line_spacing", UiKit.line_spacing(UiKit.BODY) - int(font_vietnamese.get_height(UiKit.BODY) - font.get_height(UiKit.BODY)))
	privacy_sheet = _text_sheet(layer, theme, "Privacy and terms", PRIVACY_IOS if OS.get_name() == "iOS" else PRIVACY, "Full privacy policy", func(): OS.shell_open(PRIVACY_URL))
	# Google's form to change the ad consent answer. Its rules ask for a way back to it where
	# the law needs consent, so the button shows only there, on the iPhone.
	var choices := Button.new()
	choices.text = "Ad privacy choices"
	choices.custom_minimum_size = Vector2(276, TAP_MIN)
	choices.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	choices.focus_mode = Control.FOCUS_NONE
	UiKit.dark_button(choices)
	choices.pressed.connect(func():
		_sfx("click")
		ads.show_privacy_options())
	var scroll: Control = privacy_sheet.get_meta("text").get_parent()
	scroll.get_parent().add_child(choices)
	scroll.get_parent().move_child(choices, scroll.get_index() + 1)
	privacy_sheet.visibility_changed.connect(func(): choices.visible = ads.privacy_options_required())
	licences_sheet = _text_sheet(layer, theme, "Licences", "")
	# Thousands of lines, at the small size
	UiKit.words(licences_sheet.get_meta("text"), UiKit.SMALL)


## The licence texts the engine and the fonts ask to travel with the game: Godot's MIT
## licence, every part of Godot by others with its licence, and the fonts' Open Font
## License. Written the first time it opens, since it is long (full audit 2026-10-06, L10).
func _open_licences() -> void:
	var text: Label = licences_sheet.get_meta("text")
	if text.text == "":
		var lines := PackedStringArray(["Godot Engine", Engine.get_license_text(), "", "Godot includes these parts by others:"])
		for part in Engine.get_copyright_info():
			for piece in part.parts:
				lines.append("%s: %s, %s" % [part.name, ", ".join(piece.copyright), piece.license])
		var info := Engine.get_license_info()
		for name in info:
			lines.append_array(["", name, info[name]])
		lines.append_array(["", "Fonts"])
		var ofl := ""
		for font in ["Baloo2", "Jersey10", "BubbleSans", "Bangers"]:
			var body := FileAccess.get_file_as_string("res://fonts/OFL-%s.txt" % font)
			var at := body.find("This Font Software is licensed")
			lines.append(body.substr(0, at).strip_edges())
			if ofl == "" and at >= 0:
				ofl = body.substr(at).strip_edges()
		lines.append_array(["", ofl])
		text.text = "
".join(lines)
	licences_sheet.visible = true


## A card of text over a dark sheet, with a Done button, hidden until shown.
func _text_sheet(layer: CanvasLayer, theme: Theme, heading: String, body: String, extra := "", extra_action := Callable()) -> ColorRect:
	var sheet := ColorRect.new()
	sheet.color = Color(0.04, 0.03, 0.06, 0.75)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.visible = false
	layer.add_child(sheet)
	var holder := MarginContainer.new()
	sheet.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	var style := _pill()
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UiKit.title(heading))
	box.add_child(UiKit.divider())
	var text := Label.new()
	text.text = body
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.words(text, UiKit.BODY)
	text.custom_minimum_size = Vector2(280, 0)
	# The text scrolls when it is taller than the screen leaves room for, so Done is
	# always on screen. The credits pushed it off a phone's screen before 2026-10-02.
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.x = 280
	scroll.add_child(text)
	box.add_child(scroll)
	_keep_fitted(holder, scroll)
	sheet.set_meta("text", text)
	# A second, quieter button above Done, such as Licences under the credits
	if extra != "":
		var more := Button.new()
		more.text = extra
		more.custom_minimum_size = Vector2(276, TAP_MIN)
		more.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		more.focus_mode = Control.FOCUS_NONE
		UiKit.dark_button(more)
		more.pressed.connect(func():
			_sfx("click")
			extra_action.call())
		box.add_child(more)
	var close := _done_button()
	close.pressed.connect(func():
		_sfx("click")
		sheet.visible = false)
	box.add_child(close)
	return sheet


## Dark plates behind the numbers make them easier to read on a busy room. A setting
## since 2026-10-02; before, only the --labels=plates test switch showed them.
func _apply_plates() -> void:
	for label in label_layer.get_children():
		if label is WorldLabel:
			label.plate.bg_color.a = 0.78 if label_style == "plates" else 0.0


## Shows the hero picker with the hero now chosen in a bright frame.
func _open_hero_picker() -> void:
	for kind in hero_buttons:
		# The hero now chosen on a gold-edged plate, lit a little
		UiKit.dark_button(hero_buttons[kind])
		hero_buttons[kind].self_modulate = Color(1.25, 1.15, 0.8) if kind == hero_kind else Color.WHITE
	hero_picker.visible = true


# ---------- HUD ----------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var theme := UiKit.theme(font)

	var top := HBoxContainer.new()
	hud_top = top
	top.position = Vector2(12, 14)
	top.add_theme_constant_override("separation", 10)
	layer.add_child(top)
	var level_pill := PanelContainer.new()
	level_pill.theme = theme
	var level_style := _pill()
	level_style.set_content_margin_all(0)
	level_pill.add_theme_stylebox_override("panel", level_style)
	# "Level" over its number, in the bar's 62 points
	var level_box := Control.new()
	level_box.custom_minimum_size = Vector2(64, 62)
	level_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	level_pill.add_child(level_box)
	hud_level_word = Label.new()
	hud_level = Label.new()
	UiKit.words(hud_level_word, UiKit.SMALL, UiKit.C_SECOND)
	UiKit.words(hud_level, UiKit.TITLE, UiKit.C_TITLE)
	for part: Array in [[hud_level_word, 7.0], [hud_level, 22.0]]:
		part[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		part[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		part[0].offset_top = part[1]
		level_box.add_child(part[0])
	top.add_child(level_pill)
	# The level box opens the climb map, 3A
	level_pill.custom_minimum_size = Vector2(TAP_MIN, TAP_MIN)
	level_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	level_pill.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			if level_number > 0 and not busy and not card.visible and not entrance_on and not is_instance_valid(title_layer):
				_sfx("click")
				_open_map())
	var hearts_pill := PanelContainer.new()
	var hearts_style := _pill()
	# The hearts and Restart have empty pixels of their own, so these two margins put what shows
	# in the middle of the box. They were 14 and 4, 3.8 points right, until 2026-10-30.
	hearts_style.content_margin_left = 10
	hearts_style.content_margin_right = 8
	hearts_pill.add_theme_stylebox_override("panel", hearts_style)
	hud_hearts = Control.new()
	hud_hearts.custom_minimum_size = Vector2(102, 30)
	for i in HEARTS:
		var heart := TextureRect.new()
		heart.texture = load("res://sprites/ui/heart.png")
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_SCALE
		heart.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud_hearts.add_child(heart)
	hud_hearts.draw.connect(_draw_hearts)
	# Restart sits beside the hearts it spends. Tuan asked for it on 2026-10-02 in place of
	# the line that said a level could not be won any more.
	var hearts_row := HBoxContainer.new()
	hearts_row.add_theme_constant_override("separation", 0)
	hearts_row.add_child(hud_hearts)
	restart_button = Button.new()
	restart_button.focus_mode = Control.FOCUS_NONE
	# As big as the gear since 2026-10-05: 8 units smaller, it was 35 points on an iPhone SE
	restart_button.custom_minimum_size = Vector2(TAP_MIN, TAP_MIN)
	restart_button.icon = load("res://sprites/ui/restart-pixel.png")
	restart_button.expand_icon = true
	restart_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for look in ["normal", "hover", "pressed"]:
		var flat := StyleBoxEmpty.new()
		# A 30 point icon, 2 points an art pixel
		flat.set_content_margin_all(11)
		restart_button.add_theme_stylebox_override(look, flat)
	restart_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	restart_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	restart_button.pressed.connect(_ask_restart)
	hearts_row.add_child(restart_button)
	hearts_pill.add_child(hearts_row)
	top.add_child(hearts_pill)
	# The egg sits on the same line as the hearts, as Tuan asked on 2026-10-05: a won level
	# cracks it, and running out of hearts without the ad mends it
	hud_egg = Button.new()
	hud_egg.focus_mode = Control.FOCUS_NONE
	hud_egg.custom_minimum_size = Vector2(TAP_MIN, TAP_MIN)
	egg_picture = TextureRect.new()
	egg_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	egg_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	egg_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 2 points an art pixel: the drawing's 122 x 168 at 8 texels an art pixel
	egg_picture.size = Vector2(32, 42)
	egg_picture.pivot_offset = egg_picture.size / 2
	# Behind a ready egg, a soft gold glow 1.2 times its size, and a gold ring that grows out
	# of it every 2.4 s until it is tapped (design/egg-opening-v1.md, crack 3)
	egg_glow = TextureRect.new()
	egg_glow.texture = _soft_dot()
	egg_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	egg_glow.size = Vector2.ONE * egg_picture.size.y * 1.2
	egg_glow.modulate = Color(GOLD, 0.5)
	var glow_add := CanvasItemMaterial.new()
	glow_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	egg_glow.material = glow_add
	egg_glow.visible = false
	hud_egg.add_child(egg_glow)
	egg_ring = TextureRect.new()
	egg_ring.texture = load("res://sprites/fx/ring.png")
	egg_ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	egg_ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	egg_ring.size = Vector2.ONE * egg_picture.size.y
	egg_ring.pivot_offset = egg_ring.size / 2
	egg_ring.modulate = Color(GOLD, 0.0)
	egg_ring.visible = false
	hud_egg.add_child(egg_ring)
	hud_egg.add_child(egg_picture)
	# The bar stretches the button to the height of the level box, so the egg is centred
	# in it each time it changes size. A fixed spot left it high and left, 2026-10-07.
	hud_egg.resized.connect(func():
		egg_picture.position = (hud_egg.size - egg_picture.size) / 2
		egg_glow.position = (hud_egg.size - egg_glow.size) / 2
		egg_ring.position = (hud_egg.size - egg_ring.size) / 2)
	for look in ["normal", "hover", "pressed"]:
		var egg_style := _pill()
		egg_style.set_content_margin_all(7)
		hud_egg.add_theme_stylebox_override(look, egg_style)
	hud_egg.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hud_egg.pressed.connect(_tap_egg)
	top.add_child(hud_egg)
	_show_egg()
	# The gear opens the settings card
	var gear := Button.new()
	hud_gear = gear
	gear.focus_mode = Control.FOCUS_NONE
	gear.custom_minimum_size = Vector2(TAP_MIN, TAP_MIN)
	gear.icon = load("res://sprites/ui/gear.png")
	gear.expand_icon = true
	gear.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gear.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for look in ["normal", "hover", "pressed"]:
		var gear_style := _pill()
		gear_style.set_content_margin_all(11)
		gear.add_theme_stylebox_override(look, gear_style)
	gear.pressed.connect(func():
		_sfx("click")
		settings_sheet.visible = true)
	top.add_child(gear)

	# The bottom of the screen: a line of advice, and the four power-ups with how many are
	# left of each
	var bottom := VBoxContainer.new()
	hud_bottom = bottom
	bottom.theme = theme
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_bottom = -14
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bottom)
	# The line of advice drops in under the top bar and fades away after a few seconds.
	# Tuan, 2026-10-02: "I don't like it staying on the screen, like the whole level". A tap
	# puts it away at once.
	tip_holder = VBoxContainer.new()
	tip_holder.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	tip_holder.offset_left = 12
	tip_holder.offset_right = -12
	tip_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tip_holder)
	hint_panel = PanelContainer.new()
	hint_panel.theme = theme
	var hint_style := _pill()
	hint_style.content_margin_top = 10
	hint_style.content_margin_bottom = 10
	hint_panel.add_theme_stylebox_override("panel", hint_style)
	hint_panel.modulate.a = 0.0
	hint_panel.visible = false
	hint_panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_hide_tip())
	hint_text = Label.new()
	hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.words(hint_text, UiKit.BODY)
	hint_panel.add_child(hint_text)
	tip_holder.add_child(hint_panel)
	advice_ruler = hint_text.duplicate()
	advice_ruler.theme = theme
	advice_ruler.visible = false
	layer.add_child(advice_ruler)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(row)
	for id in Rules.ITEMS:
		var button := Button.new()
		button.custom_minimum_size = Vector2(POWER_BUTTON, POWER_BUTTON)
		button.focus_mode = Control.FOCUS_NONE
		button.icon = load("res://sprites/ui/power-%s.png" % id)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		# Each icon at 2 points an art pixel, 8 texels of its drawing, over its name's 21 points
		var icon_room: float = button.icon.get_height() / 4.0
		for look in ["normal", "hover", "pressed"]:
			var look_style := _pill()
			look_style.set_content_margin_all(6)
			look_style.content_margin_bottom = 21
			look_style.content_margin_top = POWER_BUTTON - 21.0 - icon_room
			button.add_theme_stylebox_override(look, look_style)
		button.pivot_offset = Vector2(POWER_BUTTON, POWER_BUTTON) / 2
		button.pressed.connect(_use_power.bind(id))
		# Its name, so a new player knows the four icons, as the research report asked
		var title := Label.new()
		title.text = POWER_NAMES[id]
		UiKit.words(title, UiKit.SMALL)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(0, POWER_BUTTON - 24)
		title.size = Vector2(POWER_BUTTON, 20)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(title)
		# A padlock in place of the count on boss levels, so locked reads differently
		# from none left
		var lock := TextureRect.new()
		lock.name = "lock"
		lock.texture = load("res://sprites/ui/lock.png")
		lock.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lock.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		lock.position = Vector2(POWER_BUTTON - 22, -12)
		lock.size = Vector2(30, 30)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock.visible = false
		button.add_child(lock)
		var count := Label.new()
		count.name = "count"
		UiKit.words(count, UiKit.BODY, UiKit.C_TITLE, false)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		count.position = Vector2(POWER_BUTTON - 18, -11)
		count.custom_minimum_size = Vector2(24, 30)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# The badge is 24 tall, inside the line's 30
		var badge := Panel.new()
		badge.name = "badge"
		badge.add_theme_stylebox_override("panel", UiKit.nine("badge", 4))
		badge.show_behind_parent = true
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_anchors_preset(Control.PRESET_FULL_RECT)
		badge.offset_top = 3
		badge.offset_bottom = -3
		count.add_child(badge)
		button.add_child(count)
		row.add_child(button)
		power_buttons[id] = button

	_fit_safe_area()
	get_viewport().size_changed.connect(_fit_safe_area)
	hud_top.resized.connect(_place_top_bar)
	# Every box now has its size from the start, so the bar may never resize
	_place_top_bar.call_deferred()

	# A dim sheet behind a card takes the taps meant for the game and quiets the room behind.
	# A win's sheet darkens only the bottom, under the card, so the hero's pose stays bright.
	var scrim := TextureRect.new()
	scrim.name = "scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.visible = false
	layer.add_child(scrim)
	card = PanelContainer.new()
	card.theme = theme
	var style := _pill()
	style.set_content_margin_all(24)
	card.add_theme_stylebox_override("panel", style)
	# One width whatever its words, the producer's call of 2026-10-29: the card was as wide
	# as its longest line, so "Power 15. Crown!" and a card with a note differed by 80 units
	card.custom_minimum_size.x = CARD_TEXT_W + 48
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	card_title = Label.new()
	UiKit.words(card_title, UiKit.TITLE, UiKit.C_TITLE)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_title)
	box.add_child(UiKit.divider())
	# The crown a win earned, over the power line. A plain stand-in until the art comes.
	card_crown = TextureRect.new()
	card_crown.texture = _crown_texture()
	card_crown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_crown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_crown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	# 3 points an art pixel, so its pixels stay even
	card_crown.custom_minimum_size = Vector2(0, 45)
	card_crown.visible = false
	box.add_child(card_crown)
	# An unlock card's new outfit or slash, see _unlock_reveal
	card_picture = TextureRect.new()
	card_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	card_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card_picture.visible = false
	box.add_child(card_picture)
	box.move_child(card_picture, card_title.get_index())
	card_body = Label.new()
	card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body.custom_minimum_size.x = CARD_TEXT_W
	UiKit.words(card_body, UiKit.BODY)
	box.add_child(card_body)
	# A win's card shows its line as the word Power, the big number and what follows.
	# card_body still holds the whole line, out of sight: see _card_words.
	card_power_box = VBoxContainer.new()
	card_power_box.add_theme_constant_override("separation", -8)
	var power_word := Label.new()
	power_word.text = "Power"
	power_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.words(power_word, UiKit.BODY, UiKit.C_SECOND)
	card_power_box.add_child(power_word)
	card_power = Label.new()
	card_power.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.words(card_power, UiKit.DISPLAY, UiKit.C_BODY)
	card_power_box.add_child(card_power)
	card_power_box.visible = false
	box.add_child(card_power_box)
	card_after = Label.new()
	card_after.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_after.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_after.custom_minimum_size.x = CARD_TEXT_W
	card_after.visible = false
	card_power_box.add_child(card_after)
	card_note = Label.new()
	card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_note.custom_minimum_size.x = CARD_TEXT_W
	UiKit.words(card_note, UiKit.BODY)
	card_note.visible = false
	box.add_child(card_note)
	card_button = Button.new()
	card_button.custom_minimum_size = Vector2(276, 56)
	card_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UiKit.gold_button(card_button)
	# The card goes before its action starts, so a second press or Back cannot start it
	# twice
	card_button.pressed.connect(func():
		_sfx("click")
		card.visible = false
		card_action.call())
	box.add_child(card_button)
	card_cancel = Button.new()
	card_cancel.custom_minimum_size = Vector2(276, TAP_MIN)
	card_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_cancel.focus_mode = Control.FOCUS_NONE
	UiKit.dark_button(card_cancel)
	card_cancel.pressed.connect(func():
		_sfx("click")
		card.visible = false
		if card_cancel_action.is_valid():
			card_cancel_action.call())
	card_cancel.visible = false
	box.add_child(card_cancel)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(holder)
	holder.add_child(card)
	card.visible = false
	card.visibility_changed.connect(func(): scrim.visible = card.visible)
	_build_settings(layer, theme)
	_build_hero_picker(layer, theme)
	_build_looks(layer, theme)
	_build_credits(layer, theme)
	# A tip would show through a card laid over the game, so opening one puts the tip away
	for sheet in [settings_sheet, hero_picker, credits_sheet, privacy_sheet, licences_sheet]:
		sheet.visibility_changed.connect(func():
			if sheet.visible:
				_hide_tip())
	for sheet in [hero_picker, looks_sheet, credits_sheet, privacy_sheet, licences_sheet]:
		sheet.visibility_changed.connect(_settings_behind)
	settings_sheet.visible = args.has("settings")
	# --credits and --privacy open those cards for a test
	credits_sheet.visible = args.has("credits")
	privacy_sheet.visible = args.has("privacy")
	_frame_panels()


## Moves the top and bottom bars clear of the notch, the Dynamic Island and the gesture
## bar. The world still fills the whole screen behind them. Phones report the safe part of
## the screen in screen pixels; desktop windows have nothing to avoid.
func _fit_safe_area() -> void:
	safe_top = 0.0
	safe_bottom = 0.0
	if args.has("safe"):
		var parts: PackedStringArray = args.safe.split(",")
		safe_top = float(parts[0])
		safe_bottom = float(parts[1]) if parts.size() > 1 else 0.0
	elif OS.has_feature("mobile"):
		var window := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var units: float = get_viewport().get_visible_rect().size.y / maxf(window.y, 1.0)
		safe_top = maxf(0.0, safe.position.y) * units
		safe_bottom = maxf(0.0, window.y - safe.end.y) * units
	_place_top_bar()
	tip_holder.offset_top = _hud_bottom() + 10
	hud_bottom.offset_bottom = -14 - safe_bottom
	_refit_view()
	_fit_cards()
	_held_sideways()
	if card != null and card.visible:
		_place_card()


## The top bar sits in the middle, as the power-ups do, and the advice line under it is as
## wide as it. On a tablet or a computer the bar sat at the left edge and the advice line
## ran across the whole screen until 2026-10-07. Run again whenever the bar changes size,
## since its boxes take their final size after the first layout.
func _place_top_bar() -> void:
	# The bar is 370 wide, so at 12 from the left of a 390 point phone it sat 2 points off centre
	var bar_x := maxf(10.0, (get_viewport().get_visible_rect().size.x - hud_top.size.x) / 2)
	hud_top.position = Vector2(bar_x, 14 + safe_top)
	tip_holder.offset_left = bar_x
	tip_holder.offset_right = -bar_x
	_place_show()


## Where the top bar ends, in layout units from the top of the screen
func _bar_bottom() -> float:
	return 14 + safe_top + hud_top.get_combined_minimum_size().y


## Keeps a card between the top bar and the bottom of the screen, and lets `scroll` scroll
## when what it holds is taller than the room left. Until 2026-10-05 the cards sat in the
## middle of the screen over the top bar, and the settings card ran off a small phone.
func _fit_card(holder: MarginContainer, scroll: ScrollContainer) -> void:
	if not holder.is_visible_in_tree():
		return
	var top := _bar_bottom() + 8.0
	var bottom := 14.0 + safe_bottom
	holder.add_theme_constant_override("margin_top", int(top))
	holder.add_theme_constant_override("margin_bottom", int(bottom))
	var panel: Control = holder.get_child(0)
	scroll.custom_minimum_size.y = 0.0
	var room := get_viewport().get_visible_rect().size.y - top - bottom - panel.get_combined_minimum_size().y
	var inside: Control = scroll.get_child(0)
	scroll.custom_minimum_size.y = clampf(inside.get_combined_minimum_size().y, 0.0, maxf(room, 120.0))


func _fit_cards() -> void:
	fitted_cards = fitted_cards.filter(func(pair): return is_instance_valid(pair[0]))
	for pair in fitted_cards:
		_fit_card(pair[0], pair[1])


## A card's holder and its scrolling part, fitted now and whenever it opens, and dragged by
## finger_scroll.gd
func _keep_fitted(holder: MarginContainer, scroll: ScrollContainer) -> void:
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + side, 16)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# The finger drags the list 1:1; the engine's touch drag moved it twice as far on the web
	FingerScroll.attach(scroll)
	fitted_cards.append([holder, scroll])
	# Deferred, since the sheet's children do not count as shown until the signal is over
	holder.get_parent().visibility_changed.connect(func():
		_fit_card.call_deferred(holder, scroll)
		scroll.scroll_vertical = 0)


## A web page cannot lock the phone upright, and held sideways the layout shrank to 46%,
## with buttons 24 points tall. So a phone held sideways gets a screen asking to turn it,
## which takes every tap until it is upright again. A tablet, or a computer with a mouse,
## plays sideways as before. --touch pretends the window is a phone's touch screen.
func _build_upright() -> void:
	upright_layer = CanvasLayer.new()
	upright_layer.layer = 90
	upright_layer.visible = false
	add_child(upright_layer)
	var sheet := ColorRect.new()
	sheet.color = Color(0.06, 0.04, 0.07)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	upright_layer.add_child(sheet)
	var holder := CenterContainer.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(holder)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(box)
	# A phone standing upright, drawn in gold, with an arrow turning round it
	var phone := Control.new()
	phone.custom_minimum_size = Vector2(180, 150)
	# Kept at its own width and centred, or it stretched to the words' width and the
	# phone drew left of their middle
	phone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.draw.connect(func():
		phone.draw_set_transform(Vector2(0, 8), 0.0, Vector2(1.5, 1.5))
		var body := Rect2(38, 10, 44, 80)
		phone.draw_rect(body, Color("ffd23f"), false, 5.0)
		phone.draw_rect(Rect2(52, 78, 16, 5), Color("ffd23f"))
		phone.draw_arc(Vector2(60, 50), 54, deg_to_rad(200), deg_to_rad(320), 24, GOLD, 4.0)
		var tip := Vector2(60, 50) + Vector2.from_angle(deg_to_rad(320)) * 54
		phone.draw_colored_polygon(PackedVector2Array([tip + Vector2(-12, -8), tip + Vector2(6, -6), tip + Vector2(-2, 12)]), GOLD))
	box.add_child(phone)
	var words := _gold_words("Turn your phone\nupright to play", UiKit.TITLE, 360.0)
	box.add_child(words)
	_held_sideways()


## Shows or hides the Turn your phone upright screen, and says whether it shows
func _held_sideways() -> bool:
	if upright_layer == null:
		return false
	var sideways := false
	if OS.has_feature("web"):
		# As words, since a JavaScript true does not always come back as a bool
		var seen = JavaScriptBridge.eval("String((navigator.maxTouchPoints > 0 || 'ontouchstart' in window) && innerWidth > innerHeight && innerHeight < " + str(int(PHONE_SHORT_SIDE)) + ")")
		sideways = str(seen) == "true"
	elif args.has("touch"):
		var window := Vector2(DisplayServer.window_get_size())
		sideways = window.x > window.y and window.y < PHONE_SHORT_SIDE
	if sideways and not upright_layer.visible:
		_hide_tip()
	upright_layer.visible = sideways
	return sideways


## A dark panel with a thin gold edge, as in the art plan.
func _pill() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.07, 0.09, 0.86)
	s.border_color = GOLD
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s


func _draw_hearts() -> void:
	# In the middle of their box, which is as tall as the gear button beside it
	# Each is the pixel-art heart from sprites/ui/heart.png, 2026-10-02; a lost one is dark
	var middle := hud_hearts.size / 2
	var side := 28.0
	for i in HEARTS:
		var heart: TextureRect = hud_hearts.get_child(i)
		heart.size = Vector2(side, side)
		heart.position = middle + Vector2((i - (HEARTS - 1) / 2.0) * 30, 0) - heart.size / 2
		heart.modulate = Color.WHITE if i < (hearts if hearts_shown < 0 else hearts_shown) else Color(0.25, 0.22, 0.28, 0.9)


## Shows the card over a dim sheet. A win's card sits low, just above the power-ups, so the
## hero's victory pose stays clear above it, and its sheet darkens only the bottom of the
## screen. The others sit in the middle over an even dim. Until 2026-10-02 every card sat
## in the middle, on top of the cheering hero.
func _show_card(title: String, body: String, button: String, action := load_level, cancel := "", note := "", cancel_action := Callable()) -> void:
	card_action = action
	card_cancel_action = cancel_action
	# A new card stops whatever the last one was still showing: a count, a crown, an unlock
	card_run += 1
	card_title.text = title
	_fit_card_title()
	card_title.modulate.a = 1.0
	card_title.scale = Vector2.ONE
	card_picture.visible = false
	card_crown.visible = false
	card_crown.modulate.a = 1.0
	card_crown.scale = Vector2.ONE
	card_power_box.modulate.a = 1.0
	card_after.modulate.a = 1.0
	for b in [card_button, card_cancel]:
		b.mouse_filter = Control.MOUSE_FILTER_STOP
	_card_words(body)
	card_note.text = note
	card_note.visible = note != ""
	card_button.text = button
	card_cancel.text = cancel
	card_cancel.visible = cancel != ""
	var holder: Control = card.get_parent()
	var scrim: TextureRect = holder.get_parent().get_node("scrim")
	var won: bool = state.get("won", false)
	scrim.texture = _shade([0.0, 0.45, 1.0], [0.0, 0.0, 0.7] if won else [0.5, 0.5, 0.5])
	_place_card()
	card.visible = true


## The card's title at the title size, or the body's when it would be wider than the card's words
func _fit_card_title() -> void:
	var title_font := card_title.get_theme_font("font")
	var wide := title_font.get_string_size(card_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.TITLE).x > CARD_TEXT_W
	UiKit.words(card_title, UiKit.BODY if wide else UiKit.TITLE, UiKit.C_TITLE)


## Fills the card's words. A win's line, "Power 276.\nBest is 291." or "Power 15. Crown!", shows
## as the word Power, the big number, and the rest under them: gold for a crown, second-line
## brown for how far off it was. card_body keeps the whole line, as the count and the checks
## read it, and is what shows on any other card.
func _card_words(body: String) -> void:
	card_body.text = body
	var parts := RegEx.create_from_string("^Power (.+?)(?:\\.(?:\\s+([\\s\\S]*))?)?$").search(body)
	card_body.visible = parts == null
	card_power_box.visible = parts != null
	card_after.visible = parts != null and parts.get_string(2) != ""
	if parts == null:
		return
	var after := parts.get_string(2)
	card_power.text = parts.get_string(1)
	card_after.text = after
	UiKit.words(card_after, UiKit.BODY, UiKit.C_TITLE if after == "Crown!" else (UiKit.C_SECOND if after.begins_with("Best") else UiKit.C_BODY))


## Puts a win's card just above the power-ups, and any other card in the middle. Placed
## again when the phone turns.
func _place_card() -> void:
	var holder: Control = card.get_parent()
	holder.offset_top = 0.0
	holder.offset_bottom = 0.0
	if state.get("won", false) and _portrait():
		var screen := get_viewport().get_visible_rect().size
		var bottom := screen.y - 14.0 - safe_bottom - POWER_BUTTON - 12.0
		holder.offset_bottom = bottom - screen.y
		holder.offset_top = bottom - card.get_combined_minimum_size().y


## A card's Done: the gold plate, 276 x 56
func _done_button() -> Button:
	var close := Button.new()
	close.text = "Done"
	close.custom_minimum_size = Vector2(276, 56)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.focus_mode = Control.FOCUS_NONE
	UiKit.gold_button(close)
	return close


## A dark shade from the top of the screen to the bottom, as see-through as `alphas` says
## at each of the `offsets`, from 0 at the top to 1 at the bottom.
func _shade(offsets: Array, alphas: Array) -> GradientTexture2D:
	var dark := Color(0.04, 0.03, 0.06)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(alphas.map(func(a): return Color(dark, a)))
	var fill := GradientTexture2D.new()
	fill.gradient = gradient
	fill.width = 4
	fill.height = 128
	fill.fill_to = Vector2(0, 1)
	return fill


## Big words in the game's gold with a one font pixel ink shadow: the boss's name, the ending's
## headline, the egg's and the chest's words. `size` is the largest wanted, and they take the
## largest size at or under it where each font pixel is a whole or half point and the widest
## line fits in `width` units.
func _gold_words(text: String, size: int, width: float) -> Label:
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 + 0.1)
	var fits := UiKit.SMALL
	for step in [120, 100, 80, UiKit.DISPLAY, UiKit.TITLE, UiKit.BODY, UiKit.SMALL]:
		if step <= size and step * widest <= width:
			fits = step
			break
	var words := Label.new()
	words.text = text
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	words.label_settings = LabelSettings.new()
	words.label_settings.font = font
	words.label_settings.font_size = fits
	words.label_settings.font_color = UiKit.C_TITLE
	words.label_settings.shadow_size = 0
	words.label_settings.shadow_color = UiKit.C_INK
	words.label_settings.shadow_offset = Vector2.ONE * ceilf(fits / 20.0)
	words.label_settings.line_spacing = -fits / 5.0
	return words


## The title screen: the game's name in gold over the level waiting behind it, and Tap to
## play. A tap goes on to the hero picker for a new player, or straight into the level.
## The bars and the advice wait until then. Added 2026-10-02: until then the name "Tower
## Climb" never showed in the game.
func _open_title() -> void:
	title_layer = CanvasLayer.new()
	title_layer.layer = 2
	add_child(title_layer)
	hud_top.visible = false
	hud_bottom.visible = false
	_hide_tip()
	# Dark at the top behind the name and at the bottom behind the words, clear between
	var sheet := TextureRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode = TextureRect.STRETCH_SCALE
	sheet.texture = _shade([0.0, 0.42, 0.7, 1.0], [0.75, 0.1, 0.1, 0.75])
	# A TextureRect passes its presses on, and until 2026-10-30 the tap that closed the title
	# also played the room under the finger
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	title_layer.add_child(sheet)
	var logo := TextureRect.new()
	logo.texture = load("res://sprites/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	logo.offset_left = 24
	logo.offset_right = -24
	logo.offset_top = 56 + safe_top
	logo.offset_bottom = logo.offset_top + 190
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(logo)
	var tap := Label.new()
	tap.text = "Tap to play"
	tap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tap.add_theme_font_override("font", font)
	UiKit.words(tap, UiKit.TITLE, UiKit.C_BODY)
	tap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	tap.offset_top = -110 - safe_bottom
	tap.offset_bottom = -60 - safe_bottom
	tap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(tap)
	# The words breathe, so the screen reads as waiting; Reduce motion keeps them still
	if not reduce_motion:
		var breathe := tap.create_tween().set_loops()
		breathe.tween_property(tap, "modulate:a", 0.45, 0.8).set_trans(Tween.TRANS_SINE)
		breathe.tween_property(tap, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)
	sheet.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and is_instance_valid(title_layer):
			_close_title())


func _close_title() -> void:
	_sfx("click")
	title_layer.queue_free()
	title_layer = null
	hud_top.visible = true
	hud_bottom.visible = true
	if hero_kind == "" or args.has("picker"):
		_open_hero_picker()
		return
	# A scene or the ending that a win left owed when the game closed
	if await _pay_owed():
		return
	# A player who picked a hero before the story existed sees the intro on level 1
	if level_number == 1:
		await _story("intro")
	_say_opening()


## Plays a story scene over everything, the first time only unless `again`, and waits for
## it to end. The game takes no taps under it.
func _story(key: String, again := false) -> void:
	if not story_scenes.has(key) or (story_seen.has(key) and not again):
		return
	_hide_tip()
	var player := StoryPlayer.new()
	player.scene = story_scenes[key]
	player.hero_kind = hero_kind if hero_kind != "" else "boy"
	player.font = font
	player.calm = reduce_motion
	player.sfx = func(name: String): _sfx(name)
	player.top_room = safe_top + 64
	player.bottom_room = safe_bottom + 40
	# --storyauto=1.5 turns the pages by itself, for screenshots
	player.auto = float(args.get("storyauto", "0"))
	# --storygrid lays a grid over the page and leaves out the balloons, for placing them
	player.grid = args.has("storygrid")
	story_player = player
	add_child(player)
	await player.finished
	story_player = null
	if not story_seen.has(key):
		story_seen[key] = true
		_commit()


## Settings' Story card: every scene in order, the ones seen so far to watch again and the
## rest locked with the level that opens them.
const STORY_NAMES := {
	"intro": "The Dark Lord comes", "8": "The first village", "16": "The black mirror",
	"24": "The Troll Chief", "25": "The Troll Chief falls", "32": "The trolls' land",
	"41": "The cage", "49": "The Archmage", "50": "The Archmage falls", "57": "The spells stay",
	"66": "Send the Champion", "74": "The Champion", "75": "The Champion falls",
	"82": "The castle road", "91": "The land remembers", "99": "The Dark Lord",
	"100": "The land is saved",
}
## The 8 short scenes 2.0 adds between the bosses, design/story-beats-v1.md. Each plays after
## its level's first win, as the others do; tools/add_story_beats.py puts them in scenes.json.
const STORY_BEATS := ["8", "16", "32", "41", "57", "66", "82", "91"]


func _open_story_list(layer: CanvasLayer, theme: Theme) -> void:
	if is_instance_valid(story_sheet):
		story_sheet.queue_free()
	story_sheet = ColorRect.new()
	story_sheet.color = Color(0.04, 0.03, 0.06, 0.75)
	story_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	story_sheet.tree_exited.connect(_settings_behind)
	layer.add_child(story_sheet)
	_settings_behind()
	var holder := MarginContainer.new()
	story_sheet.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := _pill()
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", _framed(style))
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	outer.add_child(UiKit.title("Story"))
	outer.add_child(UiKit.divider())
	# Seventeen scenes do not fit a short screen, so the list scrolls between the title and Done
	var scroll := ScrollContainer.new()
	outer.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	_keep_fitted(holder, scroll)
	for key in story_scenes:
		var seen := story_seen.has(key)
		var row := Button.new()
		var opens := "start level 1" if key == "intro" else "beat level %s" % key
		row.text = STORY_NAMES.get(key, key) if seen else "Locked: " + opens
		row.custom_minimum_size = Vector2(280, TAP_MIN)
		row.focus_mode = Control.FOCUS_NONE
		row.disabled = not seen
		UiKit.dark_button(row)
		row.pressed.connect(func():
			_sfx("click")
			_story(key, true))
		box.add_child(row)
	var close := _done_button()
	close.pressed.connect(func():
		_sfx("click")
		story_sheet.queue_free())
	outer.add_child(close)
	_fit_card(holder, scroll)


# ---------- boss shows ----------

## A story boss's level, 25, 50, 75 or 100, which plays the show of design/boss-shows-v1.md:
## the entrance, his lines in balloons, the power bar and the final blow. The rules and the
## numbers stay as they were; only the show around him is new.
func _is_show() -> bool:
	return LIEUTENANTS.has(level_number)


## The boss's room as [tower, floor], or [] on a level without one
func _boss_room() -> Array:
	if state.is_empty():
		return []
	var all: Array = state.level.towers
	for t in all.size():
		for f in all[t].size():
			if all[t][f].kind == "boss":
				return [t, f]
	return []


func _boss_power() -> int:
	var at := _boss_room()
	return int(state.level.towers[at[0]][at[1]].value) if not at.is_empty() else 0


## The boss's drawing while he still stands, or null
func _boss_node() -> Sprite3D:
	var at := _boss_room()
	if at.is_empty() or rooms.size() <= at[0] or rooms[at[0]].size() <= at[1]:
		return null
	var room: Dictionary = rooms[at[0]][at[1]]
	if room.options.is_empty() or not is_instance_valid(room.options[0].node):
		return null
	return room.options[0].node as Sprite3D


## The bar, the balloons' layer, the Skip button and the fade the entrance cuts with under
## Reduce motion. The balloons sit on a layer under the numbers', so a balloon never hides a
## room's number.
func _build_show() -> void:
	balloon_layer = CanvasLayer.new()
	balloon_layer.layer = 0
	add_child(balloon_layer)
	boss_bar = BossBar.new()
	boss_bar.set_font(number_font)
	boss_bar.visible = false
	hud_top.get_parent().add_child(boss_bar)
	show_layer = CanvasLayer.new()
	show_layer.layer = 4
	add_child(show_layer)
	show_fade = ColorRect.new()
	show_fade.color = Color(0, 0, 0, 0)
	show_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	show_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_layer.add_child(show_fade)
	# The story's Skip, in the same place and look
	show_skip = Button.new()
	show_skip.text = "Skip"
	show_skip.focus_mode = Control.FOCUS_NONE
	show_skip.add_theme_font_override("font", font)
	UiKit.dark_button(show_skip, UiKit.TITLE)
	show_skip.pressed.connect(_skip_entrance)
	show_skip.visible = false
	show_layer.add_child(show_skip)
	get_viewport().size_changed.connect(_place_show)
	_place_show()


## The bar under the top bar, as wide as the advice line but at least 16 points in from each
## side; Skip across the egg's and the gear's boxes, which the entrance puts away
func _place_show() -> void:
	if boss_bar == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var x := maxf(16.0, hud_top.position.x)
	boss_bar.position = Vector2(x, _bar_bottom() + BAR_GAP - (BossBar.ICON - BossBar.HEIGHT) / 2)
	boss_bar.size = Vector2(screen.x - x * 2, BossBar.ICON)
	show_skip.position = Vector2(hud_top.position.x + hud_egg.position.x, hud_top.position.y)
	show_skip.size = Vector2(hud_gear.position.x + hud_gear.size.x - hud_egg.position.x, hud_top.size.y)


## Where the top bar ends, and under it the power bar while it shows
func _hud_bottom() -> float:
	return _bar_bottom() + (BAR_ROOM if boss_bar != null and boss_bar.visible else 0.0)


## Each head on the bar. Art draws sprites/ui/head-NAME.png at 16 art pixels; until then the
## top of the character's own drawing stands in.
func _head(name: String) -> Texture2D:
	var path := "res://sprites/ui/head-%s.png" % name
	if ResourceLoader.exists(path):
		return load(path)
	var info: Dictionary = char_info[name]
	var side: float = minf(info.size[0] - info.pad * 2, info.body_h * 0.42)
	var cx: float = info.get("cx", info.size[0] / 2.0)
	# The heroes face right, so their heads sit right of their bodies' middle
	if name.begins_with("hero"):
		side = info.body_h * 0.47
		cx += 2.5
	var head := AtlasTexture.new()
	head.atlas = _hero_texture(name) if name.begins_with("hero") else load("res://sprites/chars/%s.png" % name)
	head.region = Rect2(clampf(cx - side / 2, 0, info.size[0] - side), info.pad, side, side)
	return head


## Sets the bar up for the level as it opens: its two powers, the two heads and the hero's
## power now, so a level opened again in the middle shows where he is. A try starts here, so
## the pass line may play again. Hidden on every other level, and until a boss's entrance
## ends.
func _setup_show(entrance: bool) -> void:
	_drop_lines()
	_close_balloon(true)
	show_passed = false
	show_just_passed = false
	if not _is_show():
		_hide_bar(false)
		return
	boss_bar.calm = reduce_motion
	boss_bar.setup(int(level_start.hero), _boss_power(), _head(_hero_base()), _head(LIEUTENANTS[level_number][0]), state.power)
	show_passed = boss_bar.passed
	if entrance:
		_hide_bar(false)
	else:
		_show_bar(false)


func _show_bar(slide: bool) -> void:
	if boss_bar == null or not _is_show():
		return
	var was := boss_bar.visible
	boss_bar.visible = true
	boss_bar.modulate = Color.WHITE
	_place_show()
	tip_holder.offset_top = _hud_bottom() + 10
	_frame_view()
	if slide and not was and not reduce_motion:
		var home := boss_bar.position
		boss_bar.position.y -= 24.0
		boss_bar.modulate.a = 0.0
		var tween := boss_bar.create_tween().set_parallel()
		tween.tween_property(boss_bar, "position", home, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(boss_bar, "modulate:a", 1.0, 0.2)


## After the final blow the bar flashes once and slides away. Without `slide` it just goes.
func _hide_bar(slide: bool) -> void:
	if boss_bar == null or not boss_bar.visible:
		return
	if not slide or reduce_motion:
		boss_bar.visible = false
		tip_holder.offset_top = _hud_bottom() + 10
		return
	var tween := boss_bar.create_tween()
	tween.tween_property(boss_bar, "modulate", Color(2, 2, 2), 0.06)
	tween.tween_property(boss_bar, "modulate", Color.WHITE, 0.1)
	tween.tween_property(boss_bar, "position:y", boss_bar.position.y - 24.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(boss_bar, "modulate:a", 0.0, 0.25)
	tween.tween_callback(func():
		boss_bar.visible = false
		tip_holder.offset_top = _hud_bottom() + 10)


## The bar follows the hero's power both ways. The first time in a try it goes over the
## boss's, the boss's head shakes, the bar-full sting plays and the pass line is due.
func _bar_follow(power: int) -> void:
	if not _is_show() or boss_bar == null or not boss_bar.visible:
		return
	if boss_bar.set_power(power) and not show_passed:
		show_passed = true
		show_just_passed = true
		boss_bar.shake_boss()
		_sfx("bar-full")


## A move is over on a boss level: the pass line if the hero has just gone over the boss,
## or else the line for the tower he cleared, towers 1 to 4. Each comes once a try, since a
## tower is cleared once and the pass line waits for the next try.
func _boss_move_line(t: int, cleared: bool) -> void:
	var lines: Dictionary = BOSS_LINES[level_number]
	if show_just_passed:
		show_just_passed = false
		_boss_line(lines.pass)
	elif cleared and t < lines.towers.size():
		_boss_line(lines.towers[t])


## How long a line stays, by its length
static func line_hold(text: String) -> float:
	return clampf(LINE_HOLD + maxf(0.0, text.length() - 30) * 0.05, LINE_HOLD, LINE_MOST)


## A line from the boss's head on the bar, gone after line_hold. It waits its turn: the
## balloon showing keeps LINE_LEAST seconds, and LINE_GAP seconds pass with none. A line
## that comes while another waits takes its place, so taps that run ahead skip lines.
func _boss_line(line: Array) -> void:
	var waiting := not line_waiting.is_empty()
	line_waiting = line
	if not waiting:
		_line_turn()


func _line_turn() -> void:
	var turn := line_turn
	if is_instance_valid(show_balloon):
		var left := LINE_LEAST - (Time.get_ticks_msec() - balloon_opened) / 1000.0
		if left > 0.0:
			await get_tree().create_timer(left, true, false, true).timeout
			if turn != line_turn:
				return
		_close_balloon()
	var gap := BALLOON_FADE + LINE_GAP - (Time.get_ticks_msec() - balloon_closed) / 1000.0
	if gap > 0.0:
		await get_tree().create_timer(gap, true, false, true).timeout
	if turn != line_turn or line_waiting.is_empty():
		return
	var line: Array = line_waiting
	line_waiting = []
	_boss_says(line)
	var shown := show_balloons
	get_tree().create_timer(line_hold(line[1]), true, false, true).timeout.connect(func():
		if shown == show_balloons:
			_close_balloon())


## Drops a line waiting its turn: a new try, or the final blow
func _drop_lines() -> void:
	line_turn += 1
	line_waiting = []


## A boss's line in a speech balloon, lettered as the story's are. Given `boss`, it points
## at him in his arena, under his room. Otherwise it hangs under the bar from his head at
## its right end, as far right as it can sit clear of the rooms' numbers, so he can speak
## while the camera is on another tower. One at a time, and it takes no taps.
func _boss_says(line: Array, boss: Sprite3D = null) -> void:
	_close_balloon(true)
	show_balloons += 1
	var balloon := StoryPlayer.Balloon.new()
	balloon.kind = line[0]
	balloon.text = line[1]
	balloon.fonts = { "say": load("res://fonts/bubble-sans.otf"), "shout": load("res://fonts/bangers.ttf") }
	balloon.seed = str(line[1]).hash()
	balloon_layer.add_child(balloon)
	balloon.fit()
	var screen := get_viewport().get_visible_rect().size
	var reach: Vector2 = balloon.reach
	var center: Vector2
	var aim: Vector2
	if boss != null:
		var at := _boss_room()
		var rect: Rect2 = rooms[at[0]][at[1]].rect
		var feet := _to_screen(Vector3(boss.global_position.x, rect.position.y, 0))
		aim = _to_screen(boss.global_position + Vector3(0, boss.get_meta("height") * boss.scale.y * 0.55, 0))
		center = Vector2(feet.x, feet.y + 18.0 + reach.y)
	else:
		# A little smaller than the story's, since it hangs over the level
		balloon.set_meta("size", LINE_SCALE)
		reach *= LINE_SCALE
		aim = _bar_head()
		center = Vector2(_balloon_x(reach, _balloon_y(reach)), _balloon_y(reach))
	center = center.clamp(reach + Vector2(6, 6), screen - reach - Vector2(6, 6))
	balloon.position = center
	balloon.tail = (aim - center) / balloon.get_meta("size", 1.0)
	balloon.queue_redraw()
	show_balloon = balloon
	balloon_opened = Time.get_ticks_msec()
	_sfx("balloon")
	var size: float = balloon.get_meta("size", 1.0)
	balloon.scale = Vector2.ONE * size
	# It fades in, with Reduce motion too, so a white balloon never switches on at once
	balloon.modulate.a = 0.0
	var tween := balloon.create_tween().set_parallel().set_ignore_time_scale(true)
	tween.tween_property(balloon, "modulate:a", 1.0, BALLOON_FADE)
	if not reduce_motion:
		balloon.scale = Vector2.ONE * size * 0.6
		tween.tween_property(balloon, "scale", Vector2.ONE * size, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Where a line's balloon points: the boss's head at the bar's right end
func _bar_head() -> Vector2:
	var bar := Rect2(boss_bar.position, boss_bar.size)
	if not boss_bar.visible:
		var screen := get_viewport().get_visible_rect().size
		bar = Rect2(Vector2(screen.x - 60, _bar_bottom() - 32), Vector2(44, 32))
	return Vector2(bar.end.x - BossBar.ICON / 2, bar.get_center().y)


func _balloon_y(reach: Vector2) -> float:
	return _bar_head().y + BossBar.ICON / 2 + 14.0 + reach.y


## The middle of a line's balloon across the screen: as far right as it can sit, under the
## boss's head, without touching a room's number. Where nowhere is clear, the place that
## covers the least of them.
func _balloon_x(reach: Vector2, y: float) -> float:
	var right := _bar_head().x + BossBar.ICON / 2 - reach.x
	var best := right
	var least := INF
	var x := right
	while x - reach.x >= 6.0:
		var covered := _balloon_covers(Vector2(x, y), reach)
		if covered == 0.0:
			return x
		if covered < least - 1.0:
			least = covered
			best = x
		x -= 12.0
	return best


## How much of the rooms' numbers a balloon at `center` would cover, in square points
func _balloon_covers(center: Vector2, reach: Vector2) -> float:
	var r := Rect2(center - reach, reach * 2)
	var covered := 0.0
	for label in label_layer.get_children():
		if label is WorldLabel and label.visible and label.modulate.a > 0.1:
			covered += r.intersection(label.box().grow(4.0)).get_area()
	return covered


## The camera moves while a line shows, and the numbers with it, so the balloon glides
## sideways to stay clear of them, its tail still on the boss's head. It stays put while
## its place covers no number. Under Reduce motion it jumped to each new place, and back
## and forth as the numbers moved, a white shape blinking on the dark sky that went over
## the flash limit (full audit 2026-10-29, minor 1), so it glides then too.
func _steer_balloon(delta: float) -> void:
	if not is_instance_valid(show_balloon) or not show_balloon.has_meta("size") or show_balloon.modulate.a < 0.99:
		return
	var size: float = show_balloon.get_meta("size")
	var reach: Vector2 = show_balloon.reach * size
	if _balloon_covers(show_balloon.position, reach) == 0.0:
		return
	var to := _balloon_x(reach, show_balloon.position.y)
	var x := lerpf(show_balloon.position.x, to, 1.0 - exp(-delta * 10.0))
	if absf(x - show_balloon.position.x) < 0.1:
		return
	show_balloon.position.x = x
	show_balloon.tail = (_bar_head() - show_balloon.position) / size
	show_balloon.queue_redraw()


## The balloon fades over BALLOON_FADE, or goes at once when the screen changes anyway
func _close_balloon(now := false) -> void:
	if not is_instance_valid(show_balloon):
		return
	var balloon := show_balloon
	show_balloon = null
	balloon_closed = Time.get_ticks_msec()
	if now:
		balloon.queue_free()
		return
	var tween := balloon.create_tween().set_parallel().set_ignore_time_scale(true)
	tween.tween_property(balloon, "modulate:a", 0.0, BALLOON_FADE)
	if not reduce_motion:
		tween.tween_property(balloon, "scale", balloon.scale * 0.6, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(balloon.queue_free)


## A point in the world on the screen, from where the camera is going, without its shake
func _to_screen(at: Vector3) -> Vector2:
	var screen := get_viewport().get_visible_rect().size
	var ppm := screen.x / cam_now.z
	return Vector2(screen.x / 2 + (at.x - cam_now.x) * ppm, screen.y / 2 - (at.y - cam_now.y) * ppm)


## Moves the camera straight to `to` over `seconds` of real time, easing in and out
func _cam_move(to: Vector3, seconds: float) -> void:
	if cam_tween != null and cam_tween.is_valid():
		cam_tween.kill()
	var from := cam_now
	cam_tween = create_tween().set_ignore_time_scale(true)
	cam_tween.tween_method(func(e: float):
		cam_now = from.lerp(to, e)
		cam_target = cam_now, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## The entrance's view: the boss's room a little below the middle of the screen, under the
## advice line and his name banner, close enough that he fills it, with room under it for
## his balloon
func _arena_view() -> Vector3:
	var at := _boss_room()
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / size.y
	var width := maxf(VIEW_W * 0.8, 8.0 * aspect)
	var mid: Vector2 = rooms[at[0]][at[1]].rect.get_center()
	return Vector3(mid.x, mid.y + width / aspect * 0.06, width)


## The boss's drawing for a beat of his show: "pose" in the entrance, "hurt" at the final
## blow, "rest" to stand again. Art draws them as NAME-pose.png and NAME-hurt.png in
## sprites/chars/ with their rows in chars.json, at the same art pixel size. Until then he
## rises a little and brightens for his pose, and recoils, reddened, when hurt.
func _boss_frame(boss: Sprite3D, frame: String) -> void:
	if not is_instance_valid(boss) or not _is_show():
		return
	var base: String = LIEUTENANTS[level_number][0]
	var name := base if frame == "rest" else base + "-" + frame
	var tint: Color = boss.get_meta("tint", Color.WHITE)
	if not boss.has_meta("rest_scale"):
		boss.set_meta("rest_scale", boss.get_meta("scale", boss.scale))
	var rest: Vector3 = boss.get_meta("rest_scale")
	_still(boss)
	boss.scale = rest
	boss.rotation.z = 0.0
	boss.modulate = tint
	if char_info.has(name):
		var info: Dictionary = char_info[name]
		boss.texture = load("res://sprites/chars/%s.png" % name)
		_anchor(boss, Vector2(info.size[0] / 2.0, info.pad + info.body_h))
		if frame == "rest":
			boss.add_to_group("idling")
		return
	match frame:
		"pose":
			boss.modulate = Color(tint.r * 1.3, tint.g * 1.3, tint.b * 1.3, tint.a)
			if not reduce_motion:
				var tween := boss.create_tween()
				tween.tween_property(boss, "scale", rest * Vector3(1.06, 1.1, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"hurt":
			boss.modulate = Color(tint.r * 1.6, tint.g * 0.7, tint.b * 0.7, tint.a)
			if not reduce_motion:
				boss.rotation.z = 0.14 if boss.global_position.x >= hero.global_position.x else -0.14
		_:
			boss.add_to_group("idling")


## Waits until `at` seconds of real time into the entrance. False when it has been skipped
## or ended meanwhile, so the steps after it do not play.
func _entrance_at(run: int, began: int, at: float) -> bool:
	var left := at - (Time.get_ticks_msec() - began) / 1000.0
	if left > 0.0:
		await get_tree().create_timer(left, true, false, true).timeout
	return run == entrance_run and is_inside_tree()


## The boss's entrance as his level opens, once a visit: on the climb after his story scene,
## on a replay, and again after the game is closed and opened. A retry after a death skips
## it. The camera pans from tower 1 to his arena, he strikes his pose with its sound and a
## shake, his name banner slides in and his first line pops from him. Then he stands, the
## camera pans back and the bar slides down; taps on rooms wait till then. Skip, Back or any
## tap on the world ends it at once. Reduce motion cuts there and back with short fades.
func _boss_entrance() -> void:
	boss_banner_for = level_number
	entrance_run += 1
	var run := entrance_run
	var level := level_number
	busy = true
	# The title, a story scene or the hero picker come first
	await get_tree().process_frame
	while is_instance_valid(title_layer) or is_instance_valid(story_player) or hero_picker.visible:
		await get_tree().process_frame
	if run != entrance_run or level != level_number:
		return
	var boss := _boss_node()
	if boss == null or card.visible or state.dead or state.won or hearts <= 0:
		_end_entrance(true)
		return
	entrance_on = true
	show_skip.visible = true
	_place_show()
	var lines: Dictionary = BOSS_LINES[level_number]
	var who: String = LIEUTENANTS[level_number][0]
	var began := Time.get_ticks_msec()
	var beat: Dictionary = ENTRANCE_CALM if reduce_motion else ENTRANCE
	if reduce_motion:
		if not await _entrance_at(run, began, beat.fade):
			return
		await _show_cut(run, _arena_view())
		if run != entrance_run:
			return
	else:
		if not await _entrance_at(run, began, beat.pan):
			return
		label_layer.visible = false
		_sfx("boss-pan")
		_cam_move(_arena_view(), beat.pan_for)
	if not await _entrance_at(run, began, beat.pose):
		return
	_boss_frame(boss, "pose")
	_sfx("pose-" + who)
	if not reduce_motion:
		shake = maxf(shake, 0.25)
	if not await _entrance_at(run, began, beat.banner):
		return
	_sfx("grow", -2.0, 0.85)
	_banner("Boss", UiKit.C_SECOND, LIEUTENANTS[level_number][2], ENTRANCE_BANNER)
	if not await _entrance_at(run, began, beat.balloon):
		return
	_boss_says(lines.entrance, boss)
	if not await _entrance_at(run, began, beat.close):
		return
	_close_balloon()
	if not await _entrance_at(run, began, beat.stand):
		return
	_boss_frame(boss, "rest")
	if not await _entrance_at(run, began, beat.back):
		return
	_set_view("focus")
	var home := cam_target
	if reduce_motion:
		await _show_cut(run, home)
		if run != entrance_run:
			return
	else:
		cam_target = cam_now
		_cam_move(home, beat.back_for)
	if not await _entrance_at(run, began, beat.bar):
		return
	_end_entrance(false)


## Reduce motion's cut: the screen fades out over 0.15 s, the camera jumps to `to` and the
## screen fades back in. The numbers go on the way to the arena and come back on the way out.
func _show_cut(run: int, to: Vector3) -> void:
	var out := create_tween().set_ignore_time_scale(true)
	out.tween_property(show_fade, "color:a", 1.0, ENTRANCE_FADE)
	await out.finished
	if run != entrance_run:
		return
	cam_now = to
	cam_target = to
	label_layer.visible = not label_layer.visible
	var back_in := create_tween().set_ignore_time_scale(true)
	back_in.tween_property(show_fade, "color:a", 0.0, ENTRANCE_FADE)
	await back_in.finished


## Skip, Back or a tap on the world during the entrance: the camera jumps to tower 1, the
## banner and the balloon go, the boss stands, the bar shows and taps work. The tap that
## skips does not also enter a room.
func _skip_entrance() -> void:
	if not entrance_on:
		return
	_sfx("click")
	# The boss's name fades in 0.2 s
	_drop_banner()
	_end_entrance(true)


func _end_entrance(jump: bool) -> void:
	entrance_run += 1
	entrance_on = false
	_stop_entrance()
	var boss := _boss_node()
	if boss != null:
		_boss_frame(boss, "rest")
	_set_view("focus", jump)
	_show_bar(not jump)
	busy = false


## Puts away what the entrance shows: Skip, the fade, the balloon and the camera's move,
## and shows the numbers again
func _stop_entrance() -> void:
	if cam_tween != null and cam_tween.is_valid():
		cam_tween.kill()
	if show_skip != null:
		show_skip.visible = false
		show_fade.color.a = 0.0
	_close_balloon(true)
	if label_layer != null:
		label_layer.visible = true


## The rest of the final blow on a story boss, after the hurt frame and the second of slow
## motion: he falls his own way over 0.6 s with his own sound, in place of the vanish other
## bosses get. Under Reduce motion he fades over 0.3 s instead.
func _boss_fall(boss: Sprite3D, label: WorldLabel) -> void:
	if is_instance_valid(label):
		label.queue_free()
	var who: String = LIEUTENANTS[level_number][0]
	_sfx("fall-" + who)
	_still(boss)
	var away := 1.0 if boss.global_position.x >= hero.global_position.x else -1.0
	var size := boss.scale
	var from := boss.position
	var tall: float = boss.get_meta("height") * size.y
	var middle := from + Vector3(0, tall * 0.5, 0.3)
	var tint: Color = boss.get_meta("tint", Color.WHITE)
	var tween := create_tween().set_parallel()
	if reduce_motion:
		tween.tween_property(boss, "modulate:a", 0.0, 0.3)
	else:
		match who:
			"trollchief":
				# He topples onto his back, the floor shakes and dust bursts from it
				tween.tween_property(boss, "rotation:z", -away * 1.45, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_callback(func():
					shake = maxf(shake, 0.5)
					_buzz(40)
					_burst(from + Vector3(away * tall * 0.6, 0.05, 0.3), Color("d8c8a8"), 26, 1.4)
					_burst(from + Vector3(away * tall * 0.2, 0.05, 0.3), Color("b8ab98"), 16, 1.0)).set_delay(0.4)
				tween.tween_property(boss, "modulate:a", 0.0, 0.2).set_delay(0.4)
			"archmage":
				# His staff snaps: teal and gold shards burst, and he thins and rises like a
				# sorcerer
				_burst(middle, Color("3fd8c8"), 26, 1.7)
				_burst(middle, Color("ffd23f"), 18, 1.9)
				tween.tween_property(boss, "scale", Vector3(0.0, size.y * 1.25, 1), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(boss, "position:y", from.y + 0.6, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(boss, "modulate:a", 0.0, 0.2).set_delay(0.4)
			"champion":
				# He drops to one knee, squashed to 0.8 of his height, then fades
				tween.tween_property(boss, "scale", Vector3(size.x * 1.04, size.y * 0.8, 1), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tween.tween_callback(func():
					shake = maxf(shake, 0.25)
					_burst(from + Vector3(0, 0.05, 0.3), Color("d8c8a8"), 12, 1.0)).set_delay(0.12)
				tween.tween_property(boss, "modulate:a", 0.0, 0.3).set_delay(0.3)
			_:
				# Black smoke bursts up from her and pulls away, and she fades
				for k in 3:
					_burst(from + Vector3(0, tall * (0.3 + 0.3 * k), 0.3), Color("1a1020") if k % 2 == 0 else Color("3a2448"), 18, 0.8 + 0.3 * k)
				tween.tween_property(boss, "modulate", Color(tint.r * 0.3, tint.g * 0.25, tint.b * 0.35, 0.0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(boss, "position:y", from.y + 0.25, 0.6)
	await tween.finished
	boss.queue_free()


## A chapter boss's name across the screen as his level opens, once: a small Boss over The
## Troll Chief, gold on the panel style, below the advice line. It slides in, stays about two
## seconds and fades, and never takes a tap. Under Reduce motion it shows and goes without
## sliding. Until 2026-10-02 a boss had no name on screen.
func _boss_banner() -> void:
	var data: Dictionary = levels[level_number - 1] if level_number > 0 else {}
	var named := str(data.get("name", ""))
	if (not LIEUTENANTS.has(level_number) and named == "") or boss_banner_for == level_number:
		return
	boss_banner_for = level_number
	# The title opens just after the first level, in the same frame
	await get_tree().process_frame
	while is_instance_valid(title_layer):
		await get_tree().process_frame
	await _wait(0.5)
	_sfx("grow", -2.0, 0.85)
	# A named level (design/named-levels-v1.md) shows its name the same way, under its number
	if LIEUTENANTS.has(level_number):
		_banner("Boss", UiKit.C_SECOND, LIEUTENANTS[level_number][2], 1.9)
	else:
		_banner("Level %d" % level_number, UiKit.C_SECOND, named, 1.9)


## A panel across the screen: a small line over a big one, sliding in, held
## for `hold` seconds and fading out. Without a small line it is a slimmer band, and
## `under_bar` puts it just under the top bar, out of the rooms, for news in the middle of
## play such as a power tier. One shows at a time: a banner that comes while another shows
## waits for it to go, then BANNER_GAP more. Level 80's name and "Power: 1B!" showed
## together until 2026-10-29 (full audit, minor 2). A waiting banner is dropped if the
## player opens another level first.
func _banner(small_text: String, small_color: Color, big_text: String, hold: float, under_bar := false) -> void:
	banner_queue.append([small_text, small_color, big_text, hold, under_bar, level_number])
	if not banner_on:
		_next_banner()


func _next_banner() -> void:
	banner_queue = banner_queue.filter(func(b): return b[5] == level_number)
	banner_on = not banner_queue.is_empty()
	if banner_on:
		var b: Array = banner_queue.pop_front()
		_show_banner(b[0], b[1], b[2], b[3], b[4])


## A banner is gone: the next may show after BANNER_GAP
func _banner_gone(layer: CanvasLayer) -> void:
	if not is_instance_valid(layer) or layer.is_queued_for_deletion():
		return
	var refit: Callable = layer.get_meta("refit")
	if get_viewport().size_changed.is_connected(refit):
		get_viewport().size_changed.disconnect(refit)
	layer.queue_free()
	get_tree().create_timer(BANNER_GAP, true, false, true).timeout.connect(_next_banner)


## Takes the banner showing away early, over 0.2 s, as Skip does
func _drop_banner() -> void:
	if not is_instance_valid(last_banner) or last_banner.is_queued_for_deletion():
		return
	var layer := last_banner
	var old: Tween = layer.get_meta("tween")
	if old != null and old.is_valid():
		old.kill()
	var band: Control = layer.get_meta("band")
	var tween := create_tween().set_ignore_time_scale(true)
	tween.tween_property(band, "modulate:a", 0.0, 0.2 * band.modulate.a)
	tween.tween_callback(_banner_gone.bind(layer))


func _show_banner(small_text: String, small_color: Color, big_text: String, hold: float, under_bar: bool) -> void:
	var screen := get_viewport().get_visible_rect().size
	var inner := 112.0 if small_text != "" else 76.0
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	last_banner = layer
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.size = Vector2(screen.x, inner + 20.0)
	var top := screen.y * 0.24
	if under_bar:
		top = _hud_bottom() + 4.0
	if hint_panel.visible:
		top = maxf(top, hint_panel.get_global_rect().end.y + (16.0 if not under_bar else 0.0))
	band.position = Vector2(0, top)
	layer.add_child(band)
	banner_bands = banner_bands.filter(func(b): return is_instance_valid(b))
	banner_bands.append(band)
	# Solid, as the numbers behind showed through at 0.9 before 2026-10-05
	var back := Panel.new()
	back.add_theme_stylebox_override("panel", UiKit.frame())
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.position = Vector2(0, 10)
	back.size = Vector2(screen.x, inner)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(back)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.position = Vector2(0, 10)
	words.size = Vector2(screen.x, inner)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(words)
	if small_text != "":
		var small := _gold_words(small_text, UiKit.BODY, screen.x)
		small.label_settings.font_color = small_color
		words.add_child(small)
	words.add_child(_gold_words(big_text, UiKit.DISPLAY if small_text != "" else UiKit.TITLE, screen.x - 40.0))
	# Stretched across again if the phone turns while it shows
	var refit := func():
		var wide := get_viewport().get_visible_rect().size.x
		band.size.x = wide
		for part in band.get_children():
			part.size.x = wide
	get_viewport().size_changed.connect(refit)
	layer.set_meta("refit", refit)
	layer.set_meta("band", band)
	# Real time, so a finisher's slow motion does not hold it up. It fades in and out with
	# Reduce motion too, without the slide: a dark band switched on and off at once over
	# the bright rooms counted toward the flash limit (full audit 2026-10-29, minor 1).
	var tween := create_tween().set_ignore_time_scale(true)
	layer.set_meta("tween", tween)
	band.modulate.a = 0.0
	tween.tween_property(band, "modulate:a", 1.0, 0.25)
	if not reduce_motion:
		words.position.x = -screen.x * 0.25
		tween.parallel().tween_property(words, "position:x", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(band, "modulate:a", 0.0, 0.4)
	tween.tween_callback(_banner_gone.bind(layer))


## The end of the climb, after level 100: the hero holds his sword up in the middle, THE
## LAND IS SAVED stands over him in big gold letters, gold confetti falls and sparkles
## twinkle behind, and the card below offers to climb again. One screen, with the bars put
## away. It was the small Level clear card until 2026-10-02.
func _show_ending() -> void:
	# The boss track gives way to chapter 1's morning, the land at peace again. The boss
	# track played on under the ending until 2026-10-07 (full audit AU6).
	_play_music(1)
	var screen := get_viewport().get_visible_rect().size
	# Over the world and its numbers, under the card
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	hud_top.visible = false
	hud_bottom.visible = false
	var sheet := TextureRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sheet.stretch_mode = TextureRect.STRETCH_SCALE
	sheet.texture = _shade([0.0, 0.3, 1.0], [0.75, 0.0, 0.0])
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sheet)
	# Gold, pale gold, white and red squares falling, and gold sparkles, none with Reduce
	# motion. Square, like the burst when an enemy breaks.
	if not reduce_motion:
		var colors := Gradient.new()
		colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		colors.offsets = PackedFloat32Array([0.0, 0.35, 0.6, 0.8, 0.92])
		colors.colors = PackedColorArray([Color("ffd23f"), GOLD, Color("fff0a8"), Color.WHITE, Color("d8344f")])
		var confetti := CPUParticles2D.new()
		confetti.amount = 90
		confetti.lifetime = 7.0
		confetti.preprocess = 7.0
		confetti.position = Vector2(screen.x / 2, -12)
		confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		confetti.emission_rect_extents = Vector2(screen.x / 2, 4)
		confetti.direction = Vector2(0, 1)
		confetti.spread = 25.0
		confetti.gravity = Vector2(0, 30)
		confetti.initial_velocity_min = 50.0
		confetti.initial_velocity_max = 110.0
		confetti.angular_velocity_min = -200.0
		confetti.angular_velocity_max = 200.0
		confetti.scale_amount_min = 5.0
		confetti.scale_amount_max = 9.0
		confetti.color_initial_ramp = colors
		layer.add_child(confetti)
		var star := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		for i in 7:
			var a := 1.0 if absi(i - 3) < 2 else 0.6
			star.set_pixel(3, i, Color(1, 1, 1, a))
			star.set_pixel(i, 3, Color(1, 1, 1, a))
		var twinkle := Curve.new()
		twinkle.add_point(Vector2(0, 0))
		twinkle.add_point(Vector2(0.5, 1))
		twinkle.add_point(Vector2(1, 0))
		var sparkles := CPUParticles2D.new()
		sparkles.texture = ImageTexture.create_from_image(star)
		sparkles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sparkles.amount = 16
		sparkles.lifetime = 1.4
		sparkles.preprocess = 1.4
		sparkles.position = screen * Vector2(0.5, 0.4)
		sparkles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		sparkles.emission_rect_extents = screen * Vector2(0.48, 0.38)
		sparkles.gravity = Vector2.ZERO
		sparkles.initial_velocity_max = 0.0
		sparkles.scale_amount_min = 2.0
		sparkles.scale_amount_max = 4.0
		sparkles.scale_amount_curve = twinkle
		sparkles.color = Color("ffe36a")
		layer.add_child(sparkles)
	var headline := _gold_words("THE LAND\nIS SAVED", 80, screen.x - 40.0)
	headline.position = Vector2(0, 30 + safe_top)
	headline.size = Vector2(screen.x, 0)
	layer.add_child(headline)
	# Laid out again if the phone turns: the words across the top, and the confetti and
	# sparkles over the whole screen
	var refit := func():
		var now := get_viewport().get_visible_rect().size
		var fitted := _gold_words(headline.text, 80, now.x - 40.0)
		headline.label_settings = fitted.label_settings
		fitted.free()
		headline.position = Vector2(0, 30 + safe_top)
		headline.size = Vector2(now.x, 0)
		headline.pivot_offset = Vector2(now.x / 2, 70)
		for child in layer.get_children():
			if child is CPUParticles2D and child.texture == null:
				child.position = Vector2(now.x / 2, -12)
				child.emission_rect_extents = Vector2(now.x / 2, 4)
			elif child is CPUParticles2D:
				child.position = now * Vector2(0.5, 0.4)
				child.emission_rect_extents = now * Vector2(0.48, 0.38)
	get_viewport().size_changed.connect(refit)
	if not reduce_motion:
		headline.pivot_offset = Vector2(screen.x / 2, 70)
		headline.scale = Vector2.ONE * 0.6
		headline.modulate.a = 0.0
		var pop := create_tween().set_parallel()
		pop.tween_property(headline, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(headline, "modulate:a", 1.0, 0.25)
	# The crown line of the last win, as a clear card shows it. A game closed on the ending
	# and opened again no longer knows it, and leaves it out.
	var body := "The Dark Lord is beaten.\nAll %d levels climbed!" % levels.size()
	if not last_win.is_empty():
		body += "\n" + _win_line()
	_show_card("You did it!", body, "Climb again", func():
		get_viewport().size_changed.disconnect(refit)
		layer.queue_free()
		hud_top.visible = true
		hud_bottom.visible = true
		owed.erase("ending")
		_commit()
		load_level())
	_show_crown()


## The warm frame in place of a flat panel: umber bricks inside a gold bevel lit from the top
## left, drawn as a 9-slice with hard pixels. It keeps the flat style's content margins, so
## nothing inside moves.
func _framed(flat: StyleBox) -> StyleBoxTexture:
	var s := UiKit.frame()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_content_margin(side, flat.get_content_margin(side))
	return s


## Puts the warm frame on the top bar's boxes, the power-ups, the advice line and the cards.
func _frame_panels() -> void:
	var panels: Array = [hud_level.get_parent().get_parent(), hud_hearts.get_parent().get_parent(), hint_panel, card]
	for sheet in [settings_sheet, hero_picker, credits_sheet, privacy_sheet, licences_sheet, looks_sheet]:
		panels.append(sheet.get_child(0).get_child(0))
	for panel in panels:
		panel.add_theme_stylebox_override("panel", _framed(panel.get_theme_stylebox("panel")))
		panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# A button draws its own icon, so its frame is a panel of its own drawn behind it
	for button in power_buttons.values() + [hud_egg, hud_gear]:
		var back := Panel.new()
		back.add_theme_stylebox_override("panel", _framed(StyleBoxEmpty.new()))
		back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		back.show_behind_parent = true
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.set_anchors_preset(Control.PRESET_FULL_RECT)
		button.add_child(back)
		button.move_child(back, 0)
		for look in ["normal", "hover", "pressed"]:
			var old: StyleBox = button.get_theme_stylebox(look)
			var empty := StyleBoxEmpty.new()
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				empty.set_content_margin(side, old.get_content_margin(side))
			button.add_theme_stylebox_override(look, empty)


# ---------- automated runs ----------

func _autoplay(spec: String) -> void:
	await _wait(1.3)
	for move in spec.split(";", false):
		var p := move.split(",")
		# A card waits for its own button; the game stays busy under a win's card. With
		# --title, the first `card` taps the title screen away.
		if move == "card" and is_instance_valid(title_layer):
			_close_title()
			await _wait(0.1)
			continue
		if move == "card":
			while not card.visible:
				await _wait(0.05)
			card_button.pressed.emit()
			await _wait(0.1)
			continue
		while busy:
			await _wait(0.05)
		# `solve` plays the Hint's moves to the end of the level
		if move == "solve":
			while not (state.won or state.dead):
				var next := Rules.next_move(state)
				if next.is_empty():
					break
				play(next.t, next.f, next.side)
				await _wait(0.1)
				# The game stays busy under a win's card
				while busy and not state.won:
					await _wait(0.05)
			continue
		# `egg` taps the egg in the top bar
		if move == "egg":
			_tap_egg()
			continue
		if move in Rules.ITEMS:
			# A scripted run skips the card that explains a power-up the first time
			taught[move] = true
			_use_power(move)
		else:
			play(int(p[0]), int(p[1]), int(p[2]) if p.size() > 2 else 0)
		await _wait(0.1)


## --uirects prints each button, box and label on the screen every second, as one `uirects` line
## of `kind|text|x|y|w|h|fits|centred` in layout units, for the alignment crops. `fits` is 0 for a
## label or button whose words need more than its rectangle gives them.
func _print_ui_rects() -> void:
	var screen := get_viewport().get_visible_rect().size
	var found := ["screen|%d|%d" % [screen.x, screen.y]]
	var walk := func(node: Node, walk: Callable) -> void:
		if node is CanvasItem and not node.is_visible_in_tree():
			return
		if node is Button or node is PanelContainer or (node is Label and not node is WorldLabel):
			var rect: Rect2 = node.get_global_rect()
			var words: String = node.text.replace("\n", " ").replace("|", "") if node is Button or node is Label else ""
			var fits: bool = node.get_combined_minimum_size().x <= rect.size.x + 0.5 and node.get_combined_minimum_size().y <= rect.size.y + 0.5
			var middle: bool = node is Button or (node is Label and node.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER)
			found.append("%s|%s|%.1f|%.1f|%.1f|%.1f|%d|%d" % [node.get_class(), words, rect.position.x, rect.position.y, rect.size.x, rect.size.y, int(fits), int(middle)])
		for child in node.get_children():
			walk.call(child, walk)
	walk.call(get_tree().root, walk)
	print("uirects " + ";;".join(found))


## --tapsizes prints every button and slider on the screen with its size in points, the
## screen's own units, after each screenshot, to check them against the 44 a finger needs.
func _print_tap_sizes() -> void:
	var points: float = DisplayServer.window_get_size().y / get_viewport().get_visible_rect().size.y
	var found := []
	var walk := func(node: Node, walk: Callable) -> void:
		if node is CanvasItem and not node.is_visible_in_tree():
			return
		if node is BaseButton or node is Slider:
			var rect: Rect2 = node.get_global_rect()
			var name: String = node.text if node is Button and node.text != "" else node.get_parent().get_child(0).text if node is Slider else str(node.icon.resource_path.get_file()) if node is Button and node.icon != null else node.name
			found.append("%s %dx%d at %d,%d" % [name, roundi(rect.size.x * points), roundi(rect.size.y * points), roundi(rect.get_center().x * points), roundi(rect.get_center().y * points)])
		for child in node.get_children():
			walk.call(child, walk)
	walk.call(get_tree().root, walk)
	print("taps at %.2f points a unit: %s" % [points, ", ".join(found)])


func _take_shots(spec: String) -> void:
	var start := Time.get_ticks_msec()
	var shots := spec.split(",", false)
	for shot in shots:
		var p := shot.split(":", true, 1)
		var at := float(p[0])
		while (Time.get_ticks_msec() - start) / 1000.0 < at:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(p[1])
		print("saved ", p[1])
		if args.has("tapsizes"):
			_print_tap_sizes()
	if args.has("quit"):
		get_tree().quit()


## A won level cracks the egg, up to ready. The save has the crack at once; the top bar
## shows it 1.70 s into the win, after the fanfare, in _play_crack.
func _crack_egg() -> void:
	if replaying:
		return
	if egg < EGG_CRACKS:
		egg += 1
		egg_crack_due = true
	_show_egg()


## Running out of hearts without the ad starts the egg over. A ready egg stays ready, so the
## player can keep it for when it helps.
func _mend_egg() -> void:
	if egg < EGG_CRACKS and not replaying:
		egg = 0
		egg_crack_due = false
		_show_egg()


## The cracks the top bar shows: one fewer than the save while a win's crack waits to play
func _egg_shown() -> int:
	return maxi(0, egg - 1) if egg_crack_due else egg


## The egg's picture for its cracks. A ready egg wobbles every second or so, glows, and a
## gold ring pulses out of it every 2.4 s, except with Reduce motion.
func _show_egg() -> void:
	if hud_egg == null:
		return
	var shown := _egg_shown()
	egg_picture.texture = load("res://sprites/ui/egg-%d.png" % shown)
	var ready := shown >= EGG_CRACKS
	egg_glow.visible = ready
	if ready:
		if egg_shake == null or not egg_shake.is_valid():
			egg_shake = egg_picture.create_tween().set_loops()
			for side in [-0.22, 0.22, -0.16, 0.16, 0.0]:
				egg_shake.tween_property(egg_picture, "rotation", side, 0.06)
			egg_shake.tween_interval(0.0 if reduce_motion else 0.9)
		egg_picture.modulate = Color(1.25, 1.15, 0.85)
		if not reduce_motion and (egg_ring_pulse == null or not egg_ring_pulse.is_valid()):
			egg_ring.visible = true
			egg_ring_pulse = egg_ring.create_tween().set_loops()
			egg_ring_pulse.tween_property(egg_ring, "scale", Vector2.ONE * 1.8, 0.6).from(Vector2.ONE * 0.9)
			egg_ring_pulse.parallel().tween_property(egg_ring, "modulate:a", 0.0, 0.6).from(0.6)
			egg_ring_pulse.tween_interval(1.8)
	else:
		if egg_shake != null and egg_shake.is_valid():
			egg_shake.kill()
		egg_shake = null
		egg_picture.rotation = 0.0
		egg_picture.modulate = Color.WHITE
	if not ready or reduce_motion:
		if egg_ring_pulse != null and egg_ring_pulse.is_valid():
			egg_ring_pulse.kill()
		egg_ring_pulse = null
		egg_ring.visible = false


## A tap on the egg opens it when ready, or says how far it has to go. While a win's crack
## waits or plays, the tap does nothing, so the egg cannot open under its own crack.
func _tap_egg() -> void:
	if egg_crack_due or egg_cracking:
		return
	if egg < EGG_CRACKS:
		_sfx("click")
		var left := EGG_CRACKS - egg
		var risk := "Running out of hearts starts it over, unless you watch the ad." if ads.is_offered() else "Running out of hearts starts it over."
		_say("Clear %d more level%s to crack the egg. %s It holds 1 to 3 power-ups." % [left, "" if left == 1 else "s", risk])
		return
	if busy or card.visible or is_instance_valid(story_player) or is_instance_valid(title_layer):
		return
	_open_egg()


## The prizes: 2, 1 and 3 in the first three eggs (EGG_BEGINNER), then one to three from
## EGG_COUNT. Each is drawn from EGG_ODDS.
func _egg_prizes() -> Array:
	var count := 1
	if egg_opened < EGG_BEGINNER.size():
		count = EGG_BEGINNER[egg_opened]
	else:
		var roll := randi() % 10
		for i in EGG_COUNT.size():
			roll -= EGG_COUNT[i]
			if roll < 0:
				count = i + 1
				break
	var prizes := []
	for n in count:
		var pick := randi() % 10
		for id in Rules.ITEMS:
			pick -= EGG_ODDS[id]
			if pick < 0:
				prizes.append(id)
				break
	return prizes


## Opens a ready egg. The prizes, the empty egg and the count of eggs opened are saved
## together before it plays, so closing the game in the middle neither loses a prize nor
## gives it twice.
func _open_egg() -> void:
	var prizes := _egg_prizes()
	# --eggprizes=hint,bomb picks them, for a test
	var picked := Array(args.get("eggprizes", "").split(",", false)).filter(func(id): return id in Rules.ITEMS)
	if not picked.is_empty():
		prizes = picked.slice(0, 3)
	for prize in prizes:
		items[prize] = items.get(prize, 0) + 1
	egg = 0
	egg_crack_due = false
	egg_opened += 1
	_commit()
	await _egg_opening(prizes, egg_opened > EGG_BEGINNER.size())
	_show_egg()
	_show_powers()


## With --eggtimes, prints `egg BEAT MS`, MS since `since`, for QA to hold against the
## tables in design/egg-opening-v1.md.
func _egg_beat(beat: String, since: int) -> void:
	if args.has("eggtimes"):
		print("egg %s %d" % [beat, Time.get_ticks_msec() - since])


## Seconds since `start`, a tick count
func _since(start: int) -> float:
	return (Time.get_ticks_msec() - start) / 1000.0


## Waits until `seconds` after `start`
func _egg_until(start: int, seconds: float) -> void:
	while _since(start) < seconds:
		await get_tree().process_frame


## Plays `name` once the audio department has made it (audio/SOURCES.md), and its stand-in
## until then, so a new file drops in with no change here.
func _egg_sound(name: String, db: float, pitch: float, stand_in: Callable) -> void:
	if ResourceLoader.exists("res://sounds/%s.mp3" % name):
		_sfx(name, db, pitch)
	else:
		stand_in.call()


## Every big light beat of the egg asks here first. One less than EGG_LIGHT_GAP_MS after the
## last keeps its motion and sound and loses its light. Reduce motion has none.
func _egg_light() -> bool:
	var now := Time.get_ticks_msec()
	if reduce_motion or now - egg_light_at < EGG_LIGHT_GAP_MS:
		return false
	egg_light_at = now
	return true


## Moment A of design/egg-opening-v1.md: 1.70 s into a win, the top-bar egg lifts on a copy
## above the bar, grows, winds up and takes its new crack, then goes back. It takes no input,
## so the card's buttons work through it, and a level opened under it does not stop it.
## Crack 3 makes it ready: a hop, a chime and the ready glow.
func _play_crack(won_at: int) -> void:
	if not egg_crack_due or hud_egg == null:
		return
	egg_crack_due = false
	egg_cracking = true
	var start := Time.get_ticks_msec()
	if args.has("eggtimes"):
		print("egg crack-wait %d" % (start - won_at))
	var cracks := egg
	var ready := cracks >= EGG_CRACKS
	var calm := reduce_motion
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var home := egg_picture.get_global_rect().get_center()
	var tall := egg_picture.size.y
	var grown := 2.6 if ready else 2.2
	var drop := 0.0 if calm else 30.0
	var lifted := Node2D.new()
	lifted.position = home
	layer.add_child(lifted)
	var glow := Sprite2D.new()
	glow.texture = _soft_dot()
	glow.scale = Vector2.ONE * tall * 1.6 / 64.0
	glow.modulate = Color(GOLD, 0.0)
	var glow_add := CanvasItemMaterial.new()
	glow_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = glow_add
	lifted.add_child(glow)
	var shell := Sprite2D.new()
	shell.texture = egg_picture.texture
	shell.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var fit := tall / maxf(shell.texture.get_width(), shell.texture.get_height())
	shell.scale = Vector2.ONE * fit
	lifted.add_child(shell)
	egg_picture.visible = false
	egg_glow.visible = false
	_egg_beat("crack-rise", start)
	if not calm:
		var rise := create_tween().set_parallel()
		rise.tween_property(lifted, "scale", Vector2.ONE * grown, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(lifted, "position", home + Vector2(0, drop), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		rise.tween_property(glow, "modulate:a", 0.4, 0.2)
		# The wind-up: it tips one way, the other and back
		var lean := deg_to_rad(10.0 if ready else 8.0)
		var tip := create_tween()
		tip.tween_interval(0.2)
		tip.tween_property(shell, "rotation", -lean, 0.0667)
		tip.tween_property(shell, "rotation", lean, 0.0667)
		tip.tween_property(shell, "rotation", 0.0, 0.0667)
	await _egg_until(start, 0.40)
	# The hit: the new crack, a squash, chips and sparks
	_egg_beat("crack-hit", start)
	var cracked := load("res://sprites/ui/egg-%d.png" % cracks)
	var pitch := 1.1 if ready else 1.0
	_egg_sound("egg-crack", 0.0, pitch, func():
		_sfx("click", 0.0, 0.7 * pitch)
		_sfx("gem", -4.0, 0.8 * pitch))
	_buzz(15)
	var big := grown if not calm else 1.0
	var at := home + Vector2(0, drop)
	if calm:
		var next := Sprite2D.new()
		next.texture = cracked
		next.scale = shell.scale
		next.modulate.a = 0.0
		lifted.add_child(next)
		var swap := next.create_tween()
		swap.tween_property(next, "modulate:a", 1.0, 0.15)
		swap.tween_callback(func():
			shell.texture = cracked
			next.queue_free())
	else:
		shell.texture = cracked
		var squash := create_tween()
		squash.tween_property(shell, "scale", Vector2(fit * 1.15, fit * 0.85), 0.05)
		squash.tween_property(shell, "scale", Vector2.ONE * fit, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		shell.modulate = Color(1.4, 1.4, 1.4)
		create_tween().tween_property(shell, "modulate", Color.WHITE, 0.25)
		_egg_chips(layer, at, tall * big / EGG_BIG.y, 3 if ready else 2, 0.25, 0.4)
		_pixel_burst(layer, at, GOLD, 8 if ready else 6, 4.0)
	await _egg_until(start, 0.45 if not ready else 0.65)
	var words: Label
	if ready:
		# Ready: a small hop, the ready tint, the glow up and a higher chime
		_egg_beat("crack-ready", start)
		_sfx("gem", 0.0, 1.25)
		_buzz(25)
		var tint := Color(1.25, 1.15, 0.85)
		if calm:
			create_tween().tween_property(shell, "modulate", tint, 0.15)
		else:
			shell.modulate = tint
			var hop := create_tween()
			hop.tween_property(shell, "position:y", -6.0 / big, 0.08).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			hop.tween_property(shell, "position:y", 0.0, 0.12).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			create_tween().tween_property(glow, "modulate:a", 0.8, 0.1)
			_pixel_burst(layer, at, GOLD, 14, 4.0)
		await _egg_until(start, 0.75)
	# On a short screen the words wait until VICTORY! has gone: "2/3" covered it for about
	# half a second at 320 x 568 (producer, 2026-10-30). Their fade waits as long.
	var planned := _since(start)
	if get_viewport().get_visible_rect().size.y < SHORT_SCREEN:
		while victory_up:
			await get_tree().process_frame
	var late := maxf(0.0, _since(start) - planned)
	if late > 0.0:
		_egg_beat("crack-words-wait", start)
	var fade_from := (1.30 if ready else 0.75) + late
	var fade_to := (1.60 if ready else 1.00) + late
	# With the next level already open they would cross its advice. load_level hides words that
	# are up, and these came after it on short phones (polish QA re-check, minor 5).
	if state.won:
		words = _gold_words("Egg ready!" if ready else "%d/%d" % [cracks, EGG_CRACKS], UiKit.BODY, 160.0)
		crack_words = words
		words.size = Vector2(160, 40)
		words.position = Vector2(at.x - 80.0, at.y + tall * big / 2 + 2.0)
		layer.add_child(words)
		var shown_at := _since(start)
		var float_up := create_tween().set_parallel()
		if not calm:
			float_up.tween_property(words, "position:y", words.position.y - 12.0, fade_to - shown_at)
		float_up.tween_property(words, "modulate:a", 0.0, fade_to - fade_from).set_delay(fade_from - shown_at)
	# Back to its place in the bar
	await _egg_until(start, 1.10 if ready else 0.55)
	var back_time := 0.35 if ready else 0.30
	if not calm:
		var back := create_tween().set_parallel()
		back.tween_property(lifted, "scale", Vector2.ONE, back_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		back.tween_property(lifted, "position", home, back_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if ready:
			# The glow shrinks with it to the ready egg's own, 1.2 times its size at 50%
			back.tween_property(glow, "scale", Vector2.ONE * tall * 1.2 / 64.0, back_time)
			back.tween_property(glow, "modulate:a", 0.5, back_time)
		else:
			back.tween_property(glow, "modulate:a", 0.0, back_time)
	await _egg_until(start, (1.10 if ready else 0.55) + back_time)
	_egg_beat("crack-end", start)
	lifted.queue_free()
	egg_cracking = false
	egg_picture.visible = true
	_show_egg()
	await _egg_until(start, fade_to)
	layer.queue_free()


## Moment B of design/egg-opening-v1.md, the opening. The egg is Tuan's pick of 2026-10-05,
## drawn by an image model in the items' style and cut up by art/tools/egg_frames.py. It
## flies to the middle, holds a breath, and shakes three times 0.45 s apart, harder each
## time, a fourth time with gold rain when it holds three. The tip blows off, every beam
## rises at once so the count shows, and a reel at the top of each beam spins the four
## power-ups at 10 a second over a fountain of gold sparks. Each reel stops hard on its prize
## with a white star, a ring and a higher chime, the middle of three last. Three prizes are
## the jackpot, as Tuan asked: "it's like popping out three like jackpot". The reel shows
## the prize, it does not choose it: the prizes are saved before this plays.
## From the fourth egg (`hurry`), a tap brings the next beat forward; no tap skips a stop.
func _egg_opening(prizes: Array, hurry: bool) -> void:
	busy = true
	# The advice box fades out while the egg opens, and back after: "Rare!" covered the
	# level-1 tip at 320 and 360 wide (producer, 2026-10-30)
	tip_holder.create_tween().tween_property(tip_holder, "modulate:a", 0.0, 0.2)
	var n := prizes.size()
	var calm := reduce_motion
	# The buttons count up as each prize lands, so they start without them
	_show_powers()
	for prize in prizes:
		var count: Label = power_buttons[prize].get_node("count")
		count.text = str(int(count.text) - 1)
		_badge_look(count, int(count.text))
	var screen := get_viewport().get_visible_rect().size
	var buttons_top: float = power_buttons["hint"].get_global_rect().position.y - 10.0
	var zoom := minf(screen.x * 0.62 / EGG_BODY_W, buttons_top * 0.5 / EGG_BIG.y)
	var middle := Vector2(screen.x / 2, buttons_top - 20.0 - EGG_BIG.y * zoom / 2)
	# The opening, where the tip breaks off
	var opening := middle + Vector2(0, (EGG_CRACK_Y - EGG_BIG.y / 2) * zoom)
	# The prizes stand in a row above the egg, the middle one of three a little higher
	var spread := minf(115.0, screen.x / 2 - 60.0)
	var rise := clampf(opening.y - 190.0, 130.0, 280.0)
	var spots := []
	for i in n:
		var lift := 26.0 if n == 3 and i == 1 else 0.0
		spots.append(Vector2(middle.x + (i - (n - 1) / 2.0) * spread, opening.y - rise - lift))
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	# The level dims, but not the power-ups, so the prizes have somewhere to go
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0)
	dim.size = Vector2(screen.x, buttons_top)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	# Behind the egg, a halo round it and a light inside its opening
	var glow := Sprite2D.new()
	glow.texture = _soft_dot()
	glow.position = opening
	var glow_size := Vector2.ONE * EGG_BODY_W * zoom * 1.4 / 64.0
	glow.scale = glow_size
	glow.modulate = Color(GOLD, 0.0)
	var glow_add := CanvasItemMaterial.new()
	glow_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = glow_add
	layer.add_child(glow)
	# One beam per prize, from inside the egg up to the prize's place
	var beams := []
	for spot in spots:
		var reach: Vector2 = spot - opening
		var length := reach.length() + 30.0
		var beam := Control.new()
		beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
		beam.position = opening + Vector2(0, 12.0 * zoom)
		beam.rotation = reach.angle() + PI / 2
		beam.scale = Vector2(1, 0)
		# Light adds to what is behind it, so crossing beams shine brighter
		var light := CanvasItemMaterial.new()
		light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		beam.material = light
		beam.draw.connect(func():
			var narrow := 16.0
			var wide := 40.0
			beam.draw_polygon(PackedVector2Array([Vector2(-narrow, 0), Vector2(narrow, 0), Vector2(wide, -length), Vector2(-wide, -length)]),
				PackedColorArray([Color(1.0, 0.9, 0.5, 0.8), Color(1.0, 0.9, 0.5, 0.8), Color(1.0, 0.75, 0.3, 0.1), Color(1.0, 0.75, 0.3, 0.1)]))
			# A white core down the middle
			beam.draw_polygon(PackedVector2Array([Vector2(-narrow * 0.4, 0), Vector2(narrow * 0.4, 0), Vector2(6, -length), Vector2(-6, -length)]),
				PackedColorArray([Color(1, 1, 0.9, 0.8), Color(1, 1, 0.9, 0.8), Color(1, 1, 0.9, 0.0), Color(1, 1, 0.9, 0.0)])))
		layer.add_child(beam)
		beams.append(beam)
	var shell := Sprite2D.new()
	shell.texture = load("res://sprites/ui/egg-big-3.png")
	layer.add_child(shell)
	var bottom := Sprite2D.new()
	bottom.texture = load("res://sprites/ui/egg-big-bottom.png")
	bottom.position = middle
	bottom.scale = Vector2.ONE * zoom
	bottom.visible = false
	layer.add_child(bottom)
	egg_picture.visible = false
	egg_glow.visible = false
	egg_ring.visible = false
	# Every tap on the screen while it plays is kept for the next beat to read
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(event: InputEvent):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
			egg_tapped = true)
	layer.add_child(catcher)
	egg_tapped = false
	var start := Time.get_ticks_msec()

	# The lift: from the top bar to the middle
	_egg_beat("lift", start)
	_sfx("click")
	_sfx("boss-pan", -6.0)
	_buzz(10)
	# The music stays down for the whole opening
	_duck_music(5.5 if n == 3 else 3.85 + 0.5 * (n - 1))
	var lift_in := create_tween().set_parallel()
	lift_in.tween_property(dim, "color:a", 0.75, 0.4)
	if calm:
		shell.position = middle
		shell.scale = Vector2.ONE * zoom
		shell.modulate.a = 0.0
		lift_in.tween_property(shell, "modulate:a", 1.0, 0.3)
	else:
		shell.position = egg_picture.get_global_rect().get_center()
		shell.scale = Vector2.ONE * egg_picture.size.y / EGG_BIG.y * 1.3
		lift_in.tween_property(shell, "position", middle, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lift_in.tween_property(shell, "scale", Vector2.ONE * zoom, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await _egg_until(start, 0.45)
	# The settle: a held breath, the glow coming up behind it
	create_tween().tween_property(glow, "modulate:a", 0.25, 0.15)

	# The shakes, 0.45 s apart, and a fourth when it holds three. From the fourth egg a tap
	# starts the next one now, once the last started 0.20 s ago. Lift taps count for nothing.
	var last := 0.25
	var due := 0.60
	var shakes := 4 if n == 3 else 3
	for i in shakes:
		last = await _egg_hold(start, due, last, 0.20, hurry)
		_egg_beat("shake%d" % (i + 1), start)
		var fourth := i == 3
		var turn := deg_to_rad([4.0, 7.0, 10.0, 13.0][i])
		var squash: float = [0.06, 0.09, 0.12, 0.15][i]
		if fourth:
			_sfx("crown", 0.0, 1.15)
		else:
			var pitch: float = [0.9, 1.0, 1.1][i]
			_egg_sound("egg-crack", 0.0, pitch, func(): _sfx("click", -4.0, [0.8, 0.95, 1.1][i]))
		_buzz([10, 15, 20, 25][i])
		if not calm:
			var wobble := create_tween()
			wobble.tween_property(shell, "scale", Vector2(zoom * (1 + squash), zoom * (1 - squash)), 0.06)
			wobble.parallel().tween_property(shell, "rotation", -turn, 0.06)
			wobble.tween_property(shell, "scale", Vector2(zoom * (1 - squash * 0.6), zoom * (1 + squash * 0.6)), 0.08)
			wobble.parallel().tween_property(shell, "rotation", turn, 0.08)
			wobble.tween_property(shell, "scale", Vector2.ONE * zoom, 0.07)
			wobble.parallel().tween_property(shell, "rotation", 0.0, 0.07)
			if fourth:
				_gold_rain(layer, screen)
			else:
				_egg_chips(layer, opening, zoom, 1 + i)
				_pixel_burst(layer, opening + Vector2(randf_range(-60.0, 60.0) * zoom, 0), GOLD, [4, 7, 10][i])
			if _egg_light():
				var flare := create_tween()
				flare.tween_property(shell, "modulate", Color(1.15 + 0.08 * i, 1.1 + 0.06 * i, 1.0), 0.05)
				flare.parallel().tween_property(glow, "modulate:a", [0.35, 0.55, 0.75, 0.9][i], 0.05)
				flare.tween_property(shell, "modulate", Color.WHITE, 0.2)
				flare.parallel().tween_property(glow, "modulate:a", 0.25, 0.2)
		due = last + 0.45

	# The break: the tip blows off with chips of shell, a white flash, and the rest stays
	last = await _egg_hold(start, due, last, 0.20, hurry)
	var broke := last
	_egg_beat("break", start)
	_sfx("chest")
	_buzz(30)
	if calm:
		bottom.visible = true
		bottom.modulate.a = 0.0
		var swap := create_tween().set_parallel()
		swap.tween_property(bottom, "modulate:a", 1.0, 0.15)
		swap.tween_property(shell, "modulate:a", 0.0, 0.15)
		swap.tween_property(glow, "modulate:a", 0.6, 0.3)
	else:
		shake = maxf(shake, 0.2)
		if _egg_light():
			var shine := create_tween()
			shine.tween_property(glow, "modulate:a", 0.9, 0.1)
			shine.parallel().tween_property(glow, "scale", glow_size * 1.3, 0.2)
			if _flash_allowed():
				var flash := ColorRect.new()
				flash.color = Color(1, 0.97, 0.85, 0.75)
				flash.size = screen
				flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
				layer.add_child(flash)
				var fade := create_tween()
				fade.tween_property(flash, "color:a", 0.0, 0.15)
				fade.tween_callback(flash.queue_free)
		else:
			# No light this time: the glow comes up as a slow ramp instead, not a flash
			var ramp := create_tween().set_parallel()
			ramp.tween_property(glow, "modulate:a", 0.9, 0.3)
			ramp.tween_property(glow, "scale", glow_size * 1.3, 0.3)
		shell.visible = false
		bottom.visible = true
		var tip := Sprite2D.new()
		tip.texture = load("res://sprites/ui/egg-big-top.png")
		tip.position = middle
		tip.scale = Vector2.ONE * zoom
		layer.add_child(tip)
		var off := create_tween().set_parallel()
		off.tween_property(tip, "position", middle + Vector2(screen.x * 0.55, -screen.y * 0.45), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		off.tween_property(tip, "rotation", 4.0, 0.6)
		off.tween_property(tip, "modulate:a", 0.0, 0.25).set_delay(0.35)
		off.chain().tween_callback(tip.queue_free)
		_egg_chips(layer, opening, zoom, 6)
		_pixel_burst(layer, opening, GOLD, 24)
		# The open egg bobs once as the tip leaves it
		var bob := create_tween()
		bob.tween_property(bottom, "scale", Vector2(zoom * 1.08, zoom * 0.92), 0.06)
		bob.tween_property(bottom, "scale", Vector2.ONE * zoom, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var lit_glow := glow_size * (1.0 if calm else 1.3)

	# Every beam rises at once, so the count shows before the first prize
	await _egg_until(start, broke + 0.10)
	_egg_beat("beams", start)
	for beam in beams:
		if calm:
			beam.scale = Vector2.ONE
			beam.modulate.a = 0.0
			create_tween().tween_property(beam, "modulate:a", 1.0, 0.18)
		else:
			create_tween().tween_property(beam, "scale:y", 1.0, 0.18).set_ease(Tween.EASE_OUT)

	# The reels
	await _egg_until(start, broke + 0.15)
	_egg_beat("reels", start)
	# The reels keep time from when they were due, not the frame that started them
	var reels_at := start + roundi((broke + 0.15) * 1000.0)
	# Reel k in the order of stopping spins 10 + 4k steps at 10 a second; the middle of three
	# stops last. Its first icon is picked so the last step lands on the prize.
	var order := [0, 2, 1] if n == 3 else range(n)
	var reels := []
	reels.resize(n)
	for k in n:
		var i: int = order[k]
		var steps := 10 + 4 * k
		var first := posmod(EGG_LOOP.find(prizes[i]) - steps, EGG_LOOP.size())
		reels[i] = _egg_reel(layer, spots[i], first, steps, calm)
	# The dim warms to a dark gold and the glow grows, slowly, while they spin
	var warm := create_tween().set_parallel()
	warm.tween_property(dim, "color", Color(0.10, 0.07, 0, 0.78), 1.2).set_trans(Tween.TRANS_SINE)
	warm.tween_property(glow, "scale", lit_glow * 1.15, 1.2).set_trans(Tween.TRANS_SINE)
	# A fountain of gold sparks out of the opening, the egg's version of the coin spray
	var fountain: CPUParticles2D = null
	if not calm:
		fountain = _egg_fountain(opening, 70, false)
		layer.add_child(fountain)
		fountain.emitting = true
	var bed := ResourceLoader.exists("res://sounds/egg-reel.mp3")
	if bed:
		_sfx("egg-reel")
	var stopped := 0
	var next_tick := 0.0
	var last_stop := 0.0
	var icons := []
	icons.resize(n)
	var shown_parts := [bottom, dim, glow] + beams
	var turns: Array[Tween] = []
	var single := n == 1
	while stopped < n:
		await get_tree().process_frame
		var t := _since(reels_at)
		var reel: Dictionary = reels[order[stopped]]
		# From the fourth egg a tap stops the next reel the next time its prize comes round, at
		# most 0.3 s on, once 0.30 s have passed since the last stop
		if egg_tapped:
			egg_tapped = false
			if hurry and t - last_stop >= 0.30:
				var now_step := floori(t * 10.0)
				var land: int = now_step + posmod(reel.steps - now_step, EGG_LOOP.size())
				reel.target = mini(reel.target, maxi(land, 1))
		for r in reels:
			if not r.stopped:
				r.step = minf(t * 10.0, float(r.target))
				r.strip.queue_redraw()
		if t * 10.0 >= reel.target:
			var i: int = order[stopped]
			_egg_beat("stop%d" % (stopped + 1), start)
			last_stop = reel.target / 10.0
			icons[i] = _egg_stop(layer, reel, prizes[i], spots[i], stopped, single, spread, shown_parts, turns)
			stopped += 1
			continue
		if t >= next_tick:
			_egg_sound("egg-tick", 0.0, 1.5 + 0.1 * stopped, func(): _sfx("click", -10.0, 1.5 + 0.1 * stopped))
			next_tick += 0.1
	var stop_t := broke + 0.15 + last_stop
	# The ticks are over; the fountain runs on 0.2 s, and the light eases back
	if bed:
		_fade_sound("egg-reel", 0.15)
	warm.kill()
	var ease_back := create_tween().set_parallel()
	ease_back.tween_property(dim, "color", Color(0, 0, 0, 0.75), 0.3)
	ease_back.tween_property(glow, "scale", lit_glow, 0.3)
	if fountain != null:
		get_tree().create_timer(0.2).timeout.connect(fountain.set.bind("emitting", false))
	var read_from := stop_t
	if n == 3:
		# The jackpot: a gold flash, the word slams in, gold bursts round it
		await _egg_until(start, stop_t + 0.35)
		read_from = stop_t + 0.35
		_egg_beat("jackpot", start)
		_sfx("win", -3.0)
		_buzz(40)
		if not calm:
			shake = maxf(shake, 0.25)
			var spray := _egg_fountain(opening, 40, true)
			layer.add_child(spray)
			spray.emitting = true
		if _egg_light() and _flash_allowed():
			var gold_flash := ColorRect.new()
			gold_flash.color = Color(GOLD, 0.45)
			gold_flash.size = screen
			gold_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(gold_flash)
			var flash_out := create_tween()
			flash_out.tween_property(gold_flash, "color:a", 0.0, 0.3)
			flash_out.tween_callback(gold_flash.queue_free)
		var jackpot := _gold_words("JACKPOT!", UiKit.DISPLAY, screen.x - 40.0)
		jackpot.size = Vector2(screen.x - 40.0, 90)
		jackpot.position = Vector2(20, maxf(spots[1].y - 190.0, 70.0))
		jackpot.pivot_offset = jackpot.size / 2
		jackpot.modulate.a = 0.0
		layer.add_child(jackpot)
		shown_parts.append(jackpot)
		if calm:
			create_tween().tween_property(jackpot, "modulate:a", 1.0, 0.15)
		else:
			jackpot.scale = Vector2.ONE * 2.4
			var slam := create_tween().set_parallel()
			slam.tween_property(jackpot, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			slam.tween_property(jackpot, "modulate:a", 1.0, 0.12)
			# Bound to the layer, so it ends with it
			var sway := layer.create_tween().set_loops()
			sway.tween_property(jackpot, "rotation", 0.05, 0.5).set_trans(Tween.TRANS_SINE)
			sway.tween_property(jackpot, "rotation", -0.05, 0.5).set_trans(Tween.TRANS_SINE)
			turns.append(sway)
			for k in 5:
				_pixel_burst(layer, Vector2(screen.x * (0.1 + 0.2 * k), jackpot.position.y + 45.0 + randf_range(-30.0, 30.0)), GOLD, 10)

	# Time to read the names. A tap 0.35 s after the last stop or the slam sends them home,
	# on every egg.
	egg_tapped = false
	var home := read_from + (0.55 if n == 3 else 0.70)
	while _since(start) < home:
		await get_tree().process_frame
		if egg_tapped:
			egg_tapped = false
			if _since(start) - read_from >= 0.35:
				home = _since(start)
				break
	# Each prize flies down to its button, one every 0.10 s, and the button's count goes up
	# as it lands
	_egg_beat("home", start)
	var away := create_tween().set_parallel()
	for part in shown_parts:
		# The dim goes over the whole 0.55 s flight home. Gone in 0.3 s it counted as a
		# flash in the video analyzer's literal test (egg pass, 2026-10-30).
		away.tween_property(part, "modulate:a", 0.0, 0.55 if part == dim else 0.3)
	for i in n:
		var prize: String = prizes[i]
		var button: Button = power_buttons[prize]
		var landing := button.get_global_rect().get_center()
		var flight := create_tween().set_parallel()
		flight.tween_property(icons[i], "position", landing, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.10 * i)
		flight.tween_property(icons[i], "scale", icons[i].scale * 0.5, 0.4).set_delay(0.10 * i)
		flight.chain().tween_callback(func():
			icons[i].visible = false
			_sfx("click")
			_buzz(15)
			var count: Label = button.get_node("count")
			count.text = str(int(count.text) + 1)
			_badge_look(count, int(count.text))
			button.pivot_offset = button.size / 2
			var pop := create_tween()
			pop.tween_property(button, "scale", Vector2.ONE * 1.3, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop.tween_property(button, "scale", Vector2.ONE, 0.18))
	await _egg_until(start, home + 0.55 + 0.10 * (n - 1))
	_egg_beat("end", start)
	# The rays' endless turns stop before their layer goes. Left to find their rays freed,
	# two of them crashed the browser tab, 2026-10-05.
	for turn in turns:
		if turn.is_valid():
			turn.kill()
	layer.queue_free()
	egg_picture.visible = true
	tip_holder.create_tween().tween_property(tip_holder, "modulate:a", 1.0, 0.2)
	busy = false


## Waits for the opening's next beat, due `due` seconds after `start`, and returns its time:
## `due`, so the beats after it keep to the table and a late frame does not add up, or now
## if a tap brought it forward. From the fourth egg (`hurry`) a tap does that once `gap`
## seconds have passed since the last beat at `since`; an earlier tap counts for nothing.
func _egg_hold(start: int, due: float, since: float, gap: float, hurry: bool) -> float:
	while _since(start) < due:
		if egg_tapped:
			egg_tapped = false
			if hurry and _since(start) - since >= gap:
				return _since(start)
		await get_tree().process_frame
	return due


## One reel: a window 72 by 168 on a dark plate with a gold edge, centred on its prize's
## place, where the four power-up icons scroll up at 72 points a step. `first` is the icon at
## step 0. With Reduce motion the window stays still and empty until the stop.
func _egg_reel(layer: CanvasLayer, at: Vector2, first: int, steps: int, calm: bool) -> Dictionary:
	var size := Vector2(72, 168)
	var window := Control.new()
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.size = size
	window.position = at - size / 2
	window.pivot_offset = size / 2
	window.clip_contents = true
	layer.add_child(window)
	var plate := Panel.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size = size
	# The badge's plate: an ink line and a 2 point gold edge round a dark face
	plate.add_theme_stylebox_override("panel", UiKit.nine("badge", 4))
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	window.add_child(plate)
	var reel := { "window": window, "first": first, "steps": steps, "target": steps, "step": 0.0, "stopped": false }
	var strip := Control.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.size = size
	strip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pictures := EGG_LOOP.map(func(id): return load("res://sprites/ui/power-%s.png" % id))
	if not calm:
		strip.draw.connect(func():
			var s: float = reel.step
			for m in range(floori(s) - 2, floori(s) + 3):
				var offset := (m - s) * 72.0
				var middle_y := size.y / 2 + offset
				# The icons fade out over the window's top and bottom 40 points
				var alpha := clampf((size.y / 2 - absf(offset)) / 40.0, 0.0, 1.0)
				if alpha <= 0.0:
					continue
				strip.draw_texture_rect(pictures[posmod(first + m, EGG_LOOP.size())], Rect2(size.x / 2 - 32, middle_y - 32, 64, 64), false, Color(1, 1, 1, alpha)))
	window.add_child(strip)
	reel.strip = strip
	# It opens at the top of its beam
	if calm:
		window.modulate.a = 0.0
		create_tween().tween_property(window, "modulate:a", 1.0, 0.1)
	else:
		window.scale = Vector2(1, 0)
		create_tween().tween_property(window, "scale:y", 1.0, 0.1).set_ease(Tween.EASE_OUT)
	return reel


## A reel stops on its prize: the window fades in 0.1 s and the prize takes its place with a
## white star, a ring, rays in its colour and a chime that climbs with each stop. A Wave gets
## a purple ring after the white one, "Rare!" and the Wave's boom. Returns the prize's icon.
func _egg_stop(layer: CanvasLayer, reel: Dictionary, prize: String, at: Vector2, k: int, single: bool, spread: float, shown_parts: Array, turns: Array[Tween]) -> Sprite2D:
	var calm := reduce_motion
	reel.stopped = true
	reel.step = float(reel.target)
	reel.strip.queue_redraw()
	var window: Control = reel.window
	var close := create_tween()
	close.tween_property(window, "modulate:a", 0.0, 0.1)
	close.tween_callback(window.queue_free)
	var colour: Color = EGG_COLOURS[prize]
	var wave := prize == "shockwave"
	_sfx("gem", 0.0, 1.0 + 0.18 * k)
	_buzz(15 + 5 * k)
	var reach := 150.0 if single else 90.0
	var rays := Control.new()
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.position = at
	rays.scale = Vector2.ZERO
	rays.draw.connect(func():
		for r in 16:
			var a := TAU * r / 16.0
			rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.05) * reach, Vector2.from_angle(a + 0.05) * reach]), Color(colour, 0.25)))
	layer.add_child(rays)
	shown_parts.append(rays)
	var icon := Sprite2D.new()
	icon.texture = load("res://sprites/ui/power-%s.png" % prize)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.position = at
	# Scales as if every icon were 128 pixels, so 0.5 is the reel's 64 points
	var unit := 128.0 / icon.texture.get_width()
	layer.add_child(icon)
	var width := 280.0 if single else spread
	var name := _gold_words(EGG_NAMES[prize], UiKit.TITLE if single else UiKit.BODY, width)
	name.label_settings.font_color = colour
	name.size = Vector2(width, 60)
	name.position = Vector2(at.x - width / 2, at.y + 40)
	name.modulate.a = 0.0
	layer.add_child(name)
	shown_parts.append(name)
	var pop := create_tween().set_parallel()
	pop.tween_property(name, "modulate:a", 1.0, 0.15).set_delay(0.1)
	pop.tween_property(rays, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if calm:
		# The prize fades in where the reel was, with a soft glow in place of the star and ring
		icon.scale = Vector2.ONE * 0.68 * unit
		icon.modulate.a = 0.0
		pop.tween_property(icon, "modulate:a", 1.0, 0.15)
		var soft := Sprite2D.new()
		soft.texture = _soft_dot()
		soft.position = at
		soft.scale = Vector2.ONE * 110.0 / 64.0
		soft.modulate = Color(colour, 0.0)
		layer.add_child(soft)
		layer.move_child(soft, icon.get_index())
		shown_parts.append(soft)
		pop.tween_property(soft, "modulate:a", 0.5, 0.15)
	else:
		icon.scale = Vector2.ONE * 0.5 * unit
		pop.tween_property(icon, "scale", Vector2.ONE * unit, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(icon, "scale", Vector2.ONE * 0.68 * unit, 0.15).set_delay(0.15)
		var star := Sprite2D.new()
		star.texture = load("res://sprites/fx/star.png")
		star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		star.position = at
		star.scale = Vector2.ONE * 4.0
		layer.add_child(star)
		var twinkle := create_tween()
		twinkle.tween_property(star, "modulate:a", 0.0, 0.15)
		twinkle.tween_callback(star.queue_free)
		_egg_ring(layer, at, Color.WHITE, 0.0)
		if wave:
			_egg_ring(layer, at, EGG_COLOURS.shockwave, 0.1)
		_pixel_burst(layer, at, colour, 12 if single else 9)
		# Bound to the layer, so the endless turn ends with it
		var turn := layer.create_tween().set_loops()
		turn.tween_property(rays, "rotation", TAU, 9.0).from(0.0)
		turns.append(turn)
		if wave:
			turn.set_speed_scale(4.0)
			get_tree().create_timer(0.4).timeout.connect(func():
				if turn.is_valid():
					turn.set_speed_scale(1.0))
	if wave:
		get_tree().create_timer(0.05).timeout.connect(func(): _sfx("shockwave", -10.0))
		var rare := _gold_words("Rare!", UiKit.SMALL, 100.0)
		rare.label_settings.font_color = colour
		rare.size = Vector2(100, 24)
		rare.position = Vector2(at.x - 50, at.y - 76)
		rare.modulate.a = 0.0
		layer.add_child(rare)
		shown_parts.append(rare)
		pop.tween_property(rare, "modulate:a", 1.0, 0.15).set_delay(0.1)
	return icon


## A white ring that grows to `reach` points, 90 by default, across the stop in 0.22 s, as
## it fades
func _egg_ring(layer: CanvasLayer, at: Vector2, colour: Color, delay: float, reach := 90.0) -> void:
	var ring := Control.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = at
	ring.set_meta("r", 0.0)
	# Nothing at a size of nothing: a ring of radius 0 drawn 6 wide crashed the browser's
	# software renderer, 2026-10-05
	ring.draw.connect(func():
		if ring.get_meta("r") > 4.0:
			ring.draw_arc(Vector2.ZERO, ring.get_meta("r"), 0.0, TAU, 48, colour, 6.0))
	layer.add_child(ring)
	var grow := create_tween()
	grow.tween_method(func(r: float):
		ring.set_meta("r", r)
		ring.modulate.a = 1.0 - r / reach
		ring.queue_redraw(), 0.0, reach, 0.22).set_delay(delay)
	grow.tween_callback(ring.queue_free)


## The egg's fountain: 6-point gold squares shot up out of the opening within 30 degrees of
## straight up, falling back under gravity. `burst` throws them all at once, for JACKPOT!.
func _egg_fountain(at: Vector2, amount: int, burst: bool) -> CPUParticles2D:
	var spray := CPUParticles2D.new()
	spray.position = at
	spray.texture = load("res://sprites/fx/mote.png")
	spray.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spray.amount = amount
	spray.lifetime = 1.1
	spray.one_shot = burst
	spray.explosiveness = 1.0 if burst else 0.0
	spray.emitting = false
	spray.direction = Vector2.UP
	spray.spread = 30.0
	spray.gravity = Vector2(0, 980)
	spray.initial_velocity_min = 380.0
	spray.initial_velocity_max = 520.0
	spray.scale_amount_min = 6.0 / 5.0
	spray.scale_amount_max = 6.0 / 5.0
	var ramp := Gradient.new()
	ramp.set_color(0, GOLD)
	ramp.set_color(1, Color(1.0, 0.93, 0.7, 0.0))
	spray.color_ramp = ramp
	if burst:
		spray.finished.connect(spray.queue_free)
	return spray


## Gold pixel sparks raining from 5 points along the top of the screen: the jackpot's tell
func _gold_rain(layer: CanvasLayer, screen: Vector2) -> void:
	for k in 5:
		for j in 6:
			var spark := ColorRect.new()
			spark.color = GOLD.lightened(randf() * 0.4)
			spark.size = Vector2(6, 6)
			spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			spark.position = Vector2(screen.x * (0.1 + 0.2 * k) + randf_range(-24.0, 24.0), safe_top + randf_range(-10.0, 20.0))
			layer.add_child(spark)
			var fall := create_tween().set_parallel()
			fall.tween_property(spark, "position:y", spark.position.y + randf_range(220.0, 380.0), 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(j * 0.04)
			fall.tween_property(spark, "modulate:a", 0.0, 0.3).set_delay(0.5 + j * 0.04)
			fall.chain().tween_callback(spark.queue_free)


## Fades out a sound that is playing, such as the reel's bed at the last stop
func _fade_sound(name: String, seconds: float) -> void:
	for p in sound_players:
		if p.playing and sounds.get(name) != null and p.stream == sounds[name]:
			var fade := create_tween()
			fade.tween_property(p, "volume_db", -60.0, seconds)
			fade.tween_callback(p.stop)


## Chips of shell thrown up and out from the egg's crack, falling as they spin. `size`, if
## set, is each chip's scale, and `reach` how far they fly as a share of the opening's.
func _egg_chips(layer: CanvasLayer, at: Vector2, zoom: float, count: int, size := 0.0, reach := 1.0) -> void:
	var screen := get_viewport().get_visible_rect().size
	for i in count:
		var chip := Sprite2D.new()
		chip.texture = load("res://sprites/ui/egg-shard-%d.png" % (i % 2))
		# From the egg's sides, where the crack meets its edge, not over its face
		var side := -1.0 if i % 2 == 0 else 1.0
		chip.position = at + Vector2(side * randf_range(95.0, 120.0) * zoom, randf_range(-15.0, 10.0) * zoom)
		chip.scale = Vector2.ONE * (size if size > 0.0 else zoom * randf_range(0.6, 1.0))
		layer.add_child(chip)
		var out := Vector2(side * randf_range(0.1, 0.4) * screen.x, randf_range(-260.0, -120.0)) * reach
		var fall := create_tween().set_parallel()
		fall.tween_property(chip, "position:x", chip.position.x + out.x, 0.8)
		fall.tween_property(chip, "position:y", chip.position.y + out.y, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fall.tween_property(chip, "position:y", chip.position.y + out.y + 360.0 * reach, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.35)
		fall.tween_property(chip, "rotation", randf_range(-6.0, 6.0), 0.8)
		fall.tween_property(chip, "modulate:a", 0.0, 0.25).set_delay(0.55)
		fall.chain().tween_callback(chip.queue_free)


## Square pixel sparks thrown out from `at` on a flat layer.
func _pixel_burst(layer: CanvasLayer, at: Vector2, colour: Color, count: int, size := 6.0) -> void:
	for i in count:
		var spark := ColorRect.new()
		spark.color = colour.lightened(randf() * 0.4)
		spark.size = Vector2(size, size)
		spark.position = at - spark.size / 2
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(spark)
		var out := Vector2.from_angle(TAU * i / count + randf() * 0.3) * randf_range(60.0, 120.0)
		var fly := create_tween().set_parallel()
		fly.tween_property(spark, "position", spark.position + out, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fly.tween_property(spark, "modulate:a", 0.0, 0.5).set_delay(0.15)
		fly.chain().tween_callback(spark.queue_free)


## A round soft light, for the glow behind the egg.
func _soft_dot() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 1))
	gradient.set_color(1, Color(1, 1, 1, 0))
	var dot := GradientTexture2D.new()
	dot.gradient = gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	dot.width = 64
	dot.height = 64
	return dot


## The beam the reel scrolls up: gold at the egg, fading out above.
func _beam_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.85, 0.35, 0.0))
	gradient.set_color(1, Color(1.0, 0.85, 0.35, 0.85))
	var beam := GradientTexture2D.new()
	beam.gradient = gradient
	beam.fill_from = Vector2(0.5, 0.0)
	beam.fill_to = Vector2(0.5, 1.0)
	beam.width = 8
	beam.height = 64
	return beam
