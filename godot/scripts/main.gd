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
## In --moves, a power-up's name in place of a room uses it: 0,1,0;bomb;hint, and `card`
## presses the button on the card that is showing
##   --moves=0,1,0;0,2,0 taps to play by themselves, as tower,floor,door
##   --shots=2.5:a.png   screenshots to save, as seconds:path, comma separated
##   --egg=3             the egg's cracks, 3 to have it ready, and `egg` in --moves taps it
##   --eggprizes=hint,bomb  what the egg gives, up to three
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
## their rooms (QA, 2026-10-03), so a boss taller than this is drawn smaller to fit.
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
## The egg cracks once for each level cleared without losing a heart, and at three it is
## ready: it shakes in the top bar until the player taps it open for a free power-up.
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
const SWIPE_TIP := "Swipe sideways to look at the towers ahead."
const SETTINGS := "user://settings.cfg"
const SAVE_VERSION := 1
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
const BURST := {
	"potion": Color("3dff8a"), "mult": Color("ffd23f"), "curse": Color("9b4dff"), "halve": Color("7a6cff"),
	"mirror": Color("8fe3ff"), "chest": Color("ffd23f"),
}

var font: FontFile
## The numbers in the world, drawn in pixels like the sprites: Tuan's call, 2026-10-02
var number_font: FontFile
## How many digits the hero's number and the numbers weighed against it show, from
## Rules.digits_for, so two different numbers never read the same
var label_digits := 3
var sprite_info := {}
var char_info := {}
var baked := {}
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
var hero_frame := "rest"
## Which hero the player is, "boy" or "girl", chosen on the first start and switched in
## settings at any time, Tuan's call on 2026-10-02. Both play the same. Empty until chosen.
var hero_kind := ""
var hero_picker: ColorRect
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
var view := "all"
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
## The power-ups the player owns, and the levels whose chest is open. Both are saved.
var items := {}
var opened_chests := {}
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
## Holds the advice line under the top bar and sizes it to its text
var tip_holder: VBoxContainer
var hint_text: Label
## Counts the tips shown, so a tip's fade-out timer leaves a newer tip alone
var tip_count := 0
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
var dragged := false
## How far the view has been swiped since the press, in screen pixels
var swipe_run := 0.0

var hud_level: Label
var hud_hearts: Control
## The egg in the top bar, with its cracks, from 0 to EGG_CRACKS. See _crack_egg.
var hud_egg: Button
## The egg's picture inside its button, which shakes and glows on its own
var egg_picture: TextureRect
## The gear that opens the settings card, at the end of the top bar
var hud_gear: Button
var egg := 0
var egg_shake: Tween
## A tap during the opening: the first skips to the prize, the next sends it on
var egg_skip := false
var egg_hurry := false
## Starts the level over for a heart, after asking. It sits in the hearts' box.
var restart_button: Button
var card: PanelContainer
var card_title: Label
var card_body: Label
## Smaller words under the body, such as the warning of a boss level next. Hidden when empty.
var card_note: Label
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
## The Turn your phone upright screen, over everything while a phone is held sideways
var upright_layer: CanvasLayer
## Each card that keeps clear of the top bar, as [holder, scroll], refitted when the screen
## changes size
var fitted_cards := []

var args := {}
var clock := 0.0


func _ready() -> void:
	_read_args()
	_fit_window()
	_load_save()
	_watch_page()
	label_style = args.get("labels", label_style)
	for id in ["sword", "skull"]:
		label_icons[id] = load("res://sprites/ui/label-%s.png" % id)
	font = load("res://fonts/lilita-one.woff2")
	# Lilita One has no Vietnamese letters, so Baloo 2 ExtraBold fills them in: names such
	# as Sơn Nguyễn in the credits, and a Vietnamese translation later
	font.fallbacks = [load("res://fonts/baloo2-vietnamese-800.woff2"), load("res://fonts/baloo2-latin-ext-800.woff2")]
	# Jersey 10, with hard edges, so the numbers match the pixel sprites. Pixelify Sans was
	# tried first, but its 5 reads as an S.
	number_font = load("res://fonts/jersey-10.ttf")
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
	_build_upright()
	grass_material = _make_grass_material()
	_apply_motion()
	level_root = Node3D.new()
	add_child(level_root)
	hero = _character(_hero_base(), 1.0)
	add_child(hero)
	hero_shadow = hero.get_child(0)
	hero_label = _label(1.1)
	get_viewport().size_changed.connect(_frame_view)
	load_level()
	# The title screen comes first, unless a test option opens a scene of its own or plays
	# by itself, which --title overrides
	if args.has("title") or not ["moves", "picker", "settings", "credits", "privacy", "shots", "story"].any(func(a): return args.has(a)):
		_open_title()
	# --picker opens it for a test, as Settings does
	elif hero_kind == "" or args.has("picker"):
		_open_hero_picker()
	# --story=24 plays that scene for a test, over the level
	if args.has("story"):
		_story(args.story, true)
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
		shells.append({ "x": _tower_x(t), "z": _tower_z(t), "info": baked.shells[str(n)],
			"image": load("res://baked/%s/shell-%d.png" % [light, n]).get_image(),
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
	var shell: Dictionary = baked.shells[str(floors)]
	var ppm: float = baked.ppm
	var origin := Vector2(shell.origin[0], shell.origin[1])
	var x := _tower_x(t)
	var z := _tower_z(t)
	g.add_child(_picture("res://baked/%s/shell-%d.png" % [light, floors], origin, Vector3(x, 0, z), ppm))
	var to_world := func(px: float, py: float) -> Vector2:
		return Vector2(x + (px - origin.x) / ppm, (origin.y - py) / ppm)
	var kinds := _room_kinds(t, floors)
	var info := { "group": g, "floors": [], "top": to_world.call(0, 0).y }
	for f in floors:
		var o: Array = shell.openings[f]
		var shift: Array = baked.rooms[kinds[f]]
		var corner: Vector2 = to_world.call(o[0] + shift[0], o[1] + shift[1])
		var room := _picture("res://baked/%s/room-%s.png" % [light, kinds[f]], Vector2.ZERO, Vector3(corner.x, corner.y, z - 0.1), ppm)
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
	s.texture = load("res://sprites/chars/%s.png" % name)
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
	hero.texture = load("res://sprites/chars/%s.png" % name)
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
	if not words:
		l.cap = PIXEL_CAP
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
				node = _character("darkknight", DRAWN.darkknight[0] * BOSS_SHARE * share)
				node.modulate *= BOSS_TINT
				node.set_meta("tint", node.modulate)
				node.set_meta("kind", "darkknight")
		"grower":
			node = _character("troll", DRAWN.troll[0])
			node.set_meta("kind", "troll")
		"sorcerer":
			node = _character("sorcerer", SORCERER_SHARE) if char_info.has("sorcerer") else _placeholder("sorcerer")
			node.set_meta("kind", "sorcerer")
		"chest", "mirror":
			var open: bool = cell.kind == "chest" and cell.get("opened", false) and char_info.has("chest-open")
			node = _pickup("chest-open" if open else cell.kind, BURST[cell.kind])
		"enemy":
			# The weakest third are slimes. Tuan asked for the slime back in place of the wisp,
			# 2026-10-01.
			var weakest := "slime" if char_info.has("slime") else "wisp"
			var kind := weakest if tier < 0.34 else ("goblin" if tier < 0.7 else "skeleton")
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
	# Level 0 is the test level, with every kind of enemy and pickup in it
	var data: Dictionary = levels[level_number - 1] if level_number > 0 else JSON.parse_string(FileAccess.get_file_as_string("res://data/test-level.json"))
	level_start = Rules.level_from_json(data)
	state = _fresh_state()
	hero_at = {}
	level_id = JSON.stringify(data).hash()
	var resumed := _resume()
	if not resumed:
		_keep_progress()
	level_hint = Rules.BOSS_HINT if Rules.is_boss_level(level_number) else str(data.get("hint", ""))
	if LIEUTENANTS.has(level_number):
		level_hint = Rules.BOSS_HINT.replace("Boss level.", LIEUTENANTS[level_number][2] + " waits at the top.")
	_say(level_hint, level_number <= TEACHING_LEVELS)
	if level_hint == "" and not swiped and state.level.towers.size() > 1:
		_say(SWIPE_TIP)
	_show_powers()
	hud_level.text = ("LEVEL\n%d" % level_number) if level_number > 0 else "LEVEL\nTEST"
	_play_music(level_number)
	hud_hearts.queue_redraw()
	await _show_level(true)
	_boss_banner()
	# A Hint paid for before the game closed still shows
	if resumed and progress.get("hint", false):
		var move := Rules.next_move(state)
		if not move.is_empty():
			_place_hint(move)
	if resumed:
		_warn_if_lost()
	# The game closed on the out-of-hearts card, or before it showed
	if hearts <= 0 and not card.visible:
		_out_of_hearts()


## The level as it is at its start. A chest opens once: taken on an earlier try, or earlier
## on this one before a Rewind, it stands open and empty.
func _fresh_state() -> Dictionary:
	var level := level_start
	if opened_chests.has(level_number):
		level = Rules.open_chests(level)
	return Rules.create_state(level)


## Builds the towers, rooms, enemies and labels from `state`: the whole level at its start,
## or what is left of it after a Rewind. A room already cleared stands empty, a fork taken
## keeps its gate shut, and a chest taken stands open.
func _show_level(intro: bool) -> void:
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
				var height: float = node.get_meta("height") * node.scale.y
				# A floating pickup's number stands no higher than a goblin's. The flaming
				# skull floats and is tall, so its number sat on the ceiling, higher than the
				# rest (Tuan, 2026-10-02).
				if PICKUPS.has(cell.kind):
					height = minf(lift + height, PICKUP_LABEL_TOP) - lift
				# A fork's numbers sit over their alcoves. A room's number sits right of the
				# middle, clear of the hero's when he walks in.
				var label_x: float = anchor.x + alcove if fork else x + 0.3
				label.world = Vector3(label_x, anchor.y + lift + height + 0.3, anchor.z)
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
	if not intro:
		_set_view("focus", true)
		busy = false
		return
	_set_view("all", true)
	busy = true
	await _wait(1.0)
	busy = false
	_set_view("focus")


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
	tween.tween_property(gate, "modulate:a", 1.0, 0.18)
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


## An open chest's label. It stands back while the hero is in the chest's room, where it
## piled up on his number and the "+HINT" he just took (QA, 2026-10-03), and it is not held
## in from the screen's edge, where it used to float in the sky after its tower scrolled away.
func _empty_label(label: WorldLabel) -> void:
	label.text = "EMPTY"
	label.modulate = LABEL.empty
	label.hold = false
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
	if hud_top != null:
		ui_top = maxf(ui_top, (_bar_bottom() + 6.0) / size.y)
		ui_bottom = maxf(ui_bottom, (14.0 + safe_bottom + POWER_BUTTON + 6.0) / size.y)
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
	var jitter := Vector3(randf() - 0.5, randf() - 0.5, 0) * shake * 0.9 * (1.0 if shake_on and not reduce_motion else 0.0)
	camera.size = cam_now.z
	camera.position = Vector3(cam_now.x, cam_now.y, 50.0) + jitter
	_place_back()
	_hero_breathe()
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
	var here := Vector2i(hero_at.get("t", -9), hero_at.get("f", -9))
	for label in label_layer.get_children():
		if label.has_meta("empty"):
			label.visible = label.get_meta("room") != here
		label.place(camera)
	_unpile_labels()


## A number held in from the screen's edge can land on its neighbour, such as the two
## numbers of a fork room in the half-shown tower. The neighbour steps aside. Only held
## numbers and the hero's are checked, so most frames this does little.
func _unpile_labels() -> void:
	var labels := label_layer.get_children()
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			press_pos = event.position
			dragged = false
			swipe_run = 0.0
		elif press_pos != null:
			if not dragged:
				_tap(event.position)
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


func _tap(pos: Vector2) -> void:
	if view == "all" and busy:
		_set_view("focus")
		return
	if busy or state.is_empty():
		return
	var origin := camera.project_ray_origin(pos)
	var p := Vector2(origin.x, origin.y)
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
				play(room.t, room.f, side)
				return
	if look_x != null:
		_set_view("focus")


# ---------- moves ----------

func play(t: int, f: int, side := 0) -> void:
	if busy or not Rules.is_open(state, t, f):
		return
	busy = true
	_clear_hint()
	# A teaching level's rule stays up until the first move, then goes
	if level_number <= TEACHING_LEVELS and level_hint != "" and hint_text.text == level_hint:
		_say("")
	hero_at = { "t": t, "f": f }
	var room: Dictionary = rooms[t][f]
	var option: Dictionary = room.options[mini(side, room.options.size() - 1)]
	var result := Rules.enter(state, t, f, side)
	if result.died:
		_lose_heart()
	look_x = null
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
		fade.tween_property(option.label, "modulate:a", 0.0, 0.18).set_delay(0.36)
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
			await _wait(0.55)
		await _lunge(target.position)
		if result.died:
			await _hero_dies(target)
			return
		if cell.kind == "boss":
			await _boss_falls(target, option.label)
		else:
			_sfx("hit")
			_hit(target, Color("fff2c0"))
			await _hit_stop(0.09)
			_falls(target, option.label)
		_rest_later()
	elif result.died:
		_burst(target.position + Vector3(0, 0.4, 0.3), BURST.get(cell.kind, Color.WHITE), 20)
		_vanish(target, option.label)
		await _hero_dies(null)
		return
	elif cell.kind == "chest":
		_open_chest(option, result.item, true)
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
	await _count_up(result.before, result.after + result.drained)
	if result.drained > 0:
		_sfx("steal")
		_steal(t)
		_float_by_hero("−" + Rules.format_power(result.drained), LABEL.curse)
		await _count_up(result.after + result.drained, result.after)
	_refresh_labels(true)
	# A brute still standing in this tower has grown
	if not result.tower_cleared and _brute_left(t):
		_sfx("grow")
	if hurt:
		await _wait(0.15)
		_hero_idle()
	_hero_face(false)
	if result.won:
		await _win()
		return
	if result.tower_cleared:
		_sfx("gate")
		_open_tower(state.tower)
	_keep_progress()
	busy = false
	_warn_if_lost()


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
				_stream(from, to, LABEL.curse, 18, 0.4)
				arrive = 0.24
			var tint: Color = node.get_meta("tint", Color.WHITE)
			var size: Vector3 = node.get_meta("scale", node.scale)
			var flash := node.create_tween()
			flash.tween_interval(arrive)
			flash.tween_property(node, "modulate", Color(2.4, 1.5, 3.0), 0.05)
			flash.tween_interval(0.08)
			flash.tween_property(node, "modulate", tint, 0.35)
			if not reduce_motion:
				var pop := node.create_tween()
				pop.tween_interval(arrive)
				pop.tween_method(func(e: float): node.set_meta("scale", size * (1.0 + 0.12 * sin(e * PI))), 0.0, 1.0, 0.3)


## Chunky square pixels that fly from one point to another in a loose arc, one after
## another, and shrink away as they arrive.
func _stream(from: Vector3, to: Vector3, color: Color, amount: int, seconds: float) -> void:
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.14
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
	await _wait(0.1)
	_hero_frame("air")
	hero_shadow.visible = false
	var tween := create_tween()
	tween.tween_method(func(e: float):
		var p := from.lerp(to, e)
		p.y += sin(e * PI) * (1.4 + absf(to.y - from.y) * 0.25)
		hero.position = p
		_place_hero_label(), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	if land_left != null:
		hero.flip_h = land_left
	_hero_frame("land")
	_sfx("land")
	hero_shadow.visible = true
	_burst(to + Vector3(0, 0.05, 0.3), Color("d8c8a8"), 8, 1.2)
	await _wait(0.12)
	_hero_face(land_left if land_left != null else false)
	_hero_idle()


## The hero raises his sword only to fight: he winds up, lunges, and the blow lands at the
## end of the lunge. _rest_later lowers the sword again.
func _lunge(at: Vector3) -> void:
	hero_acting = true
	_hero_frame("windup")
	await _wait(0.12)
	_hero_frame("lunge")
	_sfx("swing")
	var from := hero.position
	var facing := 1.0 if at.x >= from.x else -1.0
	var toward := from.lerp(Vector3(at.x - facing * 1.0, from.y, from.z), 0.6)
	var tween := create_tween()
	tween.tween_property(hero, "position", toward, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(hero, "position", from, 0.14).set_delay(0.05)
	await _wait(0.06)
	_slash(toward, facing)
	await _wait(0.03)
	shake = 0.35


## A blue crescent that sweeps down through the enemy with the sword, glowing and fading
## in about a quarter of a second, the way action games draw a sword cut. It is drawn in
## chunky pixels, like the squares an enemy breaks into: art/tools/pixel_effects.py.
func _slash(from: Vector3, facing: float, tilt := 0.0) -> void:
	var s := Sprite3D.new()
	_flat(s)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.texture = load("res://sprites/fx/slash.png")
	s.pixel_size = CHARACTER_H * 1.6 / s.texture.get_width()
	s.flip_h = facing < 0
	s.position = from + Vector3(facing * 0.8, CHARACTER_H * 0.5, 0.6)
	# Above 1.2 the screen's glow picks it up
	s.modulate = Color(1.5, 2.2, 3.4, 1.0)
	# A tilted stroke is the same cut turned, so two of them cross in an X
	s.rotation.z = (0.45 + tilt) * facing
	s.scale = Vector3.ONE * 0.8
	add_child(s)
	var tween := create_tween()
	tween.tween_property(s, "rotation:z", (-0.35 + tilt) * facing, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(s, "scale", Vector3.ONE * 1.15, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(s, "modulate:a", 0.0, 0.18).set_delay(0.1)
	tween.tween_callback(s.queue_free)


## After the blow he follows through, then lowers his sword. If the next move has already
## started, it owns his frames and this leaves them alone.
func _rest_later() -> void:
	await _wait(0.1)
	if hero_frame != "lunge":
		return
	_hero_frame("follow")
	await _wait(0.25)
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
	await get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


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
		tween.tween_property(body, "modulate", tint, 0.08)
		match body.get_meta("kind", ""):
			"skeleton":
				tween.tween_property(body, "scale", Vector3(size.x * 1.25, size.y * 0.14, 1), 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate:a", 0.0, 0.14).set_delay(0.3)
				_burst(middle, Color("e8dcc0"), 16, 0.9)
			"slime":
				tween.tween_property(body, "scale", Vector3(size.x * 1.7, size.y * 0.12, 1), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate:a", 0.0, 0.16).set_delay(0.22)
				_burst(middle, Color("5aa9ff"), 18, 1.0)
			"wisp":
				tween.tween_property(body, "scale", size * 1.8, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tween.tween_property(body, "modulate", Color(tint.r * 2.0, tint.g * 2.6, tint.b * 3.2, 0.0), 0.26).set_delay(0.08)
			"sorcerer":
				tween.tween_property(body, "scale", Vector3(0.0, size.y * 1.25, 1), 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "position:y", from.y + 0.5, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "modulate:a", 0.0, 0.14).set_delay(0.22)
				_burst(middle, BURST.curse, 16, 0.9)
			"darkknight", "troll":
				tween.tween_property(body, "rotation:z", -away * 0.45, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "scale:y", size.y * 0.55, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tween.tween_property(body, "position:x", from.x + away * 0.15, 0.3)
				tween.tween_callback(func():
					shake = maxf(shake, 0.25)
					_burst(from + Vector3(away * 0.3, 0.05, 0.3), Color("d8c8a8"), 10, 1.0)).set_delay(0.3)
				tween.tween_property(body, "modulate:a", 0.0, 0.14).set_delay(0.34)
			_:
				# Knocked off its feet, it spins away in an arc, each goblin a beat after the last
				var wait := i * 0.05
				var reach := away * (0.25 + 0.1 * i)
				tween.tween_method(func(e: float):
					body.position = from + Vector3(reach * e, sin(e * PI) * 0.6, 0), 0.0, 1.0, 0.36).set_delay(wait)
				tween.tween_property(body, "rotation:z", -away * 1.6, 0.36).set_delay(wait)
				tween.tween_property(body, "modulate:a", 0.0, 0.14).set_delay(wait + 0.24)
	last.chain().tween_callback(target.queue_free)


func _vanish(node: Node3D, label: WorldLabel) -> void:
	label.queue_free()
	_still(node)
	var tween := create_tween()
	tween.tween_property(node, "scale", Vector3(node.scale.x * 1.3, 0.2, 1), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)


func _count_up(from: int, to: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float): hero_label.text = Rules.format_hero(int(v), label_digits), float(from), float(to), 0.32)
	if not reduce_motion:
		tween.parallel().tween_property(hero_label, "zoom", 1.25, 0.1)
		tween.tween_property(hero_label, "zoom", 1.0, 0.15)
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
func _burst(at: Vector3, color: Color, amount: int, speed := 1.0) -> void:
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


func _hero_dies(killer) -> void:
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
	else:
		_out_of_hearts()


## Out of hearts: three new hearts on the same level, free. Until 2026-10-06 the card
## offered "Watch ad", a three-second stand-in for a rewarded video, or a step back a level
## with one heart. App Review rejects placeholder ads, and the privacy text says the game
## has no ad networks, so Tuan chose a free refill for the first release; real ads can come
## back in a later update. The hearts stay at nothing in the save until the player taps, so
## closing the game brings the card back.
func _out_of_hearts() -> void:
	_show_card("Out of hearts", "Take a breath. Here are
three new hearts for this level.", "Get 3 hearts", _refill_hearts)


## A refill does not count as a level won without losing a heart, so the egg cracks only
## on a level played clean from its first try (full audit 2026-10-06, R5).
func _refill_hearts() -> void:
	hearts = HEARTS
	progress["refilled"] = true
	_commit()
	_sfx("potion")
	load_level()


## A death costs its heart as soon as the rules call it, before it plays, so closing the
## game in the middle cannot dodge it, as in the web game. The level starts over after.
func _lose_heart() -> void:
	hearts -= 1
	# A ready egg stays ready, so the player can keep it for when it helps
	if egg < EGG_CRACKS:
		egg = 0
		_show_egg()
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
	_flash_screen()
	_slow_motion(1.0, 0.12)
	var tint: Color = boss.get_meta("tint", Color.WHITE)
	for i in 2:
		boss.modulate = Color(6, 6, 6)
		await _wait(0.028)
		boss.modulate = tint
		await _wait(0.028)
	var middle := boss.position + Vector3(0, boss.get_meta("height") * 0.5, 0.3)
	_shockwave(middle, 0.0)
	_shockwave(middle, 0.12)
	_burst(middle, Color("5a0f1a"), 40, 1.6)
	_burst(middle, Color("ff4a4a"), 30, 1.3)
	_burst(middle, Color("ffd23f"), 24, 1.9)
	shake = 0.7
	_vanish(boss, label)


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
	# On a short phone the card reaches higher, so his feet go up to stay above its top,
	# which is about 300 units over the power-ups with a note in it, 2026-10-05
	if _portrait():
		var card_top := screen.y - 14.0 - safe_bottom - POWER_BUTTON - 12.0 - 300.0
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
		banner.world_height = minf(NUMBER_H * 1.5, (rect.x - 40.0) / (1.2 * wide) * 0.72 / per_m)
		# The font's size in metres, which is about the label's height
		var tall := banner.world_height / 0.72 * banner.zoom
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
	hud_hearts.queue_redraw()
	if level_number == 0:
		_show_card("Level clear!", "Power " + Rules.format_hero(state.power), "Play again")
	elif level_number == levels.size():
		_next_level()
	else:
		# The last ten levels count down to the top, and a boss level is warned of, as in
		# the web game
		var note := ""
		var left := levels.size() - level_number
		if left <= 10:
			note = "%d level%s to the top." % [left, "s" if left > 1 else ""]
		if Rules.is_boss_level(level_number + 1):
			note += " A boss level is next. Power-ups are locked there."
		_show_card("Level clear!", "Power " + Rules.format_hero(state.power), "Next level", _next_level, "", note.strip_edges())


## The win is saved before it is celebrated: the next level is the one to open, so a player
## who closes the game on the card comes back to it, and the hearts are full. After the last
## level the climb starts again at 1. The test level, 0, stays where it is. The story scene
## after the level, the first time, and the ending after the last are saved as owed.
func _record_win() -> void:
	# Once a level: a Shockwave's win records it twice, and the first moves the progress on
	if level_number > 0 and hearts == HEARTS and int(progress.get("level", -1)) == level_number 			and not progress.get("refilled", false):
		_crack_egg()
	var next := level_number
	if level_number > 0:
		next = level_number + 1 if level_number < levels.size() else 1
	progress = { "level": next }
	hearts = HEARTS
	var scene := str(level_number)
	if story_scenes.has(scene) and not story_seen.has(scene) and not owed.has(scene):
		owed.append(scene)
	if level_number == levels.size():
		# A Shockwave's win records it twice, before and after the count-up
		if not owed.has("ending"):
			owed.append("ending")
		# The next climb finds every chest full again
		opened_chests.clear()
	_commit()


## On to the level the win saved: the next one, or level 1 after the last, after what the
## win owes.
func _next_level() -> void:
	level_number = int(progress.get("level", level_number + 1))
	if await _pay_owed():
		return
	load_level()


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


# ---------- chests and power-ups ----------

## Reads what the player owns and has set: the shake switch, the power-ups, and which
## levels' chests are open. `--nosave` starts from a new player's and writes nothing, and
## `--items=hint:2,bomb:1` sets the power-ups for a test.
func _load_save() -> void:
	items = Rules.STARTER_ITEMS.duplicate()
	if not args.has("nosave"):
		_move_old_save()
		var settings := ConfigFile.new()
		var loaded := settings.load(SETTINGS) == OK
		# A save that exists but cannot be read is kept aside as .bad before anything writes
		# over it, and the last good copy is tried: the save, the temporary copy a cut-off
		# write leaves, then the backup _save keeps. A damaged save started a new player with
		# no way back until 2026-10-06 (full audit, T3).
		if not loaded and FileAccess.file_exists(SETTINGS):
			DirAccess.copy_absolute(SETTINGS, SETTINGS + ".bad")
		for spare in [".tmp", ".bak"]:
			if not loaded:
				settings = ConfigFile.new()
				loaded = settings.load(SETTINGS + spare) == OK
		if loaded:
			# Every value goes through _saved, so one of the wrong type falls back instead of
			# stopping the loading partway (full audit, T4)
			shake_on = _saved(settings, "feel", "shake", true)
			vibrate_on = _saved(settings, "feel", "vibrate", true)
			reduce_motion = _saved(settings, "feel", "reduce_motion", false)
			swiped = _saved(settings, "tips", "swiped", false)
			for id in _saved(settings, "tips", "taught", []):
				taught[str(id)] = true
			# A value of the wrong type, from a damaged save, falls back to a new player's
			# rather than stopping the game
			var owned = _saved(settings, "items", "owned", {})
			for id in Rules.ITEMS:
				if typeof(owned.get(id)) in [TYPE_INT, TYPE_FLOAT]:
					items[id] = maxi(0, int(owned[id]))
			for n in _saved(settings, "chests", "opened", []):
				if typeof(n) in [TYPE_INT, TYPE_FLOAT, TYPE_STRING]:
					opened_chests[int(n)] = true
			progress = _saved(settings, "progress", "level", {})
			hearts = int(_saved(settings, "progress", "hearts", HEARTS))
			egg = clampi(int(_saved(settings, "egg", "cracks", 0)), 0, EGG_CRACKS)
			hero_kind = _saved(settings, "hero", "kind", "")
			for key in _saved(settings, "story", "seen", []):
				story_seen[str(key)] = true
			owed.clear()
			for key in _saved(settings, "story", "owed", []):
				owed.append(str(key))
			player_id = _saved(settings, "player", "id", "")
			label_style = _saved(settings, "feel", "labels", "icons")
			sound_volume = clampf(float(_saved(settings, "feel", "sound", 1.0)), 0.0, 1.0)
			music_volume = clampf(float(_saved(settings, "feel", "music", 0.7)), 0.0, 1.0)
			# Nothing left stays nothing: the level opens with the out-of-hearts choice
			hearts = clampi(hearts, 0, HEARTS)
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
	_commit(false)


## The save moved on 2026-10-06 from Godot's folder for a game called "Tower Climb" to a
## folder of its own, "tuanopoly-tower-climb". On itch.io every browser game shares one
## origin, so another game of the same name would have shared the save, and a new name
## for the game would have lost it. A save in the old folder is copied over once. Phones
## keep the save inside the app either way.
func _move_old_save() -> void:
	if FileAccess.file_exists(SETTINGS) or FileAccess.file_exists(SETTINGS + ".tmp"):
		return
	# On a computer the old folder is under the system's data folder; in a browser it sits
	# beside the new one in /userfs
	for root in [OS.get_data_dir(), OS.get_user_data_dir().get_base_dir()]:
		for engine in ["Godot", "godot"]:
			var old: String = root.path_join(engine).path_join("app_userdata/Tower Climb/settings.cfg")
			if FileAccess.file_exists(old):
				DirAccess.copy_absolute(old, ProjectSettings.globalize_path(SETTINGS))
				return


## Takes the game as it stands now as the copy to save, see `kept`, and saves it unless
## `write` is false.
func _commit(write := true) -> void:
	kept = {
		"items": items, "opened": opened_chests.keys(), "progress": progress,
		"hearts": hearts, "seen": story_seen.keys(), "owed": owed, "egg": egg,
	}.duplicate(true)
	if write:
		_save()


## Writes the settings as they are now and the game as last committed.
func _save() -> void:
	if args.has("nosave"):
		return
	var settings := ConfigFile.new()
	# The save's format, so a later update can tell an old save and move it on (full audit,
	# T5). Version 1 is the format of 2026-10-06.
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
	settings.set_value("hero", "kind", hero_kind)
	settings.set_value("story", "seen", kept.seen)
	settings.set_value("story", "owed", kept.owed)
	settings.set_value("player", "id", player_id)
	settings.set_value("feel", "labels", label_style)
	settings.set_value("feel", "sound", sound_volume)
	settings.set_value("feel", "music", music_volume)
	# Written to a temporary file, read back, then renamed over the save, so a write cut off
	# by the game closing leaves the last good save in place (QA 2026-10-03, #27)
	var temporary := SETTINGS + ".tmp"
	var check := ConfigFile.new()
	if settings.save(temporary) != OK or check.load(temporary) != OK 			or check.get_value("player", "id", "") != player_id:
		push_error("Could not write the save to %s" % temporary)
		return
	# The save it replaces is kept as the backup _load_save falls back to
	if FileAccess.file_exists(SETTINGS):
		DirAccess.copy_absolute(SETTINGS, SETTINGS + ".bak")
	var error := DirAccess.rename_absolute(temporary, SETTINGS)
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
	return progress.get("spent", {}).duplicate()


## What the save keeps of a state. The rest comes from the level itself. A copy, because
## the state goes on changing and the save is written again on a swipe or a chest.
func _snapshot(from: Dictionary, at: Dictionary) -> Dictionary:
	return { "power": from.power, "tower": from.tower, "cleared": from.cleared, "doors": from.doors, "hero_at": at }.duplicate(true)


## Puts back the level in progress, if the save holds one for this level as it is now. A
## level made again since then starts over.
func _resume() -> bool:
	if progress.get("level", -1) != level_number or progress.get("id", 0) != level_id:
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


## The line of advice above the power-ups. An empty text hides it.
func _say(text: String, stay := false) -> void:
	tip_count += 1
	if text == "":
		_hide_tip()
		return
	hint_text.text = text
	hint_panel.visible = true
	var tween := create_tween().set_parallel()
	tween.tween_property(hint_panel, "modulate:a", 1.0, 0.2)
	if not reduce_motion:
		var top := _bar_bottom() + 10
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
	var tween := create_tween()
	tween.tween_property(hint_panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(func(): hint_panel.visible = false)


## Each power-up button shows how many are left. With none it fades, and on a boss level
## all four go grey.
func _show_powers() -> void:
	var locked := Rules.is_boss_level(level_number)
	for id in power_buttons:
		var button: Button = power_buttons[id]
		var n: int = items.get(id, 0)
		button.get_node("count").text = str(n)
		button.get_node("count").visible = not locked
		button.get_node("lock").visible = locked
		button.modulate = Color(0.42, 0.42, 0.48) if locked else (Color.WHITE if n > 0 else Color(1, 1, 1, 0.5))


## A chest opens once. Its lid goes back, it hands over its power-up, and it stands open
## and empty on every later try, as Tuan asked on 2026-09-29. The power-up is saved with
## the rest of the move, when it has finished.
## With `by_hero`, the hero opened it himself and the power-up's name pops up beside his
## number, like any gain; it rose from the chest into his number and the EMPTY until
## 2026-10-05. A Bomb or a Shockwave's chest shows it over the chest.
func _open_chest(option: Dictionary, item: String, by_hero := false) -> void:
	_sfx("chest")
	var old: Node3D = option.node
	_burst(old.position + Vector3(0, 0.4, 0.3), BURST.chest, 18)
	var opened: Dictionary = option.cell.duplicate()
	opened.opened = true
	var node := _thing(opened, 0.0, 1.0)
	node.position = old.position
	node.set_meta("base_y", old.position.y)
	old.get_parent().add_child(node)
	old.queue_free()
	option.node = node
	_empty_label(option.label)
	if item != "":
		_buzz(20)
		if by_hero:
			_float_by_hero("+" + Rules.CHEST_LABELS[item], LABEL.mult)
		else:
			_float_text("+" + Rules.CHEST_LABELS[item], LABEL.mult, node.position + Vector3(0, 1.7, 0.4))
		_gain_item(item)


func _gain_item(id: String) -> void:
	items[id] = int(items.get(id, 0)) + 1
	opened_chests[level_number] = true
	_show_powers()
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
	_say(level_hint, level_number <= TEACHING_LEVELS)
	_flash_screen()
	_show_level(false)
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
				_open_chest(option, "" if r.cell.get("opened", false) else r.cell.item)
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
	var tween := create_tween()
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
	style.set_corner_radius_all(18)
	style.set_content_margin_all(22)
	style.bg_color.a = 0.97
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 14)
	panel.add_child(outer)
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)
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
	beside_bar.add_theme_constant_override("margin_right", 14)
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
		["Number plates", func(): return label_style == "plates", func():
			label_style = "icons" if label_style == "plates" else "plates"
			_apply_plates()],
		["Hero", func(): return true, _open_hero_picker, ["CHANGE", ""]],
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
		switch.custom_minimum_size = Vector2(84, TAP_MIN)
		switch.focus_mode = Control.FOCUS_NONE
		for look in ["normal", "hover", "pressed"]:
			switch.add_theme_stylebox_override(look, _pill())
		# A switch shows ON or OFF; the hero row names the hero instead
		var show := func():
			var on: bool = row[1].call()
			if row.size() > 3:
				switch.text = row[3][0] if on else row[3][1]
				switch.add_theme_color_override("font_color", Color("ffd23f"))
				return
			switch.text = "ON" if on else "OFF"
			switch.add_theme_color_override("font_color", Color("4cff6a") if on else Color(1, 1, 1, 0.5))
		switch.pressed.connect(func():
			_sfx("click")
			row[2].call()
			_save()
			show.call())
		if row.size() > 3:
			switch.custom_minimum_size.x = 120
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
		# A dark track with a gold edge, gold up to the knob, and a gold knob. The engine's
		# own thin grey track hardly showed on the dark card before 2026-10-02.
		var track := _pill()
		track.bg_color = Color(0.03, 0.02, 0.04)
		track.set_corner_radius_all(7)
		track.content_margin_left = 0
		track.content_margin_right = 0
		track.content_margin_top = 6
		track.content_margin_bottom = 6
		var filled: StyleBoxFlat = track.duplicate()
		filled.bg_color = Color("ffd23f")
		slider.add_theme_stylebox_override("slider", track)
		slider.add_theme_stylebox_override("grabber_area", filled)
		slider.add_theme_stylebox_override("grabber_area_highlight", filled)
		slider.add_theme_icon_override("grabber", _knob(false))
		slider.add_theme_icon_override("grabber_highlight", _knob(true))
		slider.value_changed.connect(row[2])
		slider.drag_ended.connect(func(_changed: bool):
			_save()
			row[3].call())
		line.add_child(slider)
		box.add_child(line)
	# Story, credits, privacy and help share one row, to keep the card short enough for a phone
	var about_row := HBoxContainer.new()
	about_row.add_theme_constant_override("separation", 6)
	for item in [["Story", func(): _open_story_list(layer, theme)], ["Credits", func(): credits_sheet.visible = true], ["Privacy", func(): privacy_sheet.visible = true], ["Help", _email_support]]:
		var link := Button.new()
		link.text = item[0]
		link.custom_minimum_size = Vector2(0, TAP_MIN)
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.focus_mode = Control.FOCUS_NONE
		link.add_theme_font_size_override("font_size", 16)
		link.add_theme_color_override("font_color", Color("ffd23f"))
		for look in ["normal", "hover", "pressed"]:
			link.add_theme_stylebox_override(look, _pill())
		link.pressed.connect(func():
			_sfx("click")
			item[1].call())
		about_row.add_child(link)
	box.add_child(about_row)
	var close := Button.new()
	close.text = "Done"
	close.custom_minimum_size = Vector2(200, 56)
	close.focus_mode = Control.FOCUS_NONE
	var close_style := _pill()
	close_style.bg_color = Color("2fb146")
	close_style.set_corner_radius_all(14)
	for look in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(look, close_style)
	close.add_theme_font_size_override("font_size", 26)
	_button_words(close)
	close.pressed.connect(func():
		_sfx("click")
		settings_sheet.visible = false)
	outer.add_child(close)
	# The version and the player's code, small, for a player writing in for help
	var about := Label.new()
	about.text = "Version %s   Player %s" % [ProjectSettings.get_setting("application/config/version", "0"), player_id]
	about.add_theme_font_size_override("font_size", 14)
	about.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(about)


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
	style.set_corner_radius_all(18)
	style.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = "Choose your hero"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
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
		picture.texture = load("res://sprites/chars/%s.png" % choice[1])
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
		name.add_theme_font_size_override("font_size", 26)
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
				_say(level_hint, level_number <= TEACHING_LEVELS))
		pair.add_child(button)
	var note := Label.new()
	note.text = "You can switch in Settings at any time."
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
creativecommons.org/licenses/by/4.0

Textures, models and sky from Poly Haven, under CC0, by Rob Tuytel, Guillaume Monsergent, Amal Kumar, Sơn Nguyễn, Rico Cilliers, Charlotte Baglioni, James Ray Cock, Josh Dean, Ulan Cabanilla, Kuutti Siitonen, Kless Gyzen, Greg Zaal and Jarod Guest

Lilita One font by Juan Montoreano, Baloo 2 by the Baloo 2 Project Authors, Jersey 10 by the Soft Type Project Authors, Bubble Sans by the Bubble Sans Project Authors and Bangers by the Bangers Project Authors, under the SIL Open Font License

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
const SUPPORT_EMAIL := "contact@tuanopoly.com"
## The full policy on the web, which the app stores ask the game to link to
const PRIVACY_URL := "https://towerclimb.tuanopoly.com/privacy.html"


## Opens the player's mail app with the support address and their player code filled in.
func _email_support() -> void:
	OS.shell_open("mailto:%s?subject=%s" % [SUPPORT_EMAIL, ("Spire Eater help, player %s" % player_id).uri_encode()])


func _build_credits(layer: CanvasLayer, theme: Theme) -> void:
	credits_sheet = _text_sheet(layer, theme, "Credits", CREDITS, "Licences", _open_licences)
	privacy_sheet = _text_sheet(layer, theme, "Privacy and terms", PRIVACY, "Full privacy policy", func(): OS.shell_open(PRIVACY_URL))
	licences_sheet = _text_sheet(layer, theme, "Licences", "")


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
		for font in ["LilitaOne", "Baloo2", "Jersey10", "BubbleSans", "Bangers"]:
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
	style.set_corner_radius_all(18)
	style.set_content_margin_all(20)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	var title := Label.new()
	title.text = heading
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var text := Label.new()
	text.text = body
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 16)
	text.add_theme_constant_override("line_spacing", -4)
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
		more.flat = true
		more.custom_minimum_size = Vector2(200, TAP_MIN)
		more.focus_mode = Control.FOCUS_NONE
		more.add_theme_font_size_override("font_size", 20)
		more.add_theme_color_override("font_color", Color("ffd23f"))
		more.pressed.connect(func():
			_sfx("click")
			extra_action.call())
		box.add_child(more)
	var close := Button.new()
	close.text = "Done"
	close.custom_minimum_size = Vector2(200, 56)
	close.focus_mode = Control.FOCUS_NONE
	var close_style := _pill()
	close_style.bg_color = Color("2fb146")
	close_style.set_corner_radius_all(14)
	for look in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(look, close_style)
	close.add_theme_font_size_override("font_size", 26)
	_button_words(close)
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
		var style := _pill()
		if kind == hero_kind:
			style.border_color = Color("ffd23f")
			style.set_border_width_all(4)
			style.bg_color = Color(0.22, 0.18, 0.08)
		for look in ["normal", "hover", "pressed"]:
			hero_buttons[kind].add_theme_stylebox_override(look, style)
		# In the pixel frame, and the hero now chosen in the bright gold plate's colours
		_pixel_styles(hero_buttons[kind])
		hero_buttons[kind].self_modulate = Color(1.25, 1.15, 0.8) if kind == hero_kind else Color.WHITE
	hero_picker.visible = true


# ---------- HUD ----------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var theme := Theme.new()
	theme.default_font = font
	theme.default_font_size = 22

	var top := HBoxContainer.new()
	hud_top = top
	top.position = Vector2(12, 14)
	top.add_theme_constant_override("separation", 10)
	layer.add_child(top)
	var level_pill := PanelContainer.new()
	level_pill.theme = theme
	level_pill.add_theme_stylebox_override("panel", _pill())
	hud_level = Label.new()
	hud_level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_level.add_theme_font_size_override("font_size", 16)
	hud_level.add_theme_constant_override("line_spacing", -6)
	level_pill.add_child(hud_level)
	top.add_child(level_pill)
	var hearts_pill := PanelContainer.new()
	hearts_pill.add_theme_stylebox_override("panel", _pill())
	hud_hearts = Control.new()
	hud_hearts.custom_minimum_size = Vector2(96, 30)
	for i in HEARTS:
		var heart := TextureRect.new()
		heart.texture = load("res://sprites/ui/heart.png")
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_SCALE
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
	restart_button.icon = load("res://sprites/ui/restart.png")
	restart_button.expand_icon = true
	restart_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for look in ["normal", "hover", "pressed"]:
		var flat := StyleBoxEmpty.new()
		flat.set_content_margin_all(8)
		restart_button.add_theme_stylebox_override(look, flat)
	restart_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	restart_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	restart_button.pressed.connect(_ask_restart)
	hearts_row.add_child(restart_button)
	hearts_pill.add_child(hearts_row)
	top.add_child(hearts_pill)
	# The egg sits on the same line as the hearts, as Tuan asked on 2026-10-05: a clean
	# level cracks it, a lost heart mends it
	hud_egg = Button.new()
	hud_egg.focus_mode = Control.FOCUS_NONE
	hud_egg.custom_minimum_size = Vector2(TAP_MIN, TAP_MIN)
	egg_picture = TextureRect.new()
	egg_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	egg_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	egg_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	egg_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	egg_picture.size = Vector2(TAP_MIN - 12, TAP_MIN - 12)
	egg_picture.pivot_offset = egg_picture.size / 2
	hud_egg.add_child(egg_picture)
	# The bar stretches the button to the height of the level box, so the egg is centred
	# in it each time it changes size. A fixed spot left it high and left, 2026-10-07.
	hud_egg.resized.connect(func(): egg_picture.position = (hud_egg.size - egg_picture.size) / 2)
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
	gear.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for look in ["normal", "hover", "pressed"]:
		var gear_style := _pill()
		gear_style.set_content_margin_all(10)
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
	hint_panel.add_theme_stylebox_override("panel", _pill())
	hint_panel.modulate.a = 0.0
	hint_panel.visible = false
	hint_panel.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed:
			_hide_tip())
	hint_text = Label.new()
	hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_text.add_theme_font_size_override("font_size", 18)
	hint_panel.add_child(hint_text)
	tip_holder.add_child(hint_panel)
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
		for look in ["normal", "hover", "pressed"]:
			var look_style := _pill()
			look_style.set_corner_radius_all(14)
			look_style.set_content_margin_all(6)
			# Room under the icon for its name
			look_style.content_margin_bottom = 21
			look_style.content_margin_top = 3
			button.add_theme_stylebox_override(look, look_style)
		button.pivot_offset = Vector2(POWER_BUTTON, POWER_BUTTON) / 2
		button.pressed.connect(_use_power.bind(id))
		# Its name, so a new player knows the four icons, as the research report asked
		var title := Label.new()
		title.text = POWER_NAMES[id]
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.position = Vector2(0, POWER_BUTTON - 21)
		title.size = Vector2(POWER_BUTTON, 18)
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
		count.add_theme_font_size_override("font_size", 17)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var badge := StyleBoxFlat.new()
		badge.bg_color = Color("d8344f")
		badge.set_corner_radius_all(11)
		badge.content_margin_left = 6
		badge.content_margin_right = 6
		count.add_theme_stylebox_override("normal", badge)
		count.position = Vector2(POWER_BUTTON - 18, -8)
		count.custom_minimum_size = Vector2(24, 24)
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(count)
		row.add_child(button)
		power_buttons[id] = button

	_fit_safe_area()
	get_viewport().size_changed.connect(_fit_safe_area)
	hud_top.resized.connect(_place_top_bar)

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
	style.set_corner_radius_all(18)
	style.set_content_margin_all(24)
	# Solid, so nothing in the room reads through the words, as it did before 2026-10-02
	style.bg_color.a = 0.97
	card.add_theme_stylebox_override("panel", style)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	card.add_child(box)
	card_title = Label.new()
	card_title.add_theme_font_size_override("font_size", 36)
	card_title.add_theme_color_override("font_color", Color("ffd23f"))
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_title)
	card_body = Label.new()
	card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_body)
	card_note = Label.new()
	card_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_note.custom_minimum_size.x = 280
	card_note.add_theme_font_size_override("font_size", 18)
	card_note.add_theme_constant_override("line_spacing", -4)
	card_note.add_theme_color_override("font_color", Color("ffd23f"))
	card_note.visible = false
	box.add_child(card_note)
	card_button = Button.new()
	card_button.custom_minimum_size = Vector2(200, 56)
	var button_style := _pill()
	button_style.bg_color = Color("2fb146")
	button_style.set_corner_radius_all(14)
	card_button.add_theme_stylebox_override("normal", button_style)
	card_button.add_theme_stylebox_override("hover", button_style)
	card_button.add_theme_stylebox_override("pressed", button_style)
	card_button.add_theme_font_size_override("font_size", 26)
	_button_words(card_button)
	# The card goes before its action starts, so a second press or Back cannot start it
	# twice
	card_button.pressed.connect(func():
		_sfx("click")
		card.visible = false
		card_action.call())
	box.add_child(card_button)
	card_cancel = Button.new()
	card_cancel.custom_minimum_size = Vector2(200, TAP_MIN)
	card_cancel.focus_mode = Control.FOCUS_NONE
	var cancel_style := _pill()
	cancel_style.set_corner_radius_all(14)
	for look in ["normal", "hover", "pressed"]:
		card_cancel.add_theme_stylebox_override(look, cancel_style)
	card_cancel.add_theme_font_size_override("font_size", 22)
	_button_words(card_cancel)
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
	_build_credits(layer, theme)
	# A tip would show through a card laid over the game, so opening one puts the tip away
	for sheet in [settings_sheet, hero_picker, credits_sheet, privacy_sheet, licences_sheet]:
		sheet.visibility_changed.connect(func():
			if sheet.visible:
				_hide_tip())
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
	tip_holder.offset_top = _bar_bottom() + 10
	hud_bottom.offset_bottom = -14 - safe_bottom
	_frame_view()
	_fit_cards()
	_held_sideways()
	if card != null and card.visible:
		_place_card()


## The top bar sits in the middle, as the power-ups do, and the advice line under it is as
## wide as it. On a tablet or a computer the bar sat at the left edge and the advice line
## ran across the whole screen until 2026-10-07. Run again whenever the bar changes size,
## since its boxes take their final size after the first layout.
func _place_top_bar() -> void:
	var bar_x := maxf(12.0, (get_viewport().get_visible_rect().size.x - hud_top.size.x) / 2)
	hud_top.position = Vector2(bar_x, 14 + safe_top)
	tip_holder.offset_left = bar_x
	tip_holder.offset_right = -bar_x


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


## A card's holder and its scrolling part, fitted now and whenever it opens
func _keep_fitted(holder: MarginContainer, scroll: ScrollContainer) -> void:
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		holder.add_theme_constant_override("margin_" + side, 16)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	var words := _gold_words("Turn your phone\nupright to play", 48, 360.0)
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
		heart.modulate = Color.WHITE if i < hearts else Color(0.25, 0.22, 0.28, 0.9)


## Shows the card over a dim sheet. A win's card sits low, just above the power-ups, so the
## hero's victory pose stays clear above it, and its sheet darkens only the bottom of the
## screen. The others sit in the middle over an even dim. Until 2026-10-02 every card sat
## in the middle, on top of the cheering hero.
func _show_card(title: String, body: String, button: String, action := load_level, cancel := "", note := "", cancel_action := Callable()) -> void:
	card_action = action
	card_cancel_action = cancel_action
	card_title.text = title
	card_body.text = body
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


## White words with a dark edge on a green button, like the numbers, in every state. The
## engine's own pale grey made them look switched off until 2026-10-02.
func _button_words(button: Button) -> void:
	for look in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(look, Color.WHITE)
	button.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.14))
	button.add_theme_constant_override("outline_size", 6)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


## The round gold knob of a volume slider, drawn here: brighter while held.
func _knob(held: bool) -> Texture2D:
	var image := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	var gold := Color("ffe36a") if held else Color("ffd23f")
	for y in 30:
		for x in 30:
			var r := Vector2(x - 14.5, y - 14.5).length()
			if r <= 14.5:
				image.set_pixel(x, y, Color(0.1, 0.06, 0.14) if r > 11.0 else (gold.lightened(0.4) if y < 11 and r < 7.0 else gold))
	return ImageTexture.create_from_image(image)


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


## Big words in the game's gold with a dark edge and a soft shadow, as the numbers have:
## the title, the boss's name and the ending's headline. `width` caps the size so the
## widest line fits in that many units.
func _gold_words(text: String, size: int, width: float) -> Label:
	var widest := 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x / 100.0 + 0.3)
	size = mini(size, int(width / widest))
	var words := Label.new()
	words.text = text
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.label_settings = LabelSettings.new()
	words.label_settings.font = font
	words.label_settings.font_size = size
	words.label_settings.font_color = Color("ffd23f")
	words.label_settings.outline_color = Color(0.1, 0.06, 0.14)
	words.label_settings.outline_size = maxi(int(size * 0.24), 4)
	words.label_settings.shadow_color = Color(0, 0, 0, 0.4)
	words.label_settings.shadow_offset = Vector2(0, size * 0.06)
	words.label_settings.line_spacing = -size * 0.3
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
	tap.add_theme_font_size_override("font_size", 32)
	tap.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.14))
	tap.add_theme_constant_override("outline_size", 9)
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
	if level_hint == "" and not swiped and state.level.towers.size() > 1:
		_say(SWIPE_TIP)
	else:
		_say(level_hint, level_number <= TEACHING_LEVELS)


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
	"intro": "The Dark Lord comes", "24": "The Troll Chief", "25": "The Troll Chief falls",
	"49": "The Archmage", "50": "The Archmage falls", "74": "The Champion",
	"75": "The Champion falls", "99": "The Dark Lord", "100": "The land is saved",
}


func _open_story_list(layer: CanvasLayer, theme: Theme) -> void:
	if is_instance_valid(story_sheet):
		story_sheet.queue_free()
	story_sheet = ColorRect.new()
	story_sheet.color = Color(0.04, 0.03, 0.06, 0.75)
	story_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(story_sheet)
	var holder := MarginContainer.new()
	story_sheet.add_child(holder)
	var panel := PanelContainer.new()
	panel.theme = theme
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var style := _pill()
	style.set_corner_radius_all(18)
	style.set_content_margin_all(20)
	style.bg_color.a = 0.97
	panel.add_theme_stylebox_override("panel", style)
	holder.add_child(panel)
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	panel.add_child(outer)
	var title := Label.new()
	title.text = "Story"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color("ffd23f"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outer.add_child(title)
	# Nine scenes do not fit a short screen, so the list scrolls between the title and Done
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
		row.add_theme_font_size_override("font_size", 20)
		row.add_theme_color_override("font_color", Color("ffd23f"))
		row.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
		for look in ["normal", "hover", "pressed", "disabled"]:
			row.add_theme_stylebox_override(look, _pill())
		row.pressed.connect(func():
			_sfx("click")
			_story(key, true))
		box.add_child(row)
	var close := Button.new()
	close.text = "Done"
	close.custom_minimum_size = Vector2(200, 56)
	close.focus_mode = Control.FOCUS_NONE
	var close_style := _pill()
	close_style.bg_color = Color("2fb146")
	close_style.set_corner_radius_all(14)
	for look in ["normal", "hover", "pressed"]:
		close.add_theme_stylebox_override(look, close_style)
	close.add_theme_font_size_override("font_size", 26)
	_button_words(close)
	close.pressed.connect(func():
		_sfx("click")
		story_sheet.queue_free())
	outer.add_child(close)
	_pixel_styles(panel)
	_fit_card(holder, scroll)


## A chapter boss's name across the screen as his level opens, once: a small BOSS over THE
## TROLL CHIEF, gold on a dark band, below the advice line. It slides in, stays about two
## seconds and fades, and never takes a tap. Under Reduce motion it shows and goes without
## sliding. Until 2026-10-02 a boss had no name on screen.
func _boss_banner() -> void:
	if not LIEUTENANTS.has(level_number) or boss_banner_for == level_number:
		return
	boss_banner_for = level_number
	while is_instance_valid(title_layer):
		await get_tree().process_frame
	await _wait(0.5)
	_sfx("grow", -2.0, 0.85)
	var screen := get_viewport().get_visible_rect().size
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var band := Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.size = Vector2(screen.x, 118)
	var top := screen.y * 0.24
	if hint_panel.visible:
		top = maxf(top, hint_panel.get_global_rect().end.y + 16.0)
	band.position = Vector2(0, top)
	layer.add_child(band)
	var back := ColorRect.new()
	# Solid since 2026-10-05: at 0.9 the numbers behind showed through the boss's name
	back.color = Color(0.06, 0.04, 0.07, 1.0)
	back.position = Vector2(0, 10)
	back.size = Vector2(screen.x, 98)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(back)
	for y in [10.0, 106.0]:
		var edge := ColorRect.new()
		edge.color = GOLD
		edge.position = Vector2(0, y)
		edge.size = Vector2(screen.x, 2)
		edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band.add_child(edge)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -6)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.position = Vector2(0, 10)
	words.size = Vector2(screen.x, 98)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.add_child(words)
	var small := _gold_words("BOSS", 22, screen.x)
	small.label_settings.font_color = Color("ff6a5a")
	words.add_child(small)
	words.add_child(_gold_words(LIEUTENANTS[level_number][2].to_upper(), 46, screen.x - 40.0))
	# Stretched across again if the phone turns while it shows
	var refit := func():
		var wide := get_viewport().get_visible_rect().size.x
		band.size.x = wide
		for part in band.get_children():
			part.size.x = wide
	get_viewport().size_changed.connect(refit)
	var tween := create_tween()
	if reduce_motion:
		tween.tween_interval(2.3)
	else:
		band.modulate.a = 0.0
		words.position.x = -screen.x * 0.25
		tween.tween_property(band, "modulate:a", 1.0, 0.25)
		tween.parallel().tween_property(words, "position:x", 0.0, 0.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_interval(1.9)
		tween.tween_property(band, "modulate:a", 0.0, 0.4)
	tween.tween_callback(func():
		get_viewport().size_changed.disconnect(refit)
		layer.queue_free())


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
	var headline := _gold_words("THE LAND\nIS SAVED", 76, screen.x - 40.0)
	headline.position = Vector2(0, 30 + safe_top)
	headline.size = Vector2(screen.x, 0)
	layer.add_child(headline)
	# Laid out again if the phone turns: the words across the top, and the confetti and
	# sparkles over the whole screen
	var refit := func():
		var now := get_viewport().get_visible_rect().size
		var fitted := _gold_words(headline.text, 76, now.x - 40.0)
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
	_show_card("You did it!", "The Dark Lord is beaten.\nAll %d levels climbed!" % levels.size(), "Climb again", func():
		get_viewport().size_changed.disconnect(refit)
		layer.queue_free()
		hud_top.visible = true
		hud_bottom.visible = true
		owed.erase("ending")
		_commit()
		load_level())


## The pixel-art frame from sprites/ui/frame.png in place of a flat panel: dark stone
## bricks inside a gold bevel with notched corners, drawn as a 9-slice. It keeps the flat
## style's content margins, so nothing inside moves. Drawn with hard pixel edges.
func _framed(flat: StyleBox) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://sprites/ui/frame.png")
	s.set_texture_margin_all(6)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_content_margin(side, flat.get_content_margin(side))
	return s


## Puts the pixel-art frame on the top bar's boxes, the power-ups, the advice line and the
## cards, 2026-10-02, in place of the flat dark panels with a thin gold line, which read
## as a casual puzzle game. Only the frame is drawn with hard pixel edges: what is inside
## keeps its smooth filtering, so the icons and the heroes do not turn jagged.
func _frame_panels() -> void:
	var panels: Array = [hud_level.get_parent(), hud_hearts.get_parent().get_parent(), hint_panel, card]
	for sheet in [settings_sheet, hero_picker, credits_sheet, privacy_sheet, licences_sheet]:
		panels.append(sheet.get_child(0).get_child(0))
	for panel in panels:
		panel.add_theme_stylebox_override("panel", _framed(panel.get_theme_stylebox("panel")))
		panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		panel.get_child(0).texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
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
	# The rest of the flat boxes, in every card and the power-up badges, become pixel plates
	for root in [card, settings_sheet, hero_picker, credits_sheet, privacy_sheet] + power_buttons.values():
		_pixel_styles(root)


## Swaps the flat rounded boxes under `node` for pixel plates of the same colour: green
## buttons, red count badges, gold slider fills, dark slider tracks, and the gold-edged
## switches and links. Content margins stay as they were, so nothing moves.
func _pixel_styles(node: Node) -> void:
	if node is Control:
		var names: Array = ["normal", "hover", "pressed", "disabled", "panel", "slider", "grabber_area", "grabber_area_highlight"]
		for look in names:
			if not node.has_theme_stylebox_override(look):
				continue
			var flat = node.get_theme_stylebox(look)
			if not flat is StyleBoxFlat:
				continue
			var plate := ""
			var color: Color = flat.bg_color
			if color.is_equal_approx(Color("2fb146")):
				plate = "plate-green"
			elif color.is_equal_approx(Color("d8344f")):
				plate = "plate-red"
			elif color.is_equal_approx(Color("ffd23f")):
				plate = "plate-gold"
			elif look == "slider":
				plate = "plate-dark"
			elif flat.border_width_top > 0:
				plate = "frame"
			if plate == "":
				continue
			var s := StyleBoxTexture.new()
			s.texture = load("res://sprites/ui/%s.png" % plate)
			s.set_texture_margin_all(6)
			s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
			for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				s.set_content_margin(side, flat.get_content_margin(side))
			node.add_theme_stylebox_override(look, s)
			node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if node is HSlider:
			node.add_theme_icon_override("grabber", load("res://sprites/ui/knob.png"))
			node.add_theme_icon_override("grabber_highlight", load("res://sprites/ui/knob-held.png"))
			node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for child in node.get_children():
		_pixel_styles(child)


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


## A clean level cracks the egg, up to ready.
func _crack_egg() -> void:
	if egg < EGG_CRACKS:
		egg += 1
		# A chime after the win's own, higher when the egg is ready. The crack made no
		# sound until 2026-10-07 (full audit AU6).
		var ready := egg >= EGG_CRACKS
		get_tree().create_timer(0.9).timeout.connect(func(): _sfx("gem", -4.0, 1.25 if ready else 0.8))
	_show_egg()


## The egg's picture for its cracks. A ready egg wobbles every second or so, and glows.
func _show_egg() -> void:
	if hud_egg == null:
		return
	egg_picture.texture = load("res://sprites/ui/egg-%d.png" % egg)
	if egg >= EGG_CRACKS:
		if egg_shake == null or not egg_shake.is_valid():
			egg_shake = egg_picture.create_tween().set_loops()
			for side in [-0.22, 0.22, -0.16, 0.16, 0.0]:
				egg_shake.tween_property(egg_picture, "rotation", side, 0.06)
			egg_shake.tween_interval(0.0 if reduce_motion else 0.9)
		egg_picture.modulate = Color(1.25, 1.15, 0.85)
	else:
		if egg_shake != null and egg_shake.is_valid():
			egg_shake.kill()
		egg_shake = null
		egg_picture.rotation = 0.0
		egg_picture.modulate = Color.WHITE


## A tap on the egg opens it when ready, or says how far it has to go.
func _tap_egg() -> void:
	if egg < EGG_CRACKS:
		_sfx("click")
		var left := EGG_CRACKS - egg
		_say("Clear %d more level%s without losing a heart to crack the egg. It holds 1 to 3 power-ups." % [left, "" if left == 1 else "s"])
		return
	if busy or card.visible or is_instance_valid(story_player) or is_instance_valid(title_layer):
		return
	_open_egg()


## The prizes, from EGG_COUNT and EGG_ODDS: one to three power-ups
func _egg_prizes() -> Array:
	var count := 1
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


## Opens a ready egg. The prizes and the empty egg are saved together before it plays, so
## closing the game in the middle neither loses a prize nor gives it twice.
func _open_egg() -> void:
	var prizes := _egg_prizes()
	# --eggprizes=hint,bomb picks them, for a test
	var picked := Array(args.get("eggprizes", "").split(",", false)).filter(func(id): return id in Rules.ITEMS)
	if not picked.is_empty():
		prizes = picked.slice(0, 3)
	for prize in prizes:
		items[prize] = items.get(prize, 0) + 1
	egg = 0
	_commit()
	await _egg_opening(prizes)
	_show_egg()
	_show_powers()


## The opening. The egg is Tuan's pick of 2026-10-05, drawn by an image model in the items'
## style and cut up by art/tools/egg_frames.py. It flies to the middle and grows to fill the
## screen. It shakes three times, harder each time, light flaring out of its cracks and
## chips flying off. Then the tip blows off, light pours up out of the open egg, and the
## prizes pop out of it one at a time with a rising ding, each on a beam of light. Three
## prizes are the jackpot, as Tuan asked: "it's like popping out three like jackpot". A tap
## skips to the prizes, never past them.
func _egg_opening(prizes: Array) -> void:
	busy = true
	egg_skip = false
	egg_hurry = false
	# The buttons count up as each prize lands, so they start without them
	_show_powers()
	for prize in prizes:
		var count: Label = power_buttons[prize].get_node("count")
		count.text = str(int(count.text) - 1)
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
	for i in prizes.size():
		var lift := 26.0 if prizes.size() == 3 and i == 1 else 0.0
		spots.append(Vector2(middle.x + (i - (prizes.size() - 1) / 2.0) * spread, opening.y - rise - lift))
	var layer := CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	# The level dims, but not the power-ups, so the prizes have somewhere to go
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0)
	dim.size = Vector2(screen.x, buttons_top)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(dim)
	var glow := Sprite2D.new()
	glow.texture = _soft_dot()
	glow.position = opening
	glow.scale = Vector2.ONE * EGG_BODY_W * zoom * 1.4 / 64.0
	glow.modulate = Color(GOLD, 0.0)
	var glow_add := CanvasItemMaterial.new()
	glow_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = glow_add
	# Behind the egg, a halo round it and a light inside its opening
	layer.add_child(glow)
	# One beam per prize, from inside the egg up to the prize's place, grown as it pops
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
	shell.position = egg_picture.get_global_rect().get_center()
	shell.scale = Vector2.ONE * egg_picture.size.y / EGG_BIG.y * 1.3
	layer.add_child(shell)
	egg_picture.visible = false
	# Every tap on the screen while it plays skips ahead
	var catcher := Control.new()
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	var started := Time.get_ticks_msec()
	catcher.gui_input.connect(func(event: InputEvent):
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
			if egg_skip:
				egg_hurry = true
			elif Time.get_ticks_msec() - started > 300:
				egg_skip = true)
	layer.add_child(catcher)
	_sfx("click")
	_buzz(10)
	_duck_music(3.4 + 0.45 * prizes.size())
	var moves: Array[Tween] = []
	var bottom := Sprite2D.new()
	# Build-up: fly to the middle and grow, three shakes, the break
	var fly := create_tween().set_parallel()
	moves.append(fly)
	fly.tween_property(dim, "color:a", 0.75, 0.4)
	fly.tween_property(shell, "position", middle, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	fly.tween_property(shell, "scale", Vector2.ONE * zoom, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var skipped := await _egg_wait(0.6)
	if not skipped and reduce_motion:
		skipped = await _egg_wait(0.3)
	if not skipped and not reduce_motion:
		for i in 3:
			# Each shake is harder: it squashes, leans, and light flares out of the cracks
			var turn := deg_to_rad(4.0 + 3.0 * i)
			var squash := 0.06 + 0.03 * i
			var wobble := create_tween()
			moves.append(wobble)
			wobble.tween_property(shell, "scale", Vector2(zoom * (1 + squash), zoom * (1 - squash)), 0.06)
			wobble.parallel().tween_property(shell, "rotation", -turn, 0.06)
			wobble.tween_property(shell, "scale", Vector2(zoom * (1 - squash * 0.6), zoom * (1 + squash * 0.6)), 0.08)
			wobble.parallel().tween_property(shell, "rotation", turn, 0.08)
			wobble.tween_property(shell, "scale", Vector2.ONE * zoom, 0.07)
			wobble.parallel().tween_property(shell, "rotation", 0.0, 0.07)
			var flare := create_tween()
			moves.append(flare)
			flare.tween_property(shell, "modulate", Color(1.15 + 0.08 * i, 1.1 + 0.06 * i, 1.0), 0.05)
			flare.parallel().tween_property(glow, "modulate:a", 0.35 + 0.2 * i, 0.08)
			flare.tween_property(shell, "modulate", Color.WHITE, 0.2)
			_sfx("click", -4.0, 0.8 + 0.15 * i)
			_buzz(10 + 5 * i)
			_egg_chips(layer, opening, zoom, 1 + i)
			_pixel_burst(layer, opening + Vector2(randf_range(-60.0, 60.0) * zoom, 0), GOLD, 4 + 3 * i)
			if await _egg_wait(0.32 - 0.04 * i):
				skipped = true
				break
	if not skipped and not reduce_motion:
		# The break: a white flash, the tip blows off with chips of shell, the rest stays
		# and light pours up out of it
		_sfx("chest")
		_buzz(30)
		shake = maxf(shake, 0.2)
		if _flash_allowed():
			var flash := ColorRect.new()
			flash.color = Color(1, 0.97, 0.85, 0.75)
			flash.size = screen
			flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(flash)
			var fade := create_tween()
			fade.tween_property(flash, "color:a", 0.0, 0.15)
			fade.tween_callback(flash.queue_free)
		bottom.texture = load("res://sprites/ui/egg-big-bottom.png")
		bottom.position = middle
		bottom.scale = Vector2.ONE * zoom
		layer.add_child(bottom)
		var tip := Sprite2D.new()
		tip.texture = load("res://sprites/ui/egg-big-top.png")
		tip.position = middle
		tip.scale = Vector2.ONE * zoom
		layer.add_child(tip)
		shell.visible = false
		var off := create_tween().set_parallel()
		off.tween_property(tip, "position", middle + Vector2(screen.x * 0.55, -screen.y * 0.45), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		off.tween_property(tip, "rotation", 4.0, 0.6)
		off.tween_property(tip, "modulate:a", 0.0, 0.25).set_delay(0.35)
		off.chain().tween_callback(tip.queue_free)
		_egg_chips(layer, opening, zoom, 6)
		_pixel_burst(layer, opening, GOLD, 24)
		# The open egg bobs once as the tip leaves it
		var bob := create_tween()
		moves.append(bob)
		bob.tween_property(bottom, "scale", Vector2(zoom * 1.08, zoom * 0.92), 0.06)
		bob.tween_property(bottom, "scale", Vector2.ONE * zoom, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var shine := create_tween()
		moves.append(shine)
		shine.tween_property(glow, "modulate:a", 0.9, 0.1)
		shine.parallel().tween_property(glow, "scale", glow.scale * 1.3, 0.2)
		skipped = await _egg_wait(0.35)
	# A skip lands here at once
	for move in moves:
		if move.is_valid():
			move.kill()
	shell.visible = false
	dim.color.a = 0.75
	if not bottom.texture:
		bottom.texture = load("res://sprites/ui/egg-big-bottom.png")
		bottom.position = middle
		layer.add_child(bottom)
	bottom.scale = Vector2.ONE * zoom
	glow.modulate.a = 0.8
	# The prizes pop out one at a time, each with a higher ding
	var shown_parts := [bottom, dim, glow] + beams
	var icons := []
	var turns: Array[Tween] = []
	var single := prizes.size() == 1
	for i in prizes.size():
		if i > 0 and not skipped:
			skipped = await _egg_wait(0.42)
		var prize: String = prizes[i]
		var colour: Color = EGG_COLOURS[prize]
		var at: Vector2 = spots[i]
		var grow := create_tween()
		grow.tween_property(beams[i], "scale:y", 1.0, 0.18).set_ease(Tween.EASE_OUT)
		var reach := 150.0 if single else 90.0
		var rays := Control.new()
		rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rays.position = at
		rays.scale = Vector2.ZERO
		rays.draw.connect(func():
			for k in 16:
				var a := TAU * k / 16.0
				rays.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a - 0.05) * reach, Vector2.from_angle(a + 0.05) * reach]), Color(colour, 0.25)))
		layer.add_child(rays)
		shown_parts.append(rays)
		var ring := Control.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.position = at
		ring.set_meta("r", 0.0)
		# Nothing at a size of nothing: a ring of radius 0 drawn 6 wide crashed the browser's
		# software renderer, 2026-10-05
		ring.draw.connect(func():
			if ring.get_meta("r") > 4.0:
				ring.draw_arc(Vector2.ZERO, ring.get_meta("r"), 0.0, TAU, 48, Color.WHITE, 6.0))
		layer.add_child(ring)
		# The prize shoots up out of the egg to its place, and lands with a ring
		var prize_icon := Sprite2D.new()
		prize_icon.texture = load("res://sprites/ui/power-%s.png" % prize)
		prize_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		prize_icon.position = opening
		prize_icon.scale = Vector2.ONE * 0.2
		layer.add_child(prize_icon)
		icons.append(prize_icon)
		var width := 280.0 if single else spread
		var name := _gold_words(EGG_NAMES[prize], 40 if single else 24, width)
		name.label_settings.font_color = colour
		name.size = Vector2(width, 60)
		name.position = Vector2(at.x - width / 2, at.y + 40)
		name.modulate.a = 0.0
		layer.add_child(name)
		shown_parts.append(name)
		_sfx("gem", 0.0, 1.0 + 0.18 * i)
		_buzz(15 + 5 * i)
		var pop := create_tween().set_parallel()
		pop.tween_property(prize_icon, "position", at, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(prize_icon, "scale", Vector2.ONE * 0.85, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_callback(func(): _pixel_burst(layer, at, colour, 12 if single else 9)).set_delay(0.22)
		pop.tween_property(rays, "scale", Vector2.ONE, 0.25).set_delay(0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pop.tween_property(name, "modulate:a", 1.0, 0.15).set_delay(0.3)
		pop.tween_property(prize_icon, "scale", Vector2.ONE * 0.68, 0.15).set_delay(0.3)
		if not reduce_motion:
			pop.tween_method(func(r: float):
				ring.set_meta("r", r)
				ring.modulate.a = 1.0 - r / 90.0
				ring.queue_redraw(), 0.0, 90.0, 0.22).set_delay(0.22)
			# Bound to the layer, so the endless turn ends with it
			var turn := layer.create_tween().set_loops()
			turn.tween_property(rays, "rotation", TAU, 9.0).from(0.0)
			turns.append(turn)
	if prizes.size() == 3:
		# The jackpot: a gold flash, the word slams in, and gold bursts round it
		if not skipped:
			skipped = await _egg_wait(0.35)
		_sfx("win", -3.0)
		_buzz(40)
		if not reduce_motion:
			shake = maxf(shake, 0.25)
		if _flash_allowed():
			var gold_flash := ColorRect.new()
			gold_flash.color = Color(GOLD, 0.45)
			gold_flash.size = screen
			gold_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(gold_flash)
			var flash_out := create_tween()
			flash_out.tween_property(gold_flash, "color:a", 0.0, 0.3)
			flash_out.tween_callback(gold_flash.queue_free)
		var jackpot := _gold_words("JACKPOT!", 64, screen.x - 40.0)
		jackpot.size = Vector2(screen.x - 40.0, 90)
		jackpot.position = Vector2(20, maxf(spots[1].y - 190.0, 70.0))
		jackpot.pivot_offset = jackpot.size / 2
		jackpot.scale = Vector2.ONE * 2.4
		jackpot.modulate.a = 0.0
		layer.add_child(jackpot)
		shown_parts.append(jackpot)
		var slam := create_tween().set_parallel()
		slam.tween_property(jackpot, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		slam.tween_property(jackpot, "modulate:a", 1.0, 0.12)
		if not reduce_motion:
			# Bound to the layer, so it ends with it
			var sway := layer.create_tween().set_loops()
			sway.tween_property(jackpot, "rotation", 0.05, 0.5).set_trans(Tween.TRANS_SINE)
			sway.tween_property(jackpot, "rotation", -0.05, 0.5).set_trans(Tween.TRANS_SINE)
			turns.append(sway)
			for k in 5:
				_pixel_burst(layer, Vector2(screen.x * (0.1 + 0.2 * k), jackpot.position.y + 45.0 + randf_range(-30.0, 30.0)), GOLD, 10)
	if "shockwave" in prizes and not reduce_motion:
		# The rare one gets a bonus beat, and only after it is shown
		_sfx("shockwave", -10.0)
		for turn in turns:
			turn.set_speed_scale(4.0)
		get_tree().create_timer(0.4).timeout.connect(func():
			for turn in turns:
				if turn.is_valid():
					turn.set_speed_scale(1.0))
	# Time to read the names; a tap goes on
	egg_skip = true
	var hold := Time.get_ticks_msec() + 900 + 200 * (prizes.size() - 1)
	while Time.get_ticks_msec() < hold and not egg_hurry:
		await get_tree().process_frame
	# Each prize flies down to its button, one after another, and the button's count goes
	# up as it lands
	var away := create_tween().set_parallel()
	for part in shown_parts:
		away.tween_property(part, "modulate:a", 0.0, 0.3)
	for i in prizes.size():
		var prize: String = prizes[i]
		var button: Button = power_buttons[prize]
		var landing := button.get_global_rect().get_center()
		var flight := create_tween().set_parallel()
		flight.tween_property(icons[i], "position", landing, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.12 * i)
		flight.tween_property(icons[i], "scale", Vector2.ONE * 0.35, 0.4).set_delay(0.12 * i)
		flight.chain().tween_callback(func():
			icons[i].visible = false
			_sfx("click")
			_buzz(15)
			var count: Label = button.get_node("count")
			count.text = str(int(count.text) + 1)
			button.pivot_offset = button.size / 2
			var pop := create_tween()
			pop.tween_property(button, "scale", Vector2.ONE * 1.3, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pop.tween_property(button, "scale", Vector2.ONE, 0.18))
	await _wait(0.45 + 0.12 * prizes.size())
	# The rays' endless turns stop before their layer goes. Left to find their rays freed,
	# two of them crashed the browser tab, 2026-10-05.
	for turn in turns:
		if turn.is_valid():
			turn.kill()
	layer.queue_free()
	egg_picture.visible = true
	busy = false


## Chips of shell thrown up and out from the egg's crack, falling as they spin.
func _egg_chips(layer: CanvasLayer, at: Vector2, zoom: float, count: int) -> void:
	var screen := get_viewport().get_visible_rect().size
	for i in count:
		var chip := Sprite2D.new()
		chip.texture = load("res://sprites/ui/egg-shard-%d.png" % (i % 2))
		# From the egg's sides, where the crack meets its edge, not over its face
		var side := -1.0 if i % 2 == 0 else 1.0
		chip.position = at + Vector2(side * randf_range(95.0, 120.0) * zoom, randf_range(-15.0, 10.0) * zoom)
		chip.scale = Vector2.ONE * zoom * randf_range(0.6, 1.0)
		layer.add_child(chip)
		var out := Vector2(side * randf_range(0.1, 0.4) * screen.x, randf_range(-260.0, -120.0))
		var fall := create_tween().set_parallel()
		fall.tween_property(chip, "position:x", chip.position.x + out.x, 0.8)
		fall.tween_property(chip, "position:y", chip.position.y + out.y, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fall.tween_property(chip, "position:y", chip.position.y + out.y + 360.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).set_delay(0.35)
		fall.tween_property(chip, "rotation", randf_range(-6.0, 6.0), 0.8)
		fall.tween_property(chip, "modulate:a", 0.0, 0.25).set_delay(0.55)
		fall.chain().tween_callback(chip.queue_free)


## Waits, and says whether a tap skipped ahead in the meantime.
func _egg_wait(seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		if egg_skip:
			return true
		await get_tree().process_frame
	return egg_skip


## Square pixel sparks thrown out from `at` on a flat layer.
func _pixel_burst(layer: CanvasLayer, at: Vector2, colour: Color, count: int) -> void:
	for i in count:
		var spark := ColorRect.new()
		spark.color = colour.lightened(randf() * 0.4)
		spark.size = Vector2(6, 6)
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
