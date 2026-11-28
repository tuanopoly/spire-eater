## Checks that a tap on a full-screen layer stays on that layer. The presses and releases go
## through the viewport, as a touch's emulated mouse does, with a room under the finger. The
## game opens on the real title screen, which every test option skips. Added 2026-10-30 after
## the polish QA found a tap on the title also playing the room behind it.
##
##   godot --headless --path godot --script tools/check_taps.gd
##
## Prints one line per check and "all passed", or the failures, and exits 1 on a failure.
extends SceneTree

const MAIN := "res://scripts/main.gd"

var failures := 0
var game: Node


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# A headless window is not phone shaped until told
	root.size = Vector2i(390, 844)
	await process_frame
	await _check_title_returning()
	await _check_title_new_player()
	await _check_layers()
	await _check_egg_layer()
	await _check_story_pages()
	await _check_sliders()
	await _check_map_back()
	await _check_advice_room()
	await _check_view_stays()
	await _check_level_opening_taps()
	await _check_press_aim()
	await _check_no_tap_carried()
	await _check_map_fade()
	await _check_crack_words()
	await _check_fake_ad()
	print("all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


## A new game with no test option that skips the title. `hero` empty is a new player.
func _open(level: int, hero := "boy", settle := 1.4) -> void:
	if is_instance_valid(game):
		game.free()
	var script := GDScript.new()
	script.source_code = """extends "%s"
var hero_arg := ""
var level := 1
func _read_args() -> void:
	args = { "nosave": "", "mute": "", "level": str(level) }
	if hero_arg != "":
		args["hero"] = hero_arg
""" % MAIN
	script.reload()
	game = script.new()
	game.level = level
	game.hero_arg = hero
	root.add_child(game)
	await _pause(settle)


func _send(at: Vector2, pressed: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = pressed
	button.position = at
	button.global_position = at
	root.push_input(button, true)


## A finger's tap: it arrives, presses, stays down a few frames, and lets go
func _tap(at: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = at
	move.global_position = at
	root.push_input(move, true)
	await process_frame
	_send(at, true)
	for i in 4:
		await process_frame
	_send(at, false)
	await process_frame


## The middle of a room on screen. A tower's floor 0 is its lowest.
func _room_at(t: int, f: int) -> Vector2:
	var rect: Rect2 = game.rooms[t][f].rect
	var middle := rect.get_center()
	return game.camera.unproject_position(Vector3(middle.x, middle.y, 0.0))


## What a tap that reached the world would change
func _playing() -> Array:
	return [game.state.power, game.hearts, game.state.cleared.duplicate(true), game.moving]


## Level 1's first tower has a room that kills the hero and a room he beats
func _rooms_of_first_tower() -> Dictionary:
	var out := {}
	var floors: Array = game.state.level.towers[0]
	for f in floors.size():
		var cell: Dictionary = Rules.options_of(floors[f])[0]
		out["deadly" if Rules.apply_cell(game.state.power, cell, 0) < 0 else "weak"] = f
	return out


func _check_title_returning() -> void:
	# Level 1 goes on to the intro, level 2 straight into the level
	for level in [1, 2]:
		for kind in ["deadly", "weak"]:
			await _open(level)
			var what := "level %d, %s room" % [level, kind]
			_expect(is_instance_valid(game.title_layer), "title: the game opens on the title, %s" % what)
			var at := _room_at(0, _rooms_of_first_tower()[kind])
			var before := _playing()
			await _tap(at)
			await _pause(1.0)
			_expect(not is_instance_valid(game.title_layer), "title: the tap closes it, %s" % what)
			_expect(_playing() == before, "title: the room under the tap is not played, %s" % what)
			_expect(game.press_pos == null, "title: no press is left for the world, %s" % what)
	# The same tap with the title gone does play the room, so the checks above can fail
	var at := _room_at(0, _rooms_of_first_tower().weak)
	var before := _playing()
	await _tap(at)
	await _pause(1.0)
	_expect(_playing() != before, "title: with the title gone, a tap on a room plays it")


## A new player's first taps: title, hero picker, the intro's pages. Nothing plays until the
## level shows.
func _check_title_new_player() -> void:
	await _open(1, "")
	var rooms := _rooms_of_first_tower()
	var at := _room_at(0, rooms.deadly)
	var before := _playing()
	await _tap(at)
	await _pause(0.5)
	_expect(game.hero_picker.visible, "new player: the tap on the title opens the hero picker")
	_expect(_playing() == before, "new player: the room under that tap is not played")
	var heroes: Array = game.hero_picker.find_children("*", "Button", true, false)
	var beside := Vector2.ZERO
	for tower_rooms in game.rooms:
		for room in tower_rooms:
			var spot := _room_at(room.t, room.f)
			if not heroes.any(func(b): return b.get_global_rect().has_point(spot)):
				beside = spot
	await _tap(beside)
	await _pause(0.3)
	_expect(beside != Vector2.ZERO and game.hero_picker.visible and _playing() == before, "new player: a tap on a room beside the heroes stays on the picker")
	await _tap(heroes[0].get_global_rect().get_center())
	await _pause(0.5)
	_expect(not game.hero_picker.visible and is_instance_valid(game.story_player), "new player: picking a hero opens the intro")
	_expect(_playing() == before, "new player: the pick plays nothing")
	var left := 100
	while is_instance_valid(game.story_player) and left > 0:
		await _tap(at)
		await _pause(0.1)
		left -= 1
	await _pause(0.5)
	_expect(not is_instance_valid(game.story_player), "new player: taps at the room's place turn the pages to the end")
	_expect(_playing() == before, "new player: none of the page taps plays the room")


## Every sheet and card a tap can land on, with a room behind it
func _check_layers() -> void:
	await _open(1)
	game._close_title()
	await _pause(0.3)
	var at := _room_at(0, _rooms_of_first_tower().weak)
	var before := _playing()
	var sheets := {
		"Settings": game.settings_sheet,
		"Credits": game.credits_sheet,
		"Privacy": game.privacy_sheet,
		"Licences": game.licences_sheet,
		"Looks": game.looks_sheet,
		"the hero picker": game.hero_picker,
	}
	for key in sheets:
		sheets[key].visible = true
		await _pause(0.2)
		await _tap(at)
		await _pause(0.1)
		_expect(_playing() == before, "layers: a tap on %s leaves the room" % key)
		sheets[key].visible = false
		await _pause(0.1)
	game._show_card("Test", "A card over the game.", "Go", func(): pass)
	await _pause(0.5)
	await _tap(at)
	await _pause(0.1)
	_expect(_playing() == before, "layers: a tap on a card's sheet leaves the room")
	game.card.visible = false
	await _pause(0.1)
	await game._open_map()
	await _pause(0.5)
	await _tap(at)
	await _pause(0.5)
	_expect(_playing() == before, "layers: a tap on the map leaves the room")
	game._close_map()
	await _pause(1.0)


func _check_egg_layer() -> void:
	await _open(1)
	game._close_title()
	await _pause(0.3)
	game.egg = game.EGG_CRACKS
	var at := _room_at(0, _rooms_of_first_tower().weak)
	var power: int = game.state.power
	var cleared: Array = game.state.cleared.duplicate(true)
	var hearts: int = game.hearts
	var opening: Callable = game._open_egg
	opening.call()
	await _pause(0.3)
	for i in 12:
		await _tap(at)
		await _pause(0.15)
	_expect(game.state.power == power and game.state.cleared == cleared and game.hearts == hearts, "egg: taps through the opening leave the room")
	while game.busy:
		await process_frame
	await _pause(0.1)
	_expect(game.press_pos == null, "egg: no press is left for the world at its end")


func _check_story_pages() -> void:
	await _open(1)
	game._close_title()
	await _pause(0.3)
	if is_instance_valid(game.story_player):
		game.story_player.skip()
		await _pause(0.3)
	var at := _room_at(0, _rooms_of_first_tower().deadly)
	var before := _playing()
	game._story("intro", true)
	await _pause(0.3)
	var left := 100
	while is_instance_valid(game.story_player) and left > 0:
		await _tap(at)
		await _pause(0.1)
		left -= 1
	await _pause(0.3)
	_expect(not is_instance_valid(game.story_player) and _playing() == before, "story: the last page's tap does not reach the room")
	_expect(game.press_pos == null, "story: no press is left for the world")


## A finger's drag in steps, as a phone sends it
func _drag(from: Vector2, to: Vector2) -> void:
	var move := InputEventMouseMotion.new()
	move.position = from
	move.global_position = from
	root.push_input(move, true)
	await process_frame
	_send(from, true)
	await process_frame
	for i in range(1, 9):
		var step := InputEventMouseMotion.new()
		step.position = from.lerp(to, i / 8.0)
		step.global_position = step.position
		root.push_input(step, true)
		await process_frame
	_send(to, false)
	await process_frame


## Polish QA minor 7: a drag up or down that starts on a slider moves the list and leaves the
## volume alone. A drag sideways, or a tap, still sets it.
func _check_sliders() -> void:
	await _open(2)
	game._close_title()
	root.size = Vector2i(320, 568)
	game.settings_sheet.visible = true
	await _pause(0.4)
	var slider: HSlider = game.settings_sheet.find_children("*", "HSlider", true, false)[1]
	var scroll: ScrollContainer = game.settings_sheet.find_children("*", "ScrollContainer", true, false)[0]
	scroll.ensure_control_visible(slider)
	await _pause(0.1)
	slider.value = 0.5
	var was: int = scroll.scroll_vertical
	var middle := slider.get_global_rect().get_center()
	await _drag(middle + Vector2(40, 0), middle + Vector2(40, 40))
	_expect(slider.value == 0.5, "sliders: a drag down on one leaves its value, %.1f" % slider.value)
	_expect(scroll.scroll_vertical != was, "sliders: the drag moves the list instead, %d to %d" % [was, scroll.scroll_vertical])
	await _pause(0.6)
	# The drag's glide sets the list's place each frame, which would undo this: at 90 frames a
	# second and over it could still run here
	for helper in scroll.get_children(true):
		if helper is FingerScroll:
			helper.glide = 0.0
	scroll.ensure_control_visible(slider)
	await _pause(0.1)
	middle = slider.get_global_rect().get_center()
	await _drag(middle + Vector2(-20, 0), middle + Vector2(50, 0))
	_expect(slider.value > 0.5, "sliders: a drag sideways sets the value, %.1f" % slider.value)
	await _tap(middle + Vector2(-slider.size.x / 2.0 + 2.0, 0))
	_expect(slider.value == 0.0, "sliders: a tap sets the value, %.1f" % slider.value)
	game.settings_sheet.visible = false
	root.size = Vector2i(390, 844)
	await _pause(0.2)


## Polish QA minor 6: Back on the map's top bar closes a stone's card first, as the phone's does
func _check_map_back() -> void:
	await _open(5)
	game._close_title()
	await _pause(0.2)
	await game._open_map()
	await _pause(0.5)
	game.climb_map.open_card(2)
	await _pause(0.3)
	var back: Button = null
	for b: Button in game.climb_map.find_children("*", "Button", true, false):
		if b.text == "Back":
			back = b
	back.pressed.emit()
	await _pause(0.4)
	_expect(game._map_open() and not game.climb_map.card.visible, "map: Back closes the card and leaves the map")
	back.pressed.emit()
	await _pause(1.0)
	_expect(not game._map_open(), "map: a second Back closes the map")


## Polish QA minor 1: on a short phone the advice stays clear of the top room's number
func _check_advice_room() -> void:
	root.size = Vector2i(320, 568)
	await _open(6)
	game._close_title()
	await _pause(0.3)
	game._say("A ÷2 room halves your power. Take it while you are small, so you lose less.")
	while game.busy:
		await process_frame
	await _pause(1.5)
	var tip: Rect2 = game.hint_panel.get_global_rect()
	var top := 0.0
	for tower_rooms in game.rooms:
		if tower_rooms.is_empty() or absf(game.camera.unproject_position(Vector3(tower_rooms[0].rect.get_center().x, 0, 0)).x - 195.0) > 195.0:
			continue
		for room in tower_rooms:
			var edge := Vector3(room.rect.get_center().x, room.rect.end.y, 0.0)
			top = minf(top, game.camera.unproject_position(edge).y) if top != 0.0 else game.camera.unproject_position(edge).y
	_expect(top >= tip.end.y - 1.0, "advice: the highest room on screen starts at %.0f, under the advice's end at %.0f" % [top, tip.end.y])
	var held: Vector3 = game.cam_target
	game._hide_tip()
	await _pause(1.5)
	_expect(game.cam_target == held, "advice: the view stays where it is when the advice goes")
	root.size = Vector2i(390, 844)
	await _pause(0.2)


## An open room in the first tower that the hero survives
func _safe_room() -> int:
	var floors: Array = game.state.level.towers[0]
	for f in floors.size():
		if Rules.is_open(game.state, 0, f) and Rules.apply_cell(game.state.power, Rules.options_of(floors[f])[0], 0) >= 0:
			return f
	return 0


func _move_ended() -> void:
	while game.busy and not game.card.visible:
		await process_frame


## The screen places of every room now
func _room_places() -> Array:
	var out := []
	for tower_rooms in game.rooms:
		for room in tower_rooms:
			out.append(_room_at(room.t, room.f))
	return out


## The most any room has moved from `from`, in layout units
func _moved(from: Array) -> float:
	var now := _room_places()
	var most := 0.0
	for i in now.size():
		most = maxf(most, now[i].distance_to(from[i]))
	return most


## Polish QA re-check, major 2: at every phone size no room moves from the first frame under the
## title, through the title's tap and the advice, and the top room starts clear of the advice.
## Level 6 has the longest line of the first levels, and level 7 has only the swipe tip.
func _check_view_stays() -> void:
	for screen in [Vector2i(320, 568), Vector2i(360, 640), Vector2i(375, 667), Vector2i(390, 844)]:
		root.size = screen
		for level in [6, 7]:
			var what := "level %d at %d x %d" % [level, screen.x, screen.y]
			await _open(level, "boy", 0.0)
			await process_frame
			var seen := _room_places()
			var most := 0.0
			for i in 30:
				await process_frame
				most = maxf(most, _moved(seen))
			await _tap(Vector2(195, 400))
			_expect(not is_instance_valid(game.title_layer), "view: the tap closes the title, %s" % what)
			var clock := 0.0
			while clock < 2.5:
				await process_frame
				clock += game.get_process_delta_time()
				most = maxf(most, _moved(seen))
			_expect(most < 0.5, "view: no room moves from the title on, %s, %.1f" % [what, most])
			var measured: float = game._advice_height(game._opening_line())
			_expect(absf(measured - game.hint_panel.size.y) < 0.5, "view: the box stands as tall as worked out, %s, %.1f and %.1f" % [what, measured, game.hint_panel.size.y])
			var top: float = INF
			for tower_rooms in game.rooms:
				for room in tower_rooms:
					var edge := Vector3(room.rect.get_center().x, room.rect.end.y, 0.0)
					var spot: Vector2 = game.camera.unproject_position(edge)
					if spot.x >= 0.0 and spot.x <= 390.0:
						top = minf(top, spot.y)
			_expect(top >= game.hint_panel.get_global_rect().end.y - 1.0, "view: the top room clears the advice, %s, %.0f and %.0f" % [what, top, game.hint_panel.get_global_rect().end.y])
			var held: Vector3 = game.cam_target
			game._hide_tip()
			game._frame_view()
			_expect(game.cam_target == held, "view: the advice going leaves the view until a move, %s" % what)
	root.size = Vector2i(390, 844)
	# A new level opens in place as well, with the map gone or never shown
	await _open(6)
	game._close_title()
	await _pause(0.2)
	game.level_number = 7
	game.load_level()
	# This resumes before the game's own _process, which places the camera
	await process_frame
	await process_frame
	var seen := _room_places()
	var most := 0.0
	var clock := 0.0
	while clock < 2.5:
		await process_frame
		clock += game.get_process_delta_time()
		most = maxf(most, _moved(seen))
	_expect(most < 0.5, "view: no room moves as a new level opens, %.1f" % most)


## Polish QA re-check, major 1: a tap from the first frame of a new level plays the room under it
func _check_level_opening_taps() -> void:
	for screen in [Vector2i(320, 568), Vector2i(390, 844)]:
		root.size = screen
		await _open(2)
		game._close_title()
		await _pause(0.2)
		game.level_number = 7
		game.load_level()
		await process_frame
		await process_frame
		_expect(not game.busy, "opening: the game is not busy on a new level's first frame, %d wide" % screen.x)
		var f := _safe_room()
		await _tap(_room_at(0, f))
		await process_frame
		_expect(game.moving or game.state.cleared[0][f], "opening: a tap on a new level's first frame plays the room, %d wide" % screen.x)
		await _move_ended()
	root.size = Vector2i(390, 844)


## A press plays the room under the finger when it came down, with the view moving under it
func _check_press_aim() -> void:
	await _open(2)
	game._close_title()
	await _pause(0.2)
	var f := _safe_room()
	var at := _room_at(0, f)
	_send(at, true)
	await process_frame
	# The view jumps three rooms' height while the finger is down
	game.cam_now += Vector3(0, 9.0, 0)
	game.cam_target = game.cam_now
	await process_frame
	await process_frame
	var rect: Rect2 = game.rooms[0][f].rect
	var origin: Vector3 = game.camera.project_ray_origin(at)
	var other := not rect.has_point(Vector2(origin.x, origin.y))
	_send(at, false)
	await process_frame
	_expect(other and game.hero_at.get("f", -1) == f and game.hero_at.get("t", -1) == 0, "aim: the tap plays the room under the press, not under the release")
	await _move_ended()


## No press or kept tap crosses a level change, a card or a title
func _check_no_tap_carried() -> void:
	await _open(2)
	game._close_title()
	await _pause(0.2)
	var f := _safe_room()
	var at := _room_at(0, f)
	# Across a level change
	_send(at, true)
	await process_frame
	game.queued = { "t": 0, "f": f, "side": 0 }
	game.load_level()
	_expect(game.queued.is_empty() and game.press_pos == null, "carry: a level change forgets a kept tap and a press")
	var before := _playing()
	_send(at, false)
	await _pause(0.2)
	_expect(_playing() == before, "carry: a finger lifted after a level change plays nothing")
	# Across a card
	at = _room_at(0, f)
	_send(at, true)
	await process_frame
	game._show_card("Test", "A card over the game.", "Go", func(): pass)
	await process_frame
	before = _playing()
	_send(at, false)
	await _pause(0.2)
	_expect(_playing() == before, "carry: a finger lifted under a card plays nothing")
	game.card.visible = false
	game.press_pos = null
	# Across a title: its own press takes it down and leaves nothing for the world
	await _open(2)
	at = _room_at(0, f)
	before = _playing()
	await _tap(at)
	await _pause(0.2)
	_expect(_playing() == before and game.press_pos == null, "carry: a tap on the title leaves nothing to play")


## A room showing through the map's fade takes a tap, and the map keeps its tap at the fade's start
func _check_map_fade() -> void:
	await _open(2)
	game._close_title()
	await _pause(0.2)
	await game._open_map()
	await _pause(0.8)
	var f := _safe_room()
	var at := _room_at(0, f)
	var before := _playing()
	game.climb_map.hide_map()
	var from := Time.get_ticks_msec()
	_send(at, true)
	await process_frame
	_send(at, false)
	await process_frame
	# Under a heavy load the press may land after the fade's first 0.15 s, where it would play
	_expect(Time.get_ticks_msec() - from > 120 or _playing() == before, "fade: a tap as the map starts to fade stays on the map")
	while Time.get_ticks_msec() - from < 180:
		await process_frame
	await _tap(at)
	await process_frame
	_expect(game.moving or game.state.cleared[0][f], "fade: a tap on a room showing through the fade plays it")
	await _move_ended()
	await _pause(0.3)
	await game._open_map()
	await _pause(0.8)
	before = _playing()
	await _tap(at)
	await _pause(0.2)
	_expect(_playing() == before, "fade: the map takes taps again when it opens again")
	game.climb_map.hide_map()
	await _pause(0.5)


## Polish QA re-check, minor 5: words that were waiting for VICTORY! do not show over a new level
func _check_crack_words() -> void:
	root.size = Vector2i(320, 568)
	await _open(4)
	game._close_title()
	await _pause(0.2)
	game.reduce_motion = true
	game.state.won = true
	game.victory_up = true
	game.egg = game.EGG_CRACKS
	game.egg_crack_due = true
	game.crack_words = null
	game._play_crack(Time.get_ticks_msec())
	await _pause(0.9)
	game.level_number = 5
	game.load_level()
	game.victory_up = false
	await _pause(0.2)
	_expect(not is_instance_valid(game.crack_words), "egg words: none come after the next level opens")
	game.reduce_motion = false
	await _pause(1.2)
	root.size = Vector2i(390, 844)
	await _pause(0.2)


## Polish QA minor 9: a fake ad that closes early or fails is used up, so the card says so
func _check_fake_ad() -> void:
	for kind in ["close", "fail"]:
		var ads := Ads.new(kind)
		root.add_child(ads)
		_expect(ads.is_ready(), "fake ad %s: ready at first" % kind)
		var got := []
		ads.show_ad(func(result: String): got.append(result))
		_expect(not ads.is_ready() and got == ["closed" if kind == "close" else "failed"], "fake ad %s: gone after it plays" % kind)
		ads.free()
	await process_frame
