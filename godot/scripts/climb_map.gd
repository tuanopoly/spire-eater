## The climb map, 3A of design/overhaul-plan-v1.md with the parts design/crowns-and-outfits-v1.md
## adds: a land four screens high with a path of 100 stones, from the village in the morning
## meadow at the bottom to the Dark Lord's keep at the top. A beaten level's stone carries an
## empty crown, a crowned one a gold crown, and the boss flags at 25, 50, 75 and 100 get the
## boss's head in gold once he is beaten. A named level's stone has a blue pennant. A tap on a beaten stone opens a card with a Play
## button that starts a replay. main.gd fills in `stones` and the textures, and answers `play`
## and `closed`.
##
## The art is art/overhaul/map/, copied in by tools/add_overhaul_art.py (its README says how
## it is used):
##   sprites/map/map-1.png to map-4.png   the land as four phone screens, 390 x 844 map
##                                         pixels each, map-1 at the bottom
##   sprites/map/map.json                  each stone's middle in map pixels, and its kind
##   sprites/map/markers/*.png             the stones, the small crowns and the boss badges
##   sprites/map/markers.json              the pixel of each marker that goes on the stone
## One map pixel is one point of a 390-point phone; on a wider screen the map is scaled to the
## column's width. It is drawn with hard pixels.
class_name ClimbMap
extends Control

signal play(level: int)
signal closed
## The walk after a win: each hop leaving the ground, and the landing on the new stone
signal hopped(index: int)
signal landed

const COUNT := 100
const SCREENS := 4
const INK := Color(0.07, 0.06, 0.08)
const GOLD := Color("e0b04a")
const BRIGHT := Color("ffd23f")
## The level numbers on the stones' faces: dark brown on open stones, grey on locked ones
const NUMBER := Color("3a2410")
## Lightened from aaa6b4 on 2026-10-30: at 1 point a font pixel it read 2.3 to 1 on the locked stone
const NUMBER_LOCKED := Color("e8e4f0")
## A tap this many map pixels from a stone's middle opens it, so a stone's tap area is 48 points
## across, cut by the nearest stone along the path. Stones are 41.5 to 44.4 apart.
const REACH := 24.0
const ART := "res://sprites/map/"
## The map's motion. Every part of it snapped or took 0.7 s until 2026-10-30, when Tuan played
## 2.0 on his phone and found the walk "too fast". The producer's call: the map fades in and
## the land settles onto the hero's stone in 0.4 s, fades out in 0.35 s, and a stone's card
## pops in 0.35 s. The walk after a win holds on the beaten stone for 0.35 s while its mark
## stamps in, hops three times to the next stone in 2.2 s with the map following him, and
## settles for 0.4 s with a puff of dust. A tap skips to the end, as before.
const OPEN_TIME := 0.4
const CLOSE_TIME := 0.35
## How far into the fade the map stops taking taps, so a tap reaches the room showing through
## it. By 0.15 s the map is at about a third of its strength. Before then a tap belongs to the map:
## a player tapping to skip the walk taps on for a moment, and must not walk into a room.
const CLOSE_THROUGH := 0.15
const CARD_TIME := 0.35
## How far the land settles up onto the hero's stone as the map fades in, in points
const SETTLE_PX := 40.0
const STILL_TIME := 0.35
const WALK_TIME := 2.2
const LAND_TIME := 0.4
const HOPS := 3
## How high each hop goes, in map pixels
const HOP_H := 7.0

## One entry for each level from 1 to 100: { "state": "locked", "beaten", "crowned" or
## "current", "name": a named level's name or "", "boss": a story boss's name or "",
## "line": what its card says about the crown }
var stones := []
## The interface's font, also for the stones' numbers, at 1 point a font pixel
var font: Font
var theme_for: Theme
var hero_picture: Texture2D
## Each story boss's head, by level, for the badge on his flag until art's badge is drawn
var heads := {}
var crowns := 0
var next_reward := ""
## The button's words on the card of the stone where the climb is
var climb_words := "Play"

var column := Rect2()
var land: Control
var scroll: ScrollContainer
var token: TextureRect
var card: PanelContainer
var card_title: Label
var card_body: Label
var card_play: Button
var card_level := 0
var screens := []
## The map's size in map pixels, and each stone's middle and kind from map.json
var map_size := Vector2(390, 3376)
var spots := []
var kinds := []
var markers := {}
var anchors := {}
## Mist toward the top of the phone, fixed to the screen and tinted by the chapter at its middle:
## the y each chapter starts at, from the bottom of the map up, and its tint
var haze: TextureRect
var haze_stops := []
var haze_y := -1
var count_label: Label
var next_label: Label
var pressed_at = null
## The drag, done here and not by the ScrollContainer: in the web build at 2 pixels a point
## the container moved the map about twice as far as the finger (full audit 2026-10-29,
## minor 4). The finger's screen position is right where the drag's relative motion was
## not, so the point pressed stays under the finger: [finger y on the screen, scroll then].
var drag_from = null
## The finger's last places, [msec, y], for the glide after it lets go, in points a second
var drag_track := []
var glide := 0.0
var glide_y := 0.0
## While the hero walks after a win, main.gd sets this; a tap then skips the walk
var walking := false
var skipping := false
var walk_tween: Tween
## The fade in or out, and whether the map is on its way out, when it takes no taps
var fade: Tween
var closing := false
## The stone whose mark stamps in after a win, and the mark's size and opacity meanwhile
var stamp_level := 0
var stamp_scale := 1.0
var stamp_alpha := 1.0
var stamp_mark: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	for k in range(1, SCREENS + 1):
		screens.append(load(ART + "map-%d.png" % k))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "map.json"))
	map_size = Vector2(data.size[0], data.size[1])
	for stone in data.stones:
		spots.append(Vector2(stone.at[0], stone.at[1]))
		kinds.append(stone.kind)
	var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ART + "markers.json")).markers
	for id in marks:
		markers[id] = load(ART + "markers/%s.png" % id)
		anchors[id] = Vector2(marks[id].anchor[0], marks[id].anchor[1])
	var back := ColorRect.new()
	back.color = INK
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 8
	# It takes no input of its own; _land_input drags and wheels it
	scroll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scroll)
	land = Control.new()
	land.mouse_filter = Control.MOUSE_FILTER_PASS
	land.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	land.draw.connect(_draw_land)
	land.gui_input.connect(_land_input)
	scroll.add_child(land)
	token = TextureRect.new()
	token.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	token.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	token.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	token.mouse_filter = Control.MOUSE_FILTER_IGNORE
	land.add_child(token)
	# The beaten stone's mark while it stamps in, drawn over the hero who stands on that stone
	stamp_mark = Control.new()
	stamp_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp_mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stamp_mark.draw.connect(_draw_stamp)
	# As big as the land: a Control is culled by its own rectangle, and at no size at the
	# land's top corner it was never drawn
	stamp_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	land.add_child(stamp_mark)
	haze = TextureRect.new()
	haze.texture = load(ART + "haze.png")
	haze.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	haze.stretch_mode = TextureRect.STRETCH_SCALE
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(haze)
	for chapter in data.chapters_from_y:
		haze_stops.append([float(data.chapters_from_y[chapter]), Color(data.haze[chapter])])
	haze_stops.sort_custom(func(a, b): return a[0] > b[0])
	_build_header()
	_build_card()
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()


## The fight bar's boxes, at the bar's own sizes: the crown count in the Level box, the next
## unlock in the hearts box, and Back across the egg's and the gear's.
func _build_header() -> void:
	var bar := HBoxContainer.new()
	bar.name = "header"
	bar.theme = theme_for
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	var count_box := PanelContainer.new()
	count_box.add_theme_stylebox_override("panel", UiKit.frame(0.0))
	count_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.add_child(count_box)
	var count_room := Control.new()
	count_room.custom_minimum_size = Vector2(64, 62)
	count_box.add_child(count_room)
	var word := Label.new()
	word.text = "Crowns"
	UiKit.words(word, UiKit.SMALL, UiKit.C_SECOND)
	count_label = Label.new()
	UiKit.words(count_label, UiKit.TITLE, UiKit.C_TITLE)
	for part: Array in [[word, 7.0], [count_label, 22.0]]:
		part[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		part[0].set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		part[0].offset_top = part[1]
		count_room.add_child(part[0])
	var next_box := PanelContainer.new()
	next_box.custom_minimum_size = Vector2(172, 62)
	next_box.add_theme_stylebox_override("panel", UiKit.frame(8.0))
	next_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bar.add_child(next_box)
	next_label = Label.new()
	UiKit.words(next_label, UiKit.BODY)
	next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	next_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	next_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next_box.add_child(next_label)
	var back := _button("Back", false, UiKit.TITLE)
	back.custom_minimum_size = Vector2(114, 62)
	back.pressed.connect(func():
		if card.visible:
			close_card()
		elif not walking and not closing:
			closed.emit())
	bar.add_child(back)


func _build_card() -> void:
	card = PanelContainer.new()
	card.theme = theme_for
	card.add_theme_stylebox_override("panel", UiKit.frame(18.0))
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.visible = false
	add_child(card)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	card_title = Label.new()
	UiKit.words(card_title, UiKit.TITLE, UiKit.C_TITLE)
	card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(card_title)
	box.add_child(UiKit.divider())
	card_body = Label.new()
	UiKit.words(card_body, UiKit.BODY)
	card_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_body.custom_minimum_size = Vector2(250, 0)
	box.add_child(card_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var close := _button("Close", false)
	close.pressed.connect(close_card)
	row.add_child(close)
	card_play = _button("Play", true)
	card_play.pressed.connect(func():
		if closing:
			return
		card.visible = false
		play.emit(card_level))
	row.add_child(card_play)


func _button(words: String, go: bool, size := UiKit.BODY) -> Button:
	var b := Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(120, 52)
	if go:
		UiKit.gold_button(b)
	else:
		UiKit.dark_button(b, size)
	return b


## The map is a column as wide as a phone, in the middle of a wide screen, four screens high.
func _lay_out() -> void:
	# On a CanvasLayer of its own it has no parent Control to fill, so it takes the screen
	var screen := get_viewport_rect().size
	position = Vector2.ZERO
	size = screen
	if screen.x <= 0 or screen.y <= 0:
		return
	var wide := minf(screen.x, screen.y * 0.62)
	column = Rect2((screen.x - wide) / 2, 0, wide, screen.y)
	scroll.position = Vector2(column.position.x, 0)
	scroll.size = Vector2(wide, screen.y)
	haze.position = scroll.position
	haze.size = scroll.size
	haze_y = -1
	land.custom_minimum_size = Vector2(wide, wide * map_size.y / map_size.x)
	land.size = land.custom_minimum_size
	var bar: Control = get_node("header")
	bar.size = bar.get_combined_minimum_size()
	bar.position = Vector2(column.position.x + floorf((wide - bar.size.x) / 2.0), 14 + safe_top())
	card.position = Vector2(column.position.x + (wide - 300) / 2, screen.y * 0.56)
	card.size = Vector2(300, 0)
	refresh()


## Room the phone's notch takes at the top, set by main.gd
var safe := 0.0
func safe_top() -> float:
	return safe


## Points on the screen for each map pixel
func scale_k() -> float:
	return land.size.x / map_size.x


## Draws everything again from `stones`, and puts the hero on the stone where the climb is.
func refresh() -> void:
	count_label.text = str(crowns)
	_fit_next_label()
	token.texture = hero_picture
	var here := current()
	if here > 0:
		_put_token(stone_at(here), here)
	land.queue_redraw()
	stamp_mark.queue_redraw()


## The next unlock on two lines at the body's size, or at the small size when a line would be
## wider than its box: "Next: Forest outfit" or "Every outfit and slash is yours."
func _fit_next_label() -> void:
	var words := next_reward.replace(" at ", "
at ")
	var room := 172.0 - 16.0
	var fits := true
	for line in words.split("
"):
		fits = fits and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.BODY).x <= room
	next_label.text = words
	UiKit.words(next_label, UiKit.BODY if fits and words.contains("
") else UiKit.SMALL)


## The level where the climb is, 0 if none
func current() -> int:
	for n in stones.size():
		if stones[n].state == "current":
			return n + 1
	return 0


## A stone's middle on the land, from map.json
func stone_at(level: int) -> Vector2:
	return spots[level - 1] * scale_k()


## The hero stands on the stone, his feet 2 map pixels below its middle, at 2 points an art
## pixel as in the fights, facing the next stone up the path. He may cover his own stone, as
## decided on 2026-10-29.
func _put_token(at: Vector2, level := 0) -> void:
	if hero_picture == null:
		token.visible = false
		return
	token.visible = true
	var k := scale_k()
	token.size = hero_picture.get_size() * 2.0 * k
	# The frames have one clear art pixel under the feet, now 2 map pixels
	token.position = (at + Vector2(-token.size.x / 2, 4 * k - token.size.y)).round()
	if level >= 1 and level < COUNT:
		token.flip_h = spots[level].x < spots[level - 1].x


## Shows the stone at the middle of the screen, a little low
func look_at_level(level: int) -> void:
	await get_tree().process_frame
	glide = 0.0
	scroll.scroll_vertical = _scroll_for(level)


func _scroll_for(level: int) -> int:
	return int(stone_at(level).y - size.y * 0.58)


## Fades the map in over OPEN_TIME as the land settles SETTLE_PX up onto the stone of
## `level`, both easing out. With Reduce motion it fades with the land still.
func show_map(level: int, calm: bool) -> void:
	closing = false
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	if fade != null and fade.is_valid():
		fade.kill()
	modulate.a = 0.0
	await get_tree().process_frame
	glide = 0.0
	var target := _scroll_for(level)
	scroll.scroll_vertical = target if calm else target - int(SETTLE_PX)
	fade = create_tween().set_parallel()
	fade.tween_property(self, "modulate:a", 1.0, OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not calm:
		fade.tween_method(func(y: float): scroll.scroll_vertical = roundi(y), float(target) - SETTLE_PX, float(target), OPEN_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await fade.finished


## Whether the fade in is still playing
func opening() -> bool:
	return fade != null and fade.is_valid() and fade.is_running() and not closing


## Fades the map out over CLOSE_TIME, then hides its layer
func hide_map() -> void:
	if closing:
		return
	closing = true
	card.visible = false
	if fade != null and fade.is_valid():
		fade.kill()
	# Timed by the clock and not by a tween, whose first frames under a level opening behind
	# it are long ones and ate a third of the fade
	var from := Time.get_ticks_msec()
	while closing:
		var done := (Time.get_ticks_msec() - from) / 1000.0 / CLOSE_TIME
		if done >= 1.0:
			break
		if done * CLOSE_TIME >= CLOSE_THROUGH:
			mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		modulate.a = 1.0 - Tween.interpolate_value(0.0, 1.0, done, 1.0, Tween.TRANS_QUAD, Tween.EASE_OUT)
		await get_tree().process_frame
	if closing:
		get_parent().visible = false
		modulate.a = 1.0
		closing = false
		mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED


## After a climb's win, once the map has faded in: the beaten stone's mark stamps in from
## 1.25 times while the hero stands still, he hops three times up the path to the next stone
## as the map scrolls with him, and lands with a squash and a puff of dust. Each part ends at
## once after a tap has asked to skip.
func walk(from: int, to: int) -> void:
	var a := stone_at(from)
	var b := stone_at(to)
	var k := scale_k()
	_put_token(a, from)
	# The still, with the stamp
	stamp_level = from
	walk_tween = create_tween().set_parallel()
	walk_tween.tween_method(_set_stamp.bind(true), 1.25, 1.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	walk_tween.tween_method(_set_stamp.bind(false), 0.0, 1.0, 0.08)
	walk_tween.chain().tween_interval(STILL_TIME - 0.25)
	await _play_walk_part()
	_set_stamp(1.0, true)
	_set_stamp(1.0, false)
	stamp_level = 0
	land.queue_redraw()
	if skipping:
		_put_token(b, to)
		return
	# The hops: three of the same length, his way up the path easing in and out, and the land
	# moving with his path, not his hops, so he stays at the same height on the screen
	var follow := scroll.scroll_vertical - a.y
	var hop := [0]
	hopped.emit(0)
	walk_tween = create_tween()
	walk_tween.tween_method(func(e: float):
		var along := 0.5 - 0.5 * cos(PI * e)
		var path := a.lerp(b, along)
		var phase := e * HOPS
		var n := mini(int(phase), HOPS - 1)
		if n > hop[0]:
			hop[0] = n
			hopped.emit(n)
			_squash(Vector2(1.08, 0.92), 0.1)
		var at := path - Vector2(0, sin(PI * (phase - n)) * HOP_H * k)
		_put_token(at, from)
		scroll.scroll_vertical = roundi(path.y + follow), 0.0, 1.0, WALK_TIME)
	await _play_walk_part()
	_put_token(b, to)
	if skipping:
		return
	# The landing
	landed.emit()
	_squash(Vector2(1.2, 0.8), 0.3)
	_dust(b)
	walk_tween = create_tween()
	walk_tween.tween_interval(LAND_TIME)
	await _play_walk_part()


## Waits for walk_tween, which a tap ends at once
func _play_walk_part() -> void:
	if skipping and walk_tween.is_valid():
		walk_tween.custom_step(60.0)
	if walk_tween.is_valid() and walk_tween.is_running():
		await walk_tween.finished


func _set_stamp(value: float, is_scale: bool) -> void:
	if is_scale:
		stamp_scale = value
	else:
		stamp_alpha = value
	stamp_mark.queue_redraw()


## The hero squashes on landing and springs back, from his feet
func _squash(by: Vector2, seconds: float) -> void:
	token.pivot_offset = Vector2(token.size.x / 2, token.size.y)
	var squash := create_tween()
	squash.tween_property(token, "scale", by, 0.05)
	squash.tween_property(token, "scale", Vector2.ONE, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A few square pixels of dust out from under his feet, fading
func _dust(at: Vector2) -> void:
	var k := scale_k()
	for i in 6:
		var mote := ColorRect.new()
		mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mote.color = Color(0.86, 0.8, 0.66, 0.9)
		mote.size = Vector2.ONE * 2.0 * k
		var side := -1.0 if i % 2 == 0 else 1.0
		mote.position = at + Vector2(side * (2 + i) * k, 1.0 * k) - mote.size / 2
		land.add_child(mote)
		var puff := create_tween().set_parallel()
		puff.tween_property(mote, "position", mote.position + Vector2(side * randf_range(6.0, 12.0), -randf_range(2.0, 6.0)) * k, 0.35) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		puff.tween_property(mote, "modulate:a", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		puff.chain().tween_callback(mote.queue_free)


## A tap while the hero walks skips the rest of the walk, the producer's call of 2026-10-29
func skip_walk() -> void:
	if not walking or skipping:
		return
	skipping = true
	if walk_tween != null and walk_tween.is_valid() and walk_tween.is_running():
		walk_tween.custom_step(60.0)
	if fade != null and fade.is_valid() and fade.is_running() and not closing:
		fade.custom_step(60.0)


func _input(event: InputEvent) -> void:
	if not walking or not is_visible_in_tree():
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
		skip_walk()
		get_viewport().set_input_as_handled()


func _land_input(event: InputEvent) -> void:
	if walking or closing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		glide = 0.0
		scroll.scroll_vertical += int(60.0 * event.factor * (-1.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pressed_at = event.position
			drag_from = [event.global_position.y, scroll.scroll_vertical]
			drag_track = [[Time.get_ticks_msec(), event.global_position.y]]
			glide = 0.0
		else:
			if pressed_at != null and event.position.distance_to(pressed_at) < 12.0:
				_tap(event.position)
			elif drag_from != null:
				_let_go()
			pressed_at = null
			drag_from = null
	elif event is InputEventMouseMotion and drag_from != null:
		if pressed_at != null and event.position.distance_to(pressed_at) >= 12.0:
			pressed_at = null
		if pressed_at == null:
			scroll.scroll_vertical = roundi(drag_from[1] - (event.global_position.y - drag_from[0]))
		var now := Time.get_ticks_msec()
		drag_track.append([now, event.global_position.y])
		drag_track = drag_track.filter(func(p): return now - p[0] <= 100)


## A drag let go while moving glides on and slows, as the ScrollContainer's did
func _let_go() -> void:
	glide = 0.0
	if drag_track.size() < 2 or Time.get_ticks_msec() - drag_track[-1][0] > 80:
		return
	var span: float = (drag_track[-1][0] - drag_track[0][0]) / 1000.0
	if span > 0.0:
		glide = -(drag_track[-1][1] - drag_track[0][1]) / span
		glide_y = scroll.scroll_vertical


func _process(delta: float) -> void:
	_tint_haze()
	if glide == 0.0 or drag_from != null:
		return
	glide_y += glide * delta
	scroll.scroll_vertical = roundi(glide_y)
	glide *= exp(-delta * 4.0)
	if absf(glide) < 30.0 or scroll.scroll_vertical != roundi(glide_y):
		glide = 0.0


## The haze takes the tint of the chapter at the screen's middle, blending over 200 map pixels
## round each chapter's line
func _tint_haze() -> void:
	if haze_y == scroll.scroll_vertical or haze_stops.is_empty():
		return
	haze_y = scroll.scroll_vertical
	var middle := (haze_y + size.y / 2.0) / scale_k()
	var tint: Color = haze_stops[0][1]
	for n in range(1, haze_stops.size()):
		tint = tint.lerp(haze_stops[n][1], clampf((haze_stops[n][0] + 100.0 - middle) / 200.0, 0.0, 1.0))
	haze.modulate = tint


## A tap within a finger's reach of a stone opens the nearest stone's card
func _tap(at: Vector2) -> void:
	var best := 0
	var near := REACH * scale_k()
	for n in range(1, COUNT + 1):
		var d := stone_at(n).distance_to(at)
		if d < near:
			near = d
			best = n
	if best > 0:
		open_card(best)


## The card for a stone: its number, its name, the crown line and Play. A locked stone has none.
func open_card(level: int) -> void:
	var s: Dictionary = stones[level - 1]
	if s.state == "locked":
		card.visible = false
		return
	card_level = level
	card_title.text = "Level %d" % level
	var lines := []
	if s.name != "":
		lines.append(s.name)
	elif s.boss != "":
		lines.append(s.boss)
	lines.append(s.line)
	card_body.text = "\n".join(lines)
	card_play.text = climb_words if s.state == "current" else "Play"
	# It pops in from a little smaller, easing out
	var was_open := card.visible and card.modulate.a > 0.99
	if card.has_meta("pop") and card.get_meta("pop").is_valid():
		card.get_meta("pop").kill()
	card.visible = true
	if was_open:
		return
	card.pivot_offset = card.size / 2
	card.modulate.a = 0.0
	card.scale = Vector2.ONE * 0.94
	var pop := create_tween().set_parallel()
	pop.tween_property(card, "modulate:a", 1.0, CARD_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_property(card, "scale", Vector2.ONE, CARD_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	card.set_meta("pop", pop)


## Close on a stone's card: it fades in CARD_TIME
func close_card() -> void:
	if not card.visible:
		return
	if card.has_meta("pop") and card.get_meta("pop").is_valid():
		card.get_meta("pop").kill()
	var pop := create_tween()
	pop.tween_property(card, "modulate:a", 0.0, CARD_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	pop.tween_callback(func():
		card.visible = false
		card.modulate.a = 1.0
		card.scale = Vector2.ONE)
	card.set_meta("pop", pop)


func _draw_land() -> void:
	var w := land.size.x
	var tall: float = w * screens[0].get_height() / screens[0].get_width()
	# map-4, the castle, at the top, down to map-1, the village
	for k in screens.size():
		land.draw_texture_rect(screens[k], Rect2(0, (screens.size() - 1 - k) * tall, w, tall), false)
	for n in range(1, COUNT + 1):
		_draw_stone(n)


## A marker from markers/ with its anchor on `at`, `grow` times its size round the anchor
func _draw_marker(id: String, at: Vector2, grow := 1.0, alpha := 1.0, on: CanvasItem = null) -> void:
	var k := scale_k() * grow
	var picture: Texture2D = markers[id]
	(on if on != null else land).draw_texture_rect(picture, Rect2(at - anchors[id] * k, picture.get_size() * k), false, Color(1, 1, 1, alpha))


## A beaten or crowned stone's mark: its marker and where it goes
func _mark_of(n: int) -> Array:
	var s: Dictionary = stones[n - 1] if n - 1 < stones.size() else { "state": "locked" }
	var mark := "crown" if s.state == "crowned" else ("crown-empty" if s.state == "beaten" else "")
	return [mark, stone_at(n) - Vector2(0, (11 if kinds[n - 1] == "boss" else 10) * scale_k())]


func _draw_stamp() -> void:
	if stamp_level < 1:
		return
	var mark := _mark_of(stamp_level)
	if mark[0] != "":
		_draw_marker(mark[0], mark[1], stamp_scale, stamp_alpha, stamp_mark)


func _draw_stone(n: int) -> void:
	var s: Dictionary = stones[n - 1] if n - 1 < stones.size() else { "state": "locked", "name": "", "boss": "" }
	var at := stone_at(n)
	var k := scale_k()
	var locked: bool = s.state == "locked"
	var kind: String = kinds[n - 1]
	var id := "stone"
	if kind == "boss" or kind == "named":
		id = "stone-" + kind
		# The climb's stone gets the next stone's gold edge under its flag or pennant
		if s.state == "current":
			_draw_marker("stone-next", at)
	elif s.state == "current":
		id = "stone-next"
	_draw_marker(id + ("-locked" if locked else ""), at)
	if kind == "boss" and s.state in ["beaten", "crowned"]:
		_draw_badge(n, at)
	# 1 point a font pixel, on the 30 x 19 stone. A digit stands half the font size tall.
	var words := str(n)
	var fs := int(round(UiKit.SMALL * k))
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	land.draw_string(font, (at + Vector2(-wide / 2, fs * UiKit.CAP / 2)).round(), words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
		NUMBER_LOCKED if locked else NUMBER)
	# A crown above the stone, its bottom middle 10 map pixels above the stone's middle, 11 on a
	# boss stone: gold when won, empty when beaten without it
	var mark := "crown" if s.state == "crowned" else ("crown-empty" if s.state == "beaten" else "")
	if mark != "":
		# While it stamps in, stamp_mark draws it instead
		if n != stamp_level:
			_draw_marker(mark, at - Vector2(0, (11 if kind == "boss" else 10) * k))
	# A named level's name is on its card, not on the land: written beside the stones, the
	# names covered the art and the hero, 2026-10-29. Its blue pennant marks it.


## A beaten story boss's badge on his flag: art's markers/badge-LEVEL.png once it is drawn,
## until then his head in gold on a gold-edged square over the flag's cloth
func _draw_badge(n: int, at: Vector2) -> void:
	var id := "badge-%d" % n
	if markers.has(id):
		_draw_marker(id, at)
		return
	var head: Texture2D = heads.get(n)
	if head == null:
		return
	var k := scale_k()
	# The flag's cloth is 3 to 9 map pixels right of the pole, 16 to 19 above the stone's middle
	var spot := Rect2(at + Vector2(-2, -24) * k, Vector2(11, 11) * k)
	land.draw_rect(spot.grow(k), INK)
	land.draw_rect(spot, GOLD)
	land.draw_texture_rect(head, spot.grow(-k), false, Color(1.0, 0.85, 0.35))
