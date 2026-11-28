## Checks that the save always holds a whole game: closing the game at any moment and
## opening it again pays each chest once, spends each power-up once, and shows each story
## scene and the ending once. It plays the real game with --nosave and keeps every save it
## would have written, then opens a new game from each of them. Added 2026-10-03 after the
## QA check and Astra's second opinion found a Bomb paying a chest twice and Back playing a
## boss's scene early.
##
##   godot --headless --path godot --script tools/check_saves.gd
##
## Prints one line per check and "all passed", or the failures, and exits 1 on a failure.
extends SceneTree

const MAIN := "res://scripts/main.gd"

var failures := 0
var game: Node


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await _check_blast("bomb", 12)
	await _check_blast("shockwave", 12)
	await _check_chest_move()
	await _check_owed_scene()
	await _check_back_in_scene()
	await _check_ending()
	await _check_out_of_hearts()
	await _check_ad_card()
	await _check_ad_consent()
	await _check_egg()
	await _check_beginner_eggs()
	await _check_crack_waits()
	for version in ["1.0", "1.1"]:
		for case in OLD_SAVES:
			await _check_old_save(version, case)
	await _check_hostile_saves()
	await _check_crown_at_best()
	await _check_crown_missed()
	await _check_crown_bomb()
	await _check_crown_wave()
	await _check_crowns_kept()
	await _check_tap_ahead()
	await _check_tiers()
	await _check_named()
	await _check_story_beats()
	await _check_boss_bar()
	await _check_boss_entrance()
	await _check_boss_fight()
	await _check_arenas()
	await _check_map()
	await _check_replay_win()
	await _check_replay_hearts()
	await _check_rewards()
	await _check_looks_save()
	await _check_map_walk()
	await _check_map_walk_skip()
	await _check_art_hooks()
	await _check_unlock_art()
	await _check_looks_frame()
	await _check_warm_ui()
	await _check_one_banner()
	await _check_line_pace()
	await _check_fork_labels()
	await _check_map_drag()
	await _check_card_drag()
	await _check_settings_card()
	_check_shipping()
	print("all passed" if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failures += 1


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


## A new game, as if opened with `saved` on disk. Every save it makes lands in `game.saves`.
func _open(level: int, saved := {}) -> void:
	if is_instance_valid(game):
		game.free()
	var script := GDScript.new()
	script.source_code = """extends "%s"
var saves := []
var saved := {}
var level := 1
var banners := []
var said := []
func _boss_says(line: Array, boss: Sprite3D = null) -> void:
	said.append(line[1])
	super(line, boss)
func _banner(small_text: String, small_color: Color, big_text: String, hold: float, under_bar := false) -> void:
	banners.append(big_text)
	super(small_text, small_color, big_text, hold, under_bar)
func _read_args() -> void:
	args = { "nosave": "", "mute": "", "calm": "", "level": str(level), "hero": "boy" }
func _load_save() -> void:
	super()
	if not saved.is_empty():
		items = saved.items.duplicate()
		for key in saved.opened:
			opened_chests[_chest_key_from(key)] = true
		progress = saved.progress.duplicate(true)
		hearts = saved.hearts
		for key in saved.seen:
			story_seen[key] = true
		owed = saved.owed.duplicate()
		egg = saved.get("egg", 0)
		egg_opened = saved.get("egg_opened", 0)
		_commit(false)
func _save() -> void:
	saves.append(kept.duplicate(true))
""" % MAIN
	script.reload()
	game = script.new()
	game.saved = saved
	game.level = level
	root.add_child(game)
	await _pause(1.4)


## The open chest on `level` in the current game, or -1
func _chest_floor(t: int) -> int:
	var floors: Array = game.state.level.towers[t]
	for f in floors.size():
		if floors[f].kind == "chest":
			return f
	return -1


## Bomb and Shockwave on level 12, whose first tower ends in a Rewind chest. Every save
## during the blast must be the whole state before it or the whole state after it, and a
## game opened from each one and blasted again ends with the chest paid exactly once.
func _check_blast(id: String, level: int) -> void:
	await _open(level, {})
	game.items = { "hint": 0, "rewind": 0, "bomb": 1, "shockwave": 1 }
	game._commit()
	var before: Dictionary = game.kept.duplicate(true)
	var chest := _chest_floor(0)
	var key := "%d:0" % level
	_expect(chest >= 0 and not game.opened_chests.has(key), "%s: level %d has a closed chest in tower 1" % [id, level])
	game.saves.clear()
	await game.call("_use_" + id)
	var during: Array = game.saves.duplicate()
	var after: Dictionary = game.kept.duplicate(true)
	_expect(int(after.items[id]) == 0 and int(after.items.rewind) == 1 and after.opened.has(key),
		"%s: after it, the %s is spent and the chest paid one Rewind" % [id, id])
	for saved in [before] + during:
		var whole_before: bool = int(saved.items[id]) == 1 and int(saved.items.rewind) == 0 and not saved.opened.has(key)
		var whole_after: bool = int(saved.items[id]) == 0 and int(saved.items.rewind) == 1 and saved.opened.has(key)
		_expect(whole_before or whole_after, "%s: a save holds all of the blast or none: %s" % [id, JSON.stringify(saved.items)])
	# Reopen from the state before and blast again: one Rewind, never two
	await _open(level, before)
	await game.call("_use_" + id)
	_expect(int(game.kept.items.rewind) == 1 and int(game.kept.items[id]) == 0,
		"%s: reopened before the blast and blasted again, the chest pays once" % id)
	# The half save the old game wrote mid-blast: chest paid, board and power-up as before.
	# Blasting again from it must not pay the chest a second time.
	var half: Dictionary = before.duplicate(true)
	half.opened = [key]
	half.items.rewind = 1
	await _open(level, half)
	await game.call("_use_" + id)
	_expect(int(game.kept.items.rewind) == 1, "%s: from the old half save, blasting again pays nothing more" % id)


## A move into the chest saves the Rewind with the room taken, at the end of the move.
func _check_chest_move() -> void:
	await _open(12, {})
	game.items = { "hint": 0, "rewind": 0, "bomb": 0, "shockwave": 0 }
	game._commit()
	game.saves.clear()
	while not game.state.won and not game.state.dead:
		var move: Dictionary = Rules.next_move(game.state)
		if move.is_empty():
			break
		await game.play(move.t, move.f, move.side)
	_expect(game.state.won and game.saves.size() > 2, "move: the Hint's moves win level 12")
	var chest := _chest_floor(0)
	for saved in game.saves:
		var won: bool = int(saved.progress.level) == 13
		var taken: bool = won or saved.progress.now.cleared[0][chest]
		var paid: bool = saved.opened.has("12:0")
		_expect(paid == taken and paid == (int(saved.items.rewind) == 1),
			"move: a save has the chest's Rewind if and only if the chest's room is taken")


## A win before a scene saves it as owed. A game closed on the Level clear card plays it on
## the next start, once, and Settings > Story then lists it.
func _check_owed_scene() -> void:
	await _open(24, {})
	Rules.shockwave(game.state)
	game._record_win()
	var won: Dictionary = game.kept.duplicate(true)
	_expect(won.owed == ["24"] and int(won.progress.level) == 25, "scene: the win on 24 saves level 25 and scene 24 owed")
	await _open(25, won)
	game._close_title()
	await _pause(0.2)
	_expect(is_instance_valid(game.story_player) and str(game.story_player.scene.panels[0].id).begins_with("24"),
		"scene: reopened on 25, scene 24 plays after the title")
	game._go_back()
	await _pause(0.6)
	_expect(not is_instance_valid(game.story_player), "scene: Back skips it")
	_expect(game.kept.owed.is_empty() and game.kept.seen.has("24"), "scene: once played it is seen and no longer owed")
	var seen: Dictionary = game.kept.duplicate(true)
	await _open(25, seen)
	game._close_title()
	await _pause(0.2)
	_expect(not is_instance_valid(game.story_player), "scene: the next start does not play it again")


## Back while scene 24 plays after Next level ends that scene. It must not press the card
## again and start scene 25, the Troll Chief's defeat, before his fight.
func _check_back_in_scene() -> void:
	await _open(24, {})
	Rules.shockwave(game.state)
	game._record_win()
	game._show_card("Level clear!", "test", "Next level", game._next_level)
	game.card_button.pressed.emit()
	await _pause(0.2)
	_expect(not game.card.visible, "back: Next level puts the card away before the scene")
	var scenes := game.get_children().filter(func(c): return c is StoryPlayer)
	_expect(scenes.size() == 1, "back: one scene plays")
	game._go_back()
	game._go_back()
	await _pause(0.6)
	scenes = game.get_children().filter(func(c): return c is StoryPlayer)
	_expect(scenes.is_empty(), "back: two Backs end the scene and start no other")
	_expect(not game.kept.seen.has("25") and game.level_number == 25, "back: scene 25 stays unseen, level 25 is next")


## After level 100, closing the game in its scene or on the ending shows them on the next
## start, and Climb again goes on to level 1 with nothing owed.
func _check_ending() -> void:
	await _open(100, {})
	Rules.shockwave(game.state)
	# Twice, as a Shockwave's win does
	game._record_win()
	game._record_win()
	var won: Dictionary = game.kept.duplicate(true)
	_expect(won.owed == ["100", "ending"] and int(won.progress.level) == 1, "ending: the win on 100 saves level 1, scene 100 and the ending owed")
	await _open(1, won)
	game._close_title()
	await _pause(0.2)
	_expect(is_instance_valid(game.story_player), "ending: reopened, scene 100 plays")
	game._go_back()
	await _pause(0.6)
	_expect(game.card.visible and game.kept.owed == ["ending"], "ending: then the ending shows, still owed")
	var mid: Dictionary = game.kept.duplicate(true)
	await _open(1, mid)
	game._close_title()
	await _pause(0.2)
	_expect(game.card.visible and not is_instance_valid(game.story_player), "ending: closed on it, the next start shows the ending alone")
	game.card_button.pressed.emit()
	await _pause(0.2)
	_expect(game.kept.owed.is_empty() and game.level_number == 1, "ending: Climb again leaves nothing owed, on level 1")


## Out of hearts, the hearts stay at nothing in the save until the player picks, so closing
## the game on the card brings it back. Back to the level before gives one heart; the ad
## gives three on the same level.
func _check_out_of_hearts() -> void:
	await _open(2, {})
	game.hearts = 1
	game.egg = 2
	game._commit()
	await game.play(0, 0, 0)
	await _pause(3.0)
	_expect(game.card.visible and game.card_title.text == "Out of hearts" and int(game.kept.hearts) == 0,
		"hearts: the last heart lost shows Out of hearts and saves no hearts")
	var empty: Dictionary = game.kept.duplicate(true)
	await _open(2, empty)
	game._close_title()
	await _pause(2.0)
	_expect(game.card.visible and game.card_title.text == "Out of hearts", "hearts: reopened, the card comes back")
	game.card_button.pressed.emit()
	await _pause(1.0)
	_expect(game.level_number == 2 and game.hearts == 3 and int(game.kept.hearts) == 3 and game.kept.progress.get("refilled", false),
		"hearts: Get 3 hearts gives three hearts on level 2 at once")
	_expect(game.egg == 0, "hearts: the free refill, with no ad, starts the egg over")
	game._record_win()
	_expect(game.egg == 1, "hearts: a win after the free refill cracks the egg")


## With an ad ready (faked here, as on an iPhone with signal), the card offers the ad for
## three hearts on the same level, or one heart a level back; on level 1, one heart there.
## An ad closed early brings the card back.
func _check_ad_card() -> void:
	await _lose_last_heart(3)
	_expect(game.card.visible and game.card_button.text == "Watch ad" and game.card_cancel.text == "Back to level 2",
		"ad: out of hearts on level 3 offers Watch ad or Back to level 2")
	game.card_cancel.pressed.emit()
	await _pause(1.0)
	_expect(game.level_number == 2 and game.hearts == 1 and int(game.kept.hearts) == 1 and int(game.kept.progress.level) == 2,
		"ad: Back to level 2 opens level 2 with one heart, saved")
	_expect(int(game.kept.egg) == 0, "ad: the step back starts the egg over")
	await _lose_last_heart(3)
	game.card_button.pressed.emit()
	await _pause(3.0)
	_expect(game.level_number == 3 and game.hearts == 3 and game.kept.progress.get("refilled", false),
		"ad: a watched ad gives three hearts on level 3, as a refill")
	_expect(int(game.kept.egg) == 2, "ad: a watched ad keeps the egg's cracks")
	await _lose_last_heart(3)
	game.ads._fake = "close"
	game.card_button.pressed.emit()
	await _pause(1.0)
	_expect(game.card.visible and game.card_title.text == "Out of hearts" and game.hearts == 0 and game.card_body.text.begins_with("The ad closed early."),
		"ad: an ad closed early brings the card back with no hearts, saying so")
	game.ads._fake = "none"
	game._out_of_hearts()
	_expect(game.card_button.text == "Back to level 2" and game.card_cancel.text == "Look for an ad" and game.card_body.text.begins_with("The ad closed early"),
		"ad: closed early with no new ad ready, only the step back shows, not free hearts")
	game.ad_closed_early = false
	game.ads._fake = "ready"
	game.ads._fake_used = false
	game.card_cancel.pressed.emit()
	await _pause(0.5)
	_expect(game.card.visible and game.card_button.text == "Watch ad", "ad: Look for an ad shows Watch ad once an ad is ready")
	game.ads._fake = "none"
	game._out_of_hearts()
	_expect(game.card_body.text.begins_with("No ad is ready") and game.card_button.text == "Back to level 2",
		"ad: an iPhone with no ad ready (offline) gets only the step back, not free hearts")
	game.card_button.pressed.emit()
	await _pause(1.0)
	_expect(game.level_number == 2 and game.hearts == 1 and not game.ad_closed_early, "ad: that step back gives one heart on level 2")
	game.ads._fake = "ready"
	await _lose_last_heart(1)
	_expect(game.card.visible and game.card_cancel.text == "Try again", "ad: on level 1 the free choice is Try again")
	game.card_cancel.pressed.emit()
	await _pause(1.0)
	_expect(game.level_number == 1 and game.hearts == 1, "ad: Try again stays on level 1 with one heart")


func _lose_last_heart(level: int) -> void:
	await _open(level, {})
	game.ads._fake = "ready"
	game.egg = 2
	game.hearts = 1
	game._commit()
	await game.play(0, 0, 0)
	await _pause(3.0)


## Every level won cracks the egg once, a lost heart leaves it as it is, and opening it saves
## the prize and the empty egg together. Running out of hearts is in the hearts and ad checks.
func _check_egg() -> void:
	await _open(3, {})
	for n in [3, 4]:
		game.level_number = n
		game.progress = { "level": n }
		game.hearts = game.HEARTS
		game._record_win()
	_expect(int(game.kept.egg) == 2, "egg: two clean wins crack it twice")
	game._lose_heart()
	_expect(int(game.kept.egg) == 2, "egg: a lost heart leaves it as it is")
	game.egg = 0
	for n in [5, 6, 7]:
		game.level_number = n
		game.progress = { "level": n }
		game.hearts = 1 if n == 6 else game.HEARTS
		game._record_win()
		game._record_win()
	_expect(int(game.kept.egg) == 3, "egg: three wins make it ready, one of them with a lost heart, and a second record of a win does not count")
	game._lose_heart()
	_expect(int(game.kept.egg) == 3, "egg: a ready egg stays ready after a lost heart")
	var before: int = game.items.values().reduce(func(a, b): return a + b)
	game.saves.clear()
	await game._open_egg()
	var saved: Dictionary = game.saves[0]
	var after: int = saved.items.values().reduce(func(a, b): return a + b)
	_expect(int(saved.egg) == 0 and after - before >= 1 and after - before <= 3, "egg: opening it saves one to three more power-ups and an empty egg at once")
	_expect(int(saved.egg_opened) == 1, "egg: the same save counts the egg as opened, 1")


## design/egg-opening-v1.md: the first three eggs hold 2, 1 and 3 prizes, then the odds. Each
## opening adds 1 to egg/opened in the save that holds its prizes, and only that save.
func _check_beginner_eggs() -> void:
	await _open(3, {})
	var counts := []
	var opened := []
	var saves := []
	for i in 4:
		game.egg = game.EGG_CRACKS
		var before: int = game.items.values().reduce(func(a, b): return a + b)
		game.saves.clear()
		await game._open_egg()
		saves.append(game.saves.size())
		var saved: Dictionary = game.saves[0]
		counts.append(saved.items.values().reduce(func(a, b): return a + b) - before)
		opened.append(int(saved.egg_opened))
	_expect(counts.slice(0, 3) == [2, 1, 3] and counts[3] >= 1 and counts[3] <= 3, "egg: the first three eggs hold 2, 1 and 3 prizes, the fourth 1 to 3: %s" % [counts])
	_expect(opened == [1, 2, 3, 4] and saves == [1, 1, 1, 1], "egg: each opening counts once, in one save: %s" % [opened])


## The crack is saved with the win, and the top bar shows it 1.70 s into the win, after the
## fanfare. A tap on the egg meanwhile does nothing.
func _check_crack_waits() -> void:
	await _open(3, {})
	game._close_title()
	game.egg = 2
	game._show_egg()
	game.level_number = 3
	game.progress = { "level": 3 }
	game._record_win()
	var saved_ready: bool = int(game.kept.egg) == 3
	var shown_before: int = game._egg_shown()
	game.busy = false
	game.card.visible = false
	game._tap_egg()
	var opened_early: bool = game.egg_opened > 0
	game._play_crack(Time.get_ticks_msec())
	await _pause(0.5)
	var shown_mid: int = game._egg_shown()
	await _pause(1.2)
	_expect(saved_ready and shown_before == 2 and not opened_early and shown_mid == 3 and not game.egg_cracking and game.egg_picture.visible,
		"egg: the third crack is saved at once and shown by its crack, and the egg cannot open before it")



# ---------- save version 2 and crowns, 2026-10-29 ----------

## Real 1.0 and 1.1 saves, written by the old games' own code: tools/make_v1_saves.gd
const OLD_SAVES := ["new", "mid-33", "egg-ready", "no-hearts", "second-climb"]
const OLD_DIR := "user://check-saves/"
## Level 60's id in 1.0 and 1.1, JSON.stringify(level).hash() of its entry in the 1.1
## levels.json. It became "The silver mirror" in 2.0 with its layout kept.
const LEVEL_60_ID := 3576404445
## The highest level opened and the climbs finished that each one moves to
const OLD_CLIMB := { "new": [1, 0], "mid-33": [33, 0], "egg-ready": [40, 0], "no-hearts": [12, 0], "second-climb": [100, 1] }


## A game that loads and writes the save at `path`, with no test options, as a phone does.
## The file after each write lands in `game.files`.
func _open_file(path: String) -> void:
	if is_instance_valid(game):
		game.free()
	var script := GDScript.new()
	script.source_code = """extends "%s"
var files := []
var path := ""
func _read_args() -> void:
	args = {}
	save_path = path
func _save() -> void:
	super()
	files.append(FileAccess.get_file_as_string(save_path))
""" % MAIN
	script.reload()
	game = script.new()
	game.path = path
	root.add_child(game)
	await _pause(1.6)


## A value in a form that compares, with dictionary keys sorted
func _canon(value: Variant) -> String:
	return JSON.stringify(value, "", true)


## A 1.x save opens in 2.0 with everything in it: it is copied to settings-v1.cfg, written
## as version 2 at once with every version 1 key as it was, and the game opens where the
## player left it.
func _check_old_save(version: String, case: String) -> void:
	var what := "old save %s %s: " % [version, case]
	var dir := OLD_DIR + "%s-%s/" % [version, case]
	DirAccess.make_dir_recursive_absolute(dir)
	for name in ["settings.cfg", "settings.cfg.bak", "settings.cfg.tmp", "settings.cfg.bad", "settings-v1.cfg"]:
		if FileAccess.file_exists(dir + name):
			DirAccess.remove_absolute(dir + name)
	var original := FileAccess.get_file_as_string("res://tools/saves-v1/%s-%s.cfg" % [version, case])
	var file := FileAccess.open(dir + "settings.cfg", FileAccess.WRITE)
	file.store_string(original)
	file.close()
	await _open_file(dir + "settings.cfg")
	var old := ConfigFile.new()
	old.parse(original)
	var first := ConfigFile.new()
	_expect(game.files.size() > 0 and first.parse(game.files[0]) == OK, what + "it is written again as soon as it opens")
	_expect(FileAccess.get_file_as_string(dir + "settings-v1.cfg") == original, what + "a copy of it is kept as settings-v1.cfg")
	_expect(int(first.get_value("save", "version", 0)) == 2, what + "it is now version 2")
	var lost := []
	for section in old.get_sections():
		for key in old.get_section_keys(section):
			if section == "save" or (section == "chests" and key == "opened") or (section == "story" and key == "seen"):
				continue
			if not first.has_section_key(section, key) or _canon(first.get_value(section, key)) != _canon(old.get_value(section, key)):
				lost.append("%s/%s" % [section, key])
	_expect(lost.is_empty(), what + "every version 1 key carries over unchanged %s" % [lost])
	_expect(game.egg_opened == 0 and int(first.get_value("egg", "opened", -1)) == 0, what + "no eggs opened yet, so the beginner eggs come next")
	var chests: Array = old.get_value("chests", "opened", []).map(func(n): return "%d:0" % int(n))
	_expect(_canon(first.get_value("chests", "opened")) == _canon(chests), what + "opened chests %s become %s" % [old.get_value("chests", "opened"), chests])
	_expect(first.get_value("climb", "highest") == OLD_CLIMB[case][0] and first.get_value("climb", "finished") == OLD_CLIMB[case][1],
		what + "highest level %s and climbs finished %s" % OLD_CLIMB[case])
	# The 2.0 scenes after the levels already won are seen, so none is owed or forced on
	# the player; the scenes seen in 1.x stay seen
	var seen_before: Array = old.get_value("story", "seen", []).map(func(k): return str(k))
	var seen_now: Array = first.get_value("story", "seen", []).map(func(k): return str(k))
	var beats_now: Array = game.STORY_BEATS.filter(func(k): return seen_now.has(k))
	var beats_due: Array = game.STORY_BEATS.filter(func(k): return int(k) < OLD_CLIMB[case][0] or seen_before.has(k))
	_expect(seen_before.all(func(k): return seen_now.has(k)) and beats_now == beats_due and seen_now.size() == seen_before.size() + beats_due.size(),
		what + "1.x scenes %s stay seen, and the new scenes before level %d are seen too: %s" % [seen_before, OLD_CLIMB[case][0], beats_now])
	_expect(first.get_value("crowns", "levels") == [] and first.get_value("crowns", "mine") == {} and first.get_value("looks", "outfit") == "knight"
		and first.get_value("looks", "slash") == "blue" and first.get_value("looks", "announced") == [], what + "no crowns, the knight and the blue slash")
	match case:
		"new":
			_expect(game.level_number == 1 and game.hearts == 3, what + "opens on level 1 with 3 hearts")
		"mid-33":
			_expect(game.level_number == 33 and game.state.power == 33200 and game.state.cleared[0][0] and game.state.cleared[0][1]
				and is_instance_valid(game.hint_marker), what + "opens in level 33 with the two rooms taken, power 33200 and the Hint showing")
			_expect(game.hearts == 2 and game.egg == 1 and game.hero_kind == "girl" and not game.shake_on and game.label_style == "plates"
				and game.story_seen.has("25") and int(game.items.bomb) == 2, what + "hearts, egg, hero, settings, story and power-ups as they were")
			game.level_number = 12
			game.load_level()
			await _pause(0.2)
			_expect(game.state.cleared[0][_chest_floor(0)], what + "the chest opened on level 12 in 1.x stays open")
		"egg-ready":
			_expect(game.level_number == 40 and game.egg == game.EGG_CRACKS, what + "opens on level 40 with the egg ready")
		"no-hearts":
			_expect(game.level_number == 12 and game.hearts == 0 and game.card.visible and game.card_title.text == "Out of hearts",
				what + "opens on level 12 with no hearts and the out-of-hearts card")
		"second-climb":
			_expect(game.level_number == 3 and game.story_seen.has("100") and game.opened_chests.has("2:0") and not game.opened_chests.has("12:0"),
				what + "opens on level 3 of the second climb with this climb's chest open")
	# Opened again, it is version 2 already: no second move, and the copy stays the old save
	await _open_file(dir + "settings.cfg")
	_expect(FileAccess.get_file_as_string(dir + "settings-v1.cfg") == original and game.climb_highest == maxi(OLD_CLIMB[case][0], game.level_number)
		and game.player_id == old.get_value("player", "id"), what + "opened again as version 2, it keeps the climb and the copy")


## The level's best order, played as taps
func _play_best() -> void:
	for move in game.levels[game.level_number - 1].best_order:
		await game.play(int(move[0]), int(move[1]), int(move[2]))


func _play_hints() -> void:
	while not game.state.won and not game.state.dead:
		var move: Dictionary = Rules.next_move(game.state)
		if move.is_empty():
			break
		await game.play(move.t, move.f, move.side)


## A win at the best power with no Bomb or Wave earns the crown, shows it on the card and
## saves it. Won again, the crown shows again, no longer as new.
func _check_crown_at_best() -> void:
	await _open(1, {})
	await _play_best()
	await _pause(3.0)
	_expect(game.crowned.has(1) and int(game.crown_power["1"]) == 15 and game.kept.crowned == [1] and int(game.kept.crown_power["1"]) == 15,
		"crown: level 1 won at its best, 15, is crowned and saved")
	_expect(game.card.visible and game.card_body.text == "Power 15. Crown!" and game.card_crown.visible and game.last_win.first,
		"crown: the card says Power 15. Crown! with the crown, the first time: %s" % game.card_body.text.c_escape())
	game.level_number = 1
	game.load_level()
	await _pause(1.2)
	await _play_best()
	await _pause(3.0)
	_expect(game.card_crown.visible and not game.last_win.first and game.kept.crowned == [1], "crown: won again at the best, the crown shows, not as new")


## A win below the best keeps its power and says how far off it is, and the first such card
## explains the crown, once.
func _check_crown_missed() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var n := 0
	var power := 0
	for i in range(1, 30):
		var state := Rules.create_state(Rules.level_from_json(levels[i]))
		while not state.won and not state.dead:
			var move := Rules.next_move(state)
			Rules.enter(state, move.t, move.f, move.side)
		if state.power < int(levels[i].best) and not Rules.is_boss_level(i + 1):
			n = i + 1
			power = state.power
			break
	_expect(n > 0, "crown: the Hint's moves win level %d below its best" % n)
	await _open(n, {})
	await _play_hints()
	await _pause(3.0)
	var best := int(levels[n - 1].best)
	var digits := Rules.digits_for(power, [best])
	var line := "Power %s.\nBest is %s." % [Rules.format_hero(power, digits), Rules.format_power(best, digits)]
	_expect(game.card_body.text == line and not game.card_crown.visible, "crown: level %d won at %d shows %s" % [n, power, line.c_escape()])
	_expect(not game.crowned.has(n) and int(game.kept.crown_power[str(n)]) == power, "crown: no crown, and %d is kept as the level's highest" % power)
	_expect(game.card_note.text.begins_with(game.CROWN_TIP) and game.taught.has("crown"), "crown: the first Best is card explains the crown")
	game.level_number = n
	game.load_level()
	await _pause(1.2)
	await _play_hints()
	await _pause(3.0)
	_expect(not game.card_note.text.contains(game.CROWN_TIP), "crown: the next one does not explain it again")


## A Bomb in the try loses the crown, and its power is not kept. A Rewind gives the Bomb back
## and starts a new try that can still earn it.
func _check_crown_bomb() -> void:
	await _open(12, {})
	game.items = { "hint": 0, "rewind": 1, "bomb": 1, "shockwave": 0 }
	game._commit()
	await game._use_bomb()
	await _play_hints()
	await _pause(3.0)
	_expect(game.last_win.blasted and not game.crowned.has(12) and not game.crown_power.has("12")
		and game.card_body.text.ends_with("A crown needs a win\nwithout a Bomb or Wave."), "crown: a win with a Bomb gets no crown and keeps no power: %s" % game.card_body.text.c_escape())
	await _open(12, {})
	game.items = { "hint": 0, "rewind": 1, "bomb": 1, "shockwave": 0 }
	game._commit()
	await game._use_bomb()
	game._use_rewind()
	await _pause(0.3)
	_expect(int(game.items.bomb) == 1, "crown: Rewind gives the Bomb back")
	await _play_best()
	await _pause(3.0)
	_expect(game.crowned.has(12) and game.card_body.text.ends_with("Crown!"), "crown: after the Rewind, a win at the best is crowned")


## The Wave wins the level, which never earns the crown, though the win is recorded twice.
func _check_crown_wave() -> void:
	await _open(12, {})
	game.items = { "hint": 0, "rewind": 0, "bomb": 0, "shockwave": 1 }
	game._commit()
	await game._use_shockwave()
	await _pause(3.0)
	_expect(game.last_win.blasted and game.crowned.is_empty() and game.crown_power.is_empty() and game.kept.crowned.is_empty(),
		"crown: a Wave's win gets no crown and keeps no power")


## Version 2's keys come back from the save, damaged values fall back, an outfit not yet
## unlocked falls back to the knight, and a win on 100 counts one climb finished.
func _check_crowns_kept() -> void:
	var path := OLD_DIR + "v2/settings.cfg"
	DirAccess.make_dir_recursive_absolute(OLD_DIR + "v2")
	for name in ["settings.cfg", "settings.cfg.bak", "settings.cfg.tmp", "settings-v1.cfg"]:
		if FileAccess.file_exists(OLD_DIR + "v2/" + name):
			DirAccess.remove_absolute(OLD_DIR + "v2/" + name)
	var save := ConfigFile.new()
	save.parse(FileAccess.get_file_as_string("res://tools/saves-v1/1.1-new.cfg"))
	save.set_value("save", "version", 2)
	save.set_value("crowns", "levels", [0, 7, 101, "x", 9, 7])
	save.set_value("crowns", "mine", { "7": 900, "9": 1500, "x": 5, "200": 3 })
	save.set_value("climb", "highest", 42)
	save.set_value("climb", "finished", 2)
	save.set_value("looks", "outfit", "forest")
	save.set_value("looks", "slash", "gold")
	save.set_value("chests", "opened", ["45:1", "12:0", 8, "junk"])
	save.set_value("feel", "fast", true)
	save.save(path)
	await _open_file(path)
	_expect(game.crowned.keys() == [7, 9] and game.crown_power == { "7": 900, "9": 1500 }, "v2: crowns 7 and 9 come back, the damaged ones do not: %s %s" % [game.crowned.keys(), game.crown_power])
	_expect(game.climb_highest == 42 and game.climb_finished == 2 and game.fast_on, "v2: the climb and the Fast switch come back")
	_expect(game.outfit == "knight" and game.slash_colour == "blue", "v2: an outfit or slash that 2 crowns do not unlock falls back to the default")
	_expect(game.opened_chests.has("45:1") and game.opened_chests.has("12:0") and game.opened_chests.has("8:0") and game.opened_chests.size() == 3,
		"v2: chests by place come back, and an old number counts as its level's first chest")
	_expect(not FileAccess.file_exists(OLD_DIR + "v2/settings-v1.cfg"), "v2: a version 2 save makes no settings-v1.cfg")
	await _open(100, {})
	Rules.shockwave(game.state)
	game._record_win()
	game._record_win()
	_expect(game.climb_finished == 1 and game.kept.finished == 1 and game.kept.highest == 100, "v2: a win on 100, recorded twice, finishes one climb")


## Tap-ahead: a room tapped while a move plays is played when it ends, and a tap made
## during a move that kills the hero is dropped.
func _check_tap_ahead() -> void:
	await _open(33, {})
	var first: Dictionary = Rules.next_move(game.state)
	game.play.call_deferred(first.t, first.f, first.side)
	await process_frame
	await process_frame
	var copy := Rules.copy_state(game.state)
	var second: Dictionary = Rules.next_move(copy)
	_expect(game.moving and not second.is_empty(), "tap-ahead: a move is playing")
	game._queue(game.rooms[second.t][second.f], second.side)
	_expect(game.queued.t == second.t and game.queued.f == second.f, "tap-ahead: the tapped room is kept")
	while game.busy or game.moving:
		await process_frame
	_expect(game.state.cleared[second.t][second.f] and game.queued.is_empty(), "tap-ahead: it plays as soon as the move ends")
	await _open(2, {})
	game.hearts = 3
	var killer := {}
	var safe := {}
	for f in game.state.level.towers[0].size():
		var cell: Dictionary = Rules.options_of(game.state.level.towers[0][f])[0]
		if Rules.apply_cell(game.state.power, cell, 0) < 0:
			killer = { "f": f }
		else:
			safe = { "f": f }
	game.play.call_deferred(0, killer.f, 0)
	await process_frame
	await process_frame
	game._queue(game.rooms[0][safe.f], 0)
	await _pause(4.0)
	_expect(game.card.visible and game.card_title.text == "Ouch!" and not game.state.cleared[0][safe.f] and game.queued.is_empty(),
		"tap-ahead: a tap made during a deadly move is dropped")


## A power tier's banner shows the first time on a climb the hero's number passes it, and
## not again on a retry. The tier is saved, and a new climb starts it over.
func _check_tiers() -> void:
	await _open(20, {})
	var move: Dictionary = Rules.next_move(game.state)
	var before: int = game.state.power
	await game.play(move.t, move.f, move.side)
	var passed: bool = before < 1000 and game.state.power >= 1000
	_expect(passed and game.banners.has("Power: 1K!") and game.climb_tier == 1 and int(game.kept.tier) == 1,
		"tiers: level 20's first move passes 1K, shows Power: 1K! and saves tier 1 (%d to %d)" % [before, game.state.power])
	game.banners.clear()
	game.load_level()
	await _pause(0.3)
	await game.play(move.t, move.f, move.side)
	_expect(game.banners.is_empty() and game.climb_tier == 1, "tiers: passing 1K again on a retry shows nothing")
	await _open(100, {})
	game.climb_tier = 4
	Rules.shockwave(game.state)
	game._record_win()
	_expect(game.climb_tier == 0 and int(game.kept.tier) == 0, "tiers: a new climb shows every tier again")


## The named levels: the banner and advice line on the level, the next one's name on the
## card before it, two chests on level 45 paid once each, and level 60 keeping the id it
## had in 1.x, so a player in the middle of it keeps their place.
func _check_named() -> void:
	await _open(30, {})
	game._close_title()
	await _pause(1.2)
	_expect(game.banners.has("The gem vault") and game.level_hint == "Gems multiply. Timing is everything.",
		"named: level 30 opens with The gem vault and its advice line")
	await _open(29, {})
	await _play_hints()
	_expect(game._win_card().note.contains("Next: The gem vault."), "named: level 29's clear card says Next: The gem vault.")
	await _open(45, {})
	var chests := 0
	for floors in game.state.level.towers:
		for cell in floors:
			chests += 1 if cell.kind == "chest" else 0
	var items: Dictionary = game.items.duplicate()
	await _play_hints()
	_expect(chests == 2 and game.kept.opened.has("45:0") and game.kept.opened.has("45:1")
		and int(game.kept.items.rewind) == int(items.rewind) + 1 and int(game.kept.items.bomb) == int(items.bomb) + 1,
		"named: level 45 has two chests, a Rewind and a Bomb, each paid once and saved by place")
	await _open(60, {})
	_expect(game.level_id == LEVEL_60_ID, "named: level 60 keeps its 1.x id %d (now %d)" % [LEVEL_60_ID, game.level_id])


# ---------- story beats and boss shows, 2.0 week 3 ----------

## The 8 new scenes of design/story-beats-v1.md: in scenes.json in level order with their
## names, pictures for both heroes, dark pages after 16 and 66; each is owed after its
## level's first win and plays once, as the 9 others do.
func _check_story_beats() -> void:
	await _open(8, {})
	var keys: Array = game.story_scenes.keys()
	var numbers: Array = keys.filter(func(k): return k != "intro").map(func(k): return int(k))
	var sorted_numbers := numbers.duplicate()
	sorted_numbers.sort()
	_expect(keys.size() == 17 and keys[0] == "intro" and numbers == sorted_numbers and game.STORY_BEATS.all(func(k): return keys.has(k)),
		"beats: scenes.json has the 17 scenes in level order, the 8 new ones among them")
	var missing := []
	for key in game.STORY_BEATS:
		if not game.STORY_NAMES.has(key):
			missing.append(key + " name")
		for panel in game.story_scenes[key].panels:
			for hero in (["-boy", "-girl"] if "hero" in panel.cast else [""]):
				if not ResourceLoader.exists("res://story/panels/%s%s.jpg" % [panel.id, hero]):
					missing.append(panel.id + hero)
			if panel.words.is_empty() or panel.words.any(func(w): return str(w.text) == "" or not w.has("pos")):
				missing.append(panel.id + " words")
	_expect(missing.is_empty(), "beats: every new scene has its name, its pictures for both heroes and its placed words %s" % [missing])
	_expect(game.story_scenes["16"].get("page", "") == "dark" and game.story_scenes["66"].get("page", "") == "dark"
		and game.STORY_BEATS.filter(func(k): return game.story_scenes[k].get("page", "") == "dark") == ["16", "66"],
		"beats: scenes 16 and 66 are dark pages, the others paper")
	var owed_right := []
	for key in game.STORY_BEATS:
		await _open(int(key), {})
		Rules.shockwave(game.state)
		game._record_win()
		if game.kept.owed == [key] and int(game.kept.progress.level) == int(key) + 1:
			owed_right.append(key)
	_expect(owed_right == game.STORY_BEATS, "beats: each first win owes its scene and opens the next level %s" % [owed_right])
	# Closed on the card after level 16: the scene plays on the next start, once
	var won: Dictionary = game.kept.duplicate(true)
	await _open(16, {})
	Rules.shockwave(game.state)
	game._record_win()
	won = game.kept.duplicate(true)
	await _open(17, won)
	game._close_title()
	await _pause(0.2)
	_expect(is_instance_valid(game.story_player) and str(game.story_player.scene.panels[0].id) == "16-1" and game.story_player.dark,
		"beats: reopened on 17, the dark scene 16 plays after the title")
	game._go_back()
	await _pause(0.6)
	_expect(game.kept.owed.is_empty() and game.kept.seen.has("16"), "beats: Back skips it, and it is seen, not owed")
	var seen: Dictionary = game.kept.duplicate(true)
	await _open(16, seen)
	Rules.shockwave(game.state)
	game._record_win()
	_expect(game.kept.owed.is_empty(), "beats: winning level 16 again owes nothing")


## The power bar's scale, from the spec's table for level 25: start 2,700 and the Troll
## Chief 250,000, half full at 25,981, and the line times.
func _check_boss_bar() -> void:
	var fill := func(p: int) -> int: return roundi(100 * BossBar.fill_for(p, 2700, 250000))
	_expect(fill.call(2700) == 0 and fill.call(1000) == 0 and fill.call(25981) == 50 and fill.call(5400) == 15 and fill.call(3620) == 6
		and fill.call(13300) == 35 and fill.call(60100) == 69 and fill.call(258100) == 100,
		"bar: level 25 fills 0, 15, 6, 35, 69 and 100 percent at 2.7K, 5.4K, 3.62K, 13.3K, 60.1K and 258.1K, half at 25,981")
	var main: GDScript = load(MAIN)
	_expect(is_equal_approx(main.line_hold("Lucky swing."), 2.2) and is_equal_approx(main.line_hold("Climb, child. Every step makes you a better meal."), 3.15)
		and is_equal_approx(main.line_hold("x".repeat(80)), 3.5), "bar: a line stays 2.2 s, 0.05 s more a letter over 30, at most 3.5 s")
	var lines_ok := true
	for n in [25, 50, 75, 100]:
		var lines: Dictionary = main.BOSS_LINES[n]
		lines_ok = lines_ok and lines.towers.size() == 4 and ["entrance", "pass", "retry"].all(func(k): return lines.has(k))
		for line in [lines.entrance, lines.pass, lines.retry] + lines.towers:
			lines_ok = lines_ok and line[0] in ["say", "shout", "weak"] and str(line[1]) != ""
	_expect(lines_ok, "bar: each boss has an entrance line, four tower lines, a pass line and a retry line")


## The entrance on level 25: it waits for the title, plays with taps waiting, shows the
## banner, the balloon and then the bar; Skip ends it at once; a retry after a death does not
## play it again but has the retry line; another level and back plays it again.
func _check_boss_entrance() -> void:
	for calm in [true, false]:
		await _open(25, {})
		game.reduce_motion = calm
		_expect(game.busy and not game.entrance_on and not game.boss_bar.visible, "entrance: under the title it waits, with no bar")
		game._close_title()
		var began := Time.get_ticks_msec()
		var during := false
		var ended := 0.0
		while Time.get_ticks_msec() - began < 8000:
			await _pause(0.05)
			if game.entrance_on and game.busy and not game.boss_bar.visible:
				during = true
			if during and not game.entrance_on:
				ended = (Time.get_ticks_msec() - began) / 1000.0
				break
		var want := 4.0 if calm else 5.8
		_expect(during and ended > want - 0.1 and ended < want + 0.4 and not game.busy and game.boss_bar.visible and game.label_layer.visible,
			"entrance%s: plays in %.2f s (spec %.1f) with taps waiting, then the bar shows and taps work" % [" with Reduce motion" if calm else "", ended, want])
		_expect(game.banners.has("The Troll Chief") and game.said == ["Still coming? Good. I'm hungry!"],
			"entrance: the name banner and the Troll Chief's line")
	await _open(25, {})
	game._close_title()
	await _pause(1.0)
	var playing: bool = game.entrance_on
	game._skip_entrance()
	_expect(playing and not game.entrance_on and not game.busy and game.boss_bar.visible and not game.show_skip.visible and game.label_layer.visible,
		"entrance: Skip ends it at once, with the bar showing and taps working")
	# A death and the retry: no entrance, the retry line 0.5 s after the level opens
	game.said.clear()
	game.banners.clear()
	game.show_retry = true
	game.load_level()
	await _pause(1.8)
	_expect(not game.entrance_on and game.banners.is_empty() and game.boss_bar.visible and game.said == ["Ha! Try again, tiny knight."],
		"entrance: a retry after a death has no entrance, and the Troll Chief says his retry line")
	game.level_number = 24
	game.load_level()
	await _pause(1.2)
	_expect(not game.boss_bar.visible, "entrance: level 24 has no bar")
	game.level_number = 25
	game.load_level()
	await _pause(1.3)
	_expect(game.entrance_on, "entrance: back on 25 from another level, it plays again")
	game._skip_entrance()


## Level 25 along its best order: the bar follows the hero, the Troll Chief says a line after
## towers 1 to 4 and the pass line when the hero goes over him, and the final blow ends with
## the bar put away and the level won. A game closed in the middle opens with the bar where
## the hero is and no line again.
func _check_boss_fight() -> void:
	var mid_save := {}
	for n in [25, 50, 75, 100]:
		await _open(n, {})
		game._close_title()
		await _pause(0.3)
		game._skip_entrance()
		game.said.clear()
		var order: Array = game.levels[n - 1].best_order
		var fills := []
		for move in order:
			await game.play(int(move[0]), int(move[1]), int(move[2]))
			if not game.state.won:
				fills.append(roundi(100 * game.boss_bar.shown) if game.boss_bar.visible else -1)
			if n == 25 and game.state.tower == 3 and mid_save.is_empty():
				mid_save = game.kept.duplicate(true)
		var lines: Dictionary = game.BOSS_LINES[n]
		var want: Array = lines.towers.map(func(l): return l[1]) + [lines.pass[1]]
		_expect(game.said == want, "fight %d: the lines after towers 1 to 4, then the pass line %s" % [n, game.said])
		_expect(game.state.won and int(game.state.power) == int(game.levels[n - 1].best) and not game.boss_bar.visible and game._boss_node() == null,
			"fight %d: the best order wins at %d, the boss falls and the bar is put away" % [n, int(game.levels[n - 1].best)])
		_expect(fills.size() == order.size() - 1 and fills.all(func(f): return f >= 0 and f <= 100),
			"fight %d: the bar showed after every move before the blow %s" % [n, fills])
	# Reopened in the middle, in tower 4
	game.said.clear()
	await _open(25, mid_save)
	game._close_title()
	await _pause(0.3)
	game._skip_entrance()
	await _pause(0.2)
	var want_fill := BossBar.fill_for(game.state.power, 2700, 250000)
	_expect(game.state.tower == 3 and is_equal_approx(game.boss_bar.shown, want_fill) and game.said.is_empty(),
		"fight: reopened in tower 4, the bar shows the saved power (%d%%) and no tower line plays again" % roundi(100 * want_fill))


## The four arenas from art/overhaul/rooms/: tower 5 on levels 25, 50, 75 and 100 uses its
## arena shell and room, its bottom three floors line up with the other towers', the top
## opening is 2.99 m tall, and the boss stands at full size. Level 24's tower 5 is the usual.
func _check_arenas() -> void:
	for n in [25, 50, 75, 100]:
		await _open(n, {})
		var boss: String = game.LIEUTENANTS[n][0]
		var t := 4
		var shell: Sprite3D = game.towers[t].group.get_child(0)
		var top: Dictionary = game.towers[t].floors[3]
		var room: Sprite3D = top.room
		var tall: float = top.rect.end.y - top.feet
		var feet_ok := true
		for f in 3:
			feet_ok = feet_ok and absf(game.towers[t].floors[f].feet - game.towers[0].floors[f].feet) < 0.01
		_expect(shell.texture.resource_path.ends_with("shell-arena-%s.png" % boss) and room.texture.resource_path.ends_with("room-arena-%s.png" % boss),
			"arena %d: tower 5 has the %s arena's shell and room" % [n, boss])
		_expect(feet_ok and absf(tall - 2.99) < 0.03, "arena %d: floors 1 to 3 line up with tower 1, the top opening is %.2f m (2.99)" % [n, tall])
		var node: Sprite3D = game._boss_node()
		var h: float = node.get_meta("height") * node.scale.y
		_expect(absf(node.scale.y - 1.0) < 0.001 and h < tall, "arena %d: the boss stands at full size, %.2f m in a %.2f m opening" % [n, h, tall])
	await _open(24, {})
	var last: int = game._boss_room()[0]
	var plain: Sprite3D = game.towers[last].group.get_child(0)
	_expect(plain.texture.resource_path.contains("baked/morning/shell-"), "arena: level 24's boss tower has the usual shell")


## A game in the middle of a climb at `level`, with levels below it beaten
func _open_climb(level: int, crowns: Array, mine := {}) -> void:
	await _open(level, {})
	game.climb_highest = level
	for n in crowns:
		game.crowned[n] = true
	for key in mine:
		game.crown_power[key] = mine[key]
	game.progress = { "level": level }
	game._commit()
	game._close_title()
	await _pause(0.3)


## The climb map, 3A: each stone's state, the crown count and the next reward, the stone card,
## and Back closing the card, then the map.
func _check_map() -> void:
	await _open_climb(34, [1, 2], { "3": 500 })
	var stones: Array = game._map_stones()
	_expect(stones.size() == 100 and stones[0].state == "crowned" and stones[2].state == "beaten" and stones[33].state == "current"
		and stones[34].state == "locked" and stones[99].state == "locked", "map: 100 stones; 1 crowned, 3 beaten, 34 the climb's, 35 and 100 locked")
	_expect(stones[2].line.begins_with("Your best 500. Best is ") and stones[0].line == "Crowned." and stones[29].name == "The gem vault"
		and stones[24].boss == "The Troll Chief", "map: the lines, a named level and a boss flag: %s" % stones[2].line)
	game._open_map()
	await _pause(0.2)
	var map: ClimbMap = game.climb_map
	_expect(game._map_open() and map.crowns == 2 and map.next_reward == "Next: Gold slash at 5 crowns.",
		"map: opens with Crowns 2 of 100 and Next: Gold slash at 5 crowns.")
	map.open_card(3)
	_expect(map.card.visible and map.card_title.text == "Level 3" and map.card_play.text == "Play", "map: a beaten stone's card offers Play")
	map.open_card(35)
	_expect(not map.card.visible, "map: a locked stone opens no card")
	map.open_card(34)
	_expect(map.card.visible and map.card_body.text.contains("Your climb is here."), "map: the climb's stone says so")
	game._go_back()
	await _pause(0.45)
	_expect(game._map_open() and not map.card.visible, "map: Back closes the card first, in 0.35 s")
	game._go_back()
	await _pause(0.45)
	_expect(not game._map_open(), "map: then Back closes the map, in 0.35 s")
	game.climb_finished = 1
	_expect(game._replayable(80) and not game._replayable(34) and not game._replayable(0), "map: after a finished climb all 100 replay, but not the climb's own level")


## A replay's win: the crown is kept, but no egg crack, no story owed, no new highest level,
## and the save keeps the climb's level and hearts all through. Its card offers the next
## level while that one can be replayed, and Back to map returns to the climb.
func _check_replay_win() -> void:
	await _open_climb(34, [])
	game.hearts = 2
	game.egg = 1
	game._commit()
	game._start_replay(8)
	await _pause(1.4)
	_expect(game.replaying and game.level_number == 8 and game.hearts == 3 and int(game.kept.progress.level) == 34 and int(game.kept.hearts) == 2,
		"replay: level 8 plays with 3 hearts, and the save still holds level 34 with 2 hearts")
	_expect(game.hint_text.text.begins_with("Crown: win with ") and game.hint_panel.visible, "replay: the advice line says what the crown asks: %s" % game.hint_text.text)
	await _play_best()
	await _pause(3.0)
	_expect(game.crowned.has(8) and game.kept.crowned.has(8) and game.egg == 1 and int(game.kept.egg) == 1 and not game.owed.has("8")
		and game.climb_highest == 34 and int(game.kept.progress.level) == 34, "replay: the win crowns level 8 and changes nothing of the climb, egg or story")
	_expect(game.card.visible and game.card_button.text == "Next level" and game.card_cancel.text == "Back to map",
		"replay: the card offers Next level and Back to map")
	game.card_button.pressed.emit()
	await _pause(1.4)
	_expect(game.replaying and game.level_number == 9, "replay: Next level replays level 9")
	game._back_to_map()
	await _pause(1.4)
	_expect(not game.replaying and game.level_number == 34 and game.hearts == 2 and game._map_open(), "replay: Back to map opens the map over the climb's level 34, 2 hearts")
	# The level before the climb's has no Next level
	game._close_map()
	game._start_replay(33)
	await _pause(1.4)
	await _play_hints()
	await _pause(3.0)
	_expect(game.card.visible and game.card_button.text == "Back to map" and not game.card_cancel.visible, "replay: on level 33, the card has only Back to map")


## Out of hearts in a replay: a free Try again with 3 hearts, or Back to map; no ad and the egg
## keeps its cracks. A replay is not saved, so a game closed in one reopens on the climb.
func _check_replay_hearts() -> void:
	await _open_climb(20, [])
	game.egg = 2
	game.hearts = 3
	game._commit()
	game._start_replay(2)
	await _pause(1.4)
	game.hearts = 1
	await game.play(0, 0, 0)
	await _pause(3.0)
	_expect(game.card.visible and game.card_title.text == "Out of hearts" and game.card_button.text == "Try again" and game.card_cancel.text == "Back to map"
		and game.egg == 2 and int(game.kept.hearts) == 3, "replay hearts: out of hearts offers Try again and Back to map, the egg and the climb's hearts untouched")
	game.card_button.pressed.emit()
	await _pause(1.4)
	_expect(game.replaying and game.level_number == 2 and game.hearts == 3, "replay hearts: Try again is free, 3 hearts on level 2")
	await game.play(0, 1, 0)
	_expect(int(game.kept.progress.level) == 20 and int(game.kept.hearts) == 3 and int(game.kept.egg) == 2 and not game.kept.progress.has("now"),
		"replay hearts: all through the replay the save holds climb level 20 with 3 hearts, so closing the game returns there")


## The unlock ladder: a reward needs its crowns, each shows its card once after the clear
## card, Wear it puts it on and Later does not, and a look not unlocked cannot be worn.
func _check_rewards() -> void:
	await _open_climb(40, range(1, 12))
	game._wear("outfit", "forest")
	_expect(game.outfit == "knight" and game._due_rewards() == ["slash:gold"], "rewards: with 11 crowns the Forest outfit is locked, the gold slash due")
	game.crowned[12] = true
	var done := [false]
	game._announce_rewards(func(): done[0] = true)
	_expect(game.card.visible and game.card_title.text == "New slash: Gold" and game.card_button.text == "Use it" and game.card_cancel.text == "Later",
		"rewards: the gold slash's card: %s" % game.card_title.text)
	game.card_cancel.pressed.emit()
	_expect(game.slash_colour == "blue" and game.card.visible and game.card_title.text == "New outfit: Forest" and game.card_button.text == "Wear it",
		"rewards: Later keeps the blue slash, then the Forest outfit's card")
	game.card_button.pressed.emit()
	_expect(game.outfit == "forest" and done[0] and game.looks_announced == ["slash:gold", "outfit:forest"] and game._due_rewards().is_empty(),
		"rewards: Wear it puts on the Forest outfit, then the game goes on; both cards shown once")
	_expect(game.hero.texture != load("res://sprites/chars/hero.png") and game._hero_texture("hero") == game.hero.texture,
		"rewards: the hero is drawn in the Forest outfit")
	game._wear("slash", "red")
	_expect(game.slash_colour == "blue", "rewards: the red slash needs 45 crowns")
	game._wear("slash", "gold")
	_expect(game.slash_colour == "gold" and game._slash_texture() != load("res://sprites/fx/slash.png"), "rewards: the gold slash, drawn gold")
	game._open_looks()
	_expect(game.looks_sheet.visible, "rewards: Settings > Looks opens")
	game._go_back()
	_expect(not game.looks_sheet.visible, "rewards: Back closes Looks")


## Looks and crowns survive the save: an outfit and slash worn come back, and one the crowns
## no longer cover, from a damaged save, falls back to the knight and the blue slash.
func _check_looks_save() -> void:
	var dir := OLD_DIR + "looks/"
	DirAccess.make_dir_recursive_absolute(dir)
	for name in ["settings.cfg", "settings.cfg.bak", "settings.cfg.tmp"]:
		if FileAccess.file_exists(dir + name):
			DirAccess.remove_absolute(dir + name)
	var cases := [["forest", "gold", 12, "forest", "gold"], ["royal", "white", 12, "knight", "blue"]]
	for c in cases:
		var save := ConfigFile.new()
		save.set_value("save", "version", 2)
		save.set_value("hero", "kind", "girl")
		save.set_value("progress", "level", { "level": 40 })
		save.set_value("climb", "highest", 40)
		save.set_value("crowns", "levels", range(1, c[2] + 1))
		save.set_value("looks", "outfit", c[0])
		save.set_value("looks", "slash", c[1])
		save.set_value("looks", "announced", ["slash:gold", "outfit:forest"])
		save.save(dir + "settings.cfg")
		await _open_file(dir + "settings.cfg")
		_expect(game.outfit == c[3] and game.slash_colour == c[4] and game.crowned.size() == c[2],
			"looks save: %s and %s with %d crowns opens as %s and %s" % c)
		game._wear("slash", "blue")
		var back := ConfigFile.new()
		back.load(dir + "settings.cfg")
		_expect(back.get_value("looks", "slash") == "blue" and back.get_value("looks", "outfit") == c[3] and back.get_value("looks", "announced") == ["slash:gold", "outfit:forest"],
			"looks save: a change is written at once, the rest kept")


## After a climb's win, without Reduce motion, the map shows the hero walking one stone up,
## then the next level opens. Under Reduce motion it is left out.
func _check_map_walk() -> void:
	await _open(5, {})
	game._close_title()
	await _pause(0.3)
	game.reduce_motion = false
	game._record_win()
	game._next_level()
	await _pause(0.5)
	var during: bool = game._map_open() and game.climb_map.walking and game.busy
	await _pause(2.0)
	var later: bool = game._map_open() and game.climb_map.walking
	await _pause(1.6)
	_expect(during and later and not game._map_open() and not game.climb_map.walking and game.level_number == 6,
		"map walk: the hero is still on his way 2.5 s in, then level 6 opens and the map fades by 4.1 s")
	game.reduce_motion = true
	game._record_win()
	game._next_level()
	await _pause(0.3)
	_expect(not game._map_open() and game.level_number == 7, "map walk: none under Reduce motion")


## A tap during the map walk skips it: the map goes at once and the next level opens.
func _check_map_walk_skip() -> void:
	await _open(5, {})
	game._close_title()
	await _pause(0.3)
	game.reduce_motion = false
	game._record_win()
	game._next_level()
	await _pause(0.6)
	var during: bool = game._map_open() and game.climb_map.walking
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = true
	tap.position = Vector2(195, 400)
	game.climb_map._input(tap)
	await _pause(0.15)
	var opened: bool = not game.climb_map.walking and game.level_number == 6
	await _pause(0.4)
	_expect(during and opened and not game._map_open(),
		"map walk: a tap 0.6 s in skips the rest of the walk, level 6 opens 0.15 s later and the map is gone 0.4 s after")
	game.reduce_motion = true


## Every art hook loads art's file, the size of the drawing it replaces: the 22 frames of each
## outfit, the slash colours with a light that keeps their colour, the crown icons and the map.
func _check_art_hooks() -> void:
	await _open(5, {})
	var frames := ["", "-breathe", "-crouch", "-air", "-land", "-windup", "-lunge", "-follow", "-hurt", "-defeated", "-victory"]
	for id in game.OUTFITS:
		if id == "knight":
			continue
		var bad := []
		for who in ["hero", "heroine"]:
			for f in frames:
				var name: String = who + f
				var plain: Texture2D = load("res://sprites/chars/%s.png" % name)
				var worn: Texture2D = game._hero_texture(name, id)
				if worn == null or worn == plain or worn.resource_path != "res://sprites/outfits/%s/%s.png" % [id, name] or worn.get_size() != plain.get_size():
					bad.append(name)
		_expect(bad.is_empty(), "art: the %s outfit's 22 frames load from sprites/outfits/%s/, each the knight's size %s" % [id, id, bad])
	_expect(game._hero_texture("hero", "knight").resource_path == "res://sprites/chars/hero.png", "art: the knight is the drawing in sprites/chars/")
	var plain_slash: Texture2D = load("res://sprites/fx/slash.png")
	# Which of red, green and blue each slash's light leads with, or -1 for the even white
	var leads := { "blue": 2, "gold": 0, "green": 1, "red": 0, "white": -1 }
	for id in game.SLASHES:
		var t: Texture2D = game._slash_texture(id)
		var light: Color = game.SLASH_LIGHT[id]
		var parts := [light.r, light.g, light.b]
		var lead: int = parts.find(parts.max())
		var even: bool = parts.max() - parts.min() < 0.5
		var ok: bool = t.get_size() == plain_slash.get_size() and (t == plain_slash) == (id == "blue") and parts.min() > 1.2
		ok = ok and (even if leads[id] < 0 else (lead == leads[id] and not even))
		if id != "blue":
			ok = ok and t.resource_path == "res://sprites/fx/slash-%s.png" % id
		_expect(ok, "art: the %s slash loads its drawing and is lit %s, over 1.2 for the glow" % [id, light])
	game.slash_colour = "green"
	game._slash(Vector3.ZERO, 1.0)
	var cut: Sprite3D = null
	for child in game.get_children():
		if child is Sprite3D and child.texture == game._slash_texture("green"):
			cut = child
	_expect(cut != null and cut.modulate == game.SLASH_LIGHT.green, "art: a green slash is drawn with the green drawing and light")
	game.slash_colour = "blue"
	var crown: Texture2D = game._crown_texture()
	_expect(crown.resource_path == "res://sprites/ui/crown.png"
		and crown.get_size() == Vector2(120, 120) and game.card_crown.texture == crown and int(game.card_crown.custom_minimum_size.y) % 15 == 0,
		"art: the clear card shows sprites/ui/crown.png at a whole number of points an art pixel")
	game._open_map()
	await _pause(0.1)
	var map: ClimbMap = game.climb_map
	var screens_ok: bool = map.screens.size() == 4
	for t in map.screens:
		screens_ok = screens_ok and t != null and t.get_size() == Vector2(390, 844)
	_expect(screens_ok and map.map_size == Vector2(390, 3376) and is_equal_approx(map.land.size.y, map.land.size.x * 3376.0 / 390.0),
		"art: the map is the four 390 x 844 screens, 3376 map pixels high")
	var kinds_ok: bool = map.kinds.size() == 100
	for n in range(1, 101):
		var want := "boss" if game.LIEUTENANTS.has(n) else ("named" if str(game.levels[n - 1].get("name", "")) != "" else "level")
		kinds_ok = kinds_ok and map.kinds[n - 1] == want
	_expect(kinds_ok, "art: map.json's 100 stones are the game's bosses, named levels and levels")
	var inside := true
	for n in range(1, 101):
		inside = inside and Rect2(Vector2.ZERO, map.land.size).has_point(map.stone_at(n))
	var gaps := []
	for n in range(1, 100):
		gaps.append(map.stone_at(n).distance_to(map.stone_at(n + 1)) / map.scale_k())
	_expect(inside and gaps.min() >= 2 * map.REACH - 10, "art: every stone is on the map, %.0f to %.0f map pixels apart" % [gaps.min(), gaps.max()])
	var needed := ["stone", "stone-next", "stone-locked", "stone-named", "stone-named-locked", "stone-boss", "stone-boss-locked", "crown", "crown-empty"]
	var have := needed.filter(func(id): return map.markers.get(id) is Texture2D and map.anchors.has(id))
	_expect(have.size() == needed.size(), "art: the map loads all %d markers with their anchors" % needed.size())
	_expect(map.font == game.font and game.font.antialiasing == TextServer.FONT_ANTIALIASING_NONE, "art: the stones' numbers use the interface's hard-edged font")
	game._close_map()


## Each reward's art shows when its crowns unlock it: in a fight, on the map and on its Looks
## tile; one crown short, it cannot be worn and its tile shows the crowns it needs.
func _check_unlock_art() -> void:
	for kind in ["outfit", "slash"]:
		var ladder: Dictionary = game.OUTFITS if kind == "outfit" else game.SLASHES
		for id in ladder:
			var need: int = ladder[id]
			await _open_climb(40, range(1, need) if need > 0 else [])
			if need > 0:
				game._wear(kind, id)
				var refused: bool = (game.outfit if kind == "outfit" else game.slash_colour) != id
				game._open_looks()
				var locked: Array = game.looks_tiles["%s:%s" % [kind, id]]
				_expect(refused and locked[2].text == "%d crowns" % need, "unlock: the %s %s is locked at %d crowns, its tile says %d crowns" % [id, kind, need - 1, need])
				game._go_back()
				game.crowned[need] = true
			game._wear(kind, id)
			game._open_looks()
			var tile: Array = game.looks_tiles["%s:%s" % [kind, id]]
			if kind == "outfit":
				var name: String = game._hero_base()
				var art: String = "res://sprites/chars/%s.png" % name if id == "knight" else "res://sprites/outfits/%s/%s.png" % [id, name]
				game._hero_frame("lunge")
				var fight_ok: bool = game.hero.texture.resource_path == art.replace(".png", "-lunge.png")
				game._hero_frame("rest")
				game._go_back()
				game._open_map()
				await _pause(0.05)
				_expect(game.outfit == id and fight_ok and tile[1].texture.resource_path == art and game.climb_map.token.texture.resource_path == art,
					"unlock: at %d crowns the %s outfit is worn, in the fight, on its tile and on the map" % [need, id])
				game._close_map()
			else:
				var art: String = "res://sprites/fx/slash.png" if id == "blue" else "res://sprites/fx/slash-%s.png" % id
				_expect(game.slash_colour == id and tile[1].texture.resource_path == art and game._slash_texture().resource_path == art,
					"unlock: at %d crowns the %s slash is used, on its tile and in the fight" % [need, id])
				game._go_back()


## The Looks card is in the warm frame of every card, its tiles on the dark plate, and the look
## worn has its name on the gold plate. The map's header boxes and card have the same frame.
func _check_looks_frame() -> void:
	await _open_climb(40, range(1, 31))
	game._wear("outfit", "night")
	game._open_looks()
	var panel: Control = game.looks_sheet.get_child(0).get_child(0)
	var frame: Texture2D = load("res://sprites/ui/frame-warm.png")
	var dark: Texture2D = load("res://sprites/ui/button-dark.png")
	var panel_style = panel.get_theme_stylebox("panel")
	var worn_name = game.looks_tiles["outfit:night"][2].get_theme_stylebox("normal")
	var other_style = game.looks_tiles["outfit:forest"][0].get_theme_stylebox("normal")
	_expect(panel_style is StyleBoxTexture and panel_style.texture == frame and other_style is StyleBoxTexture and other_style.texture == dark
		and worn_name is StyleBoxTexture and worn_name.texture == load("res://sprites/ui/toggle-on.png"),
		"looks: the card is in the warm frame, its tiles on the dark plate, the Night outfit's name on the gold plate")
	game._go_back()
	game._open_map()
	await _pause(0.05)
	var header: Control = game.climb_map.get_node("header")
	var header_style = header.get_child(0).get_theme_stylebox("panel")
	var card_style = game.climb_map.card.get_theme_stylebox("panel")
	var play_style = game.climb_map.card_play.get_theme_stylebox("normal")
	_expect(header_style is StyleBoxTexture and header_style.texture == frame and card_style is StyleBoxTexture and card_style.texture == frame
		and play_style is StyleBoxTexture and play_style.texture == load("res://sprites/ui/button-gold.png"),
		"map: the header's boxes and the stone card are in the warm frame, Play on the gold plate")
	game._close_map()


## The warm UI (art/overhaul/ui/README.md): the interface's hard-edged font without Baloo's tall
## line on it, a card's main button on the gold plate and its second on the dark one, a count's
## badge dimmed at 0, and the hero at 2 points an art pixel on the map.
func _check_warm_ui() -> void:
	await _open_climb(40, range(1, 31))
	_expect(game.font.antialiasing == TextServer.FONT_ANTIALIASING_NONE and game.font.fallbacks.is_empty()
		and not game.font_vietnamese.fallbacks.is_empty() and game.font.get_height(UiKit.BODY) == 31.0,
		"ui: the interface font has hard edges and its own line height, and the Vietnamese font has the fallbacks")
	_expect(game.card_button.get_theme_stylebox("normal").texture == load("res://sprites/ui/button-gold.png")
		and game.card_cancel.get_theme_stylebox("normal").texture == load("res://sprites/ui/button-dark.png"),
		"ui: a card's main button is the gold plate and its second the dark plate")
	var count: Label = game.power_buttons["hint"].get_node("count")
	game._badge_look(count, 0)
	var dim: StyleBoxTexture = count.get_node("badge").get_theme_stylebox("panel")
	game._badge_look(count, 2)
	var lit: StyleBoxTexture = count.get_node("badge").get_theme_stylebox("panel")
	_expect(dim.texture == load("res://sprites/ui/badge-dim.png") and lit.texture == load("res://sprites/ui/badge.png"),
		"ui: a count's badge dims at 0")
	game._show_card("Level clear!", "Power 4.29M. Crown!", "Next level")
	_expect(game.card_power.text == "4.29M" and game.card_after.text == "Crown!" and game.card_body.text == "Power 4.29M. Crown!" and not game.card_body.visible,
		"ui: a win's line shows as the big number and the words after it")
	game._show_card("Level clear!", "Power 276.
Best is 291.", "Next level")
	_expect(game.card_power.text == "276" and game.card_after.text == "Best is 291.", "ui: Best is goes under the number: %s" % game.card_after.text)
	game._show_card("Ouch!", "Hearts left: 2", "Try again")
	_expect(game.card_body.visible and not game.card_power_box.visible, "ui: any other card shows its words as they are")
	game.card.visible = false
	game._open_map()
	await _pause(0.05)
	var map: ClimbMap = game.climb_map
	_expect(map.token.size.is_equal_approx(map.hero_picture.get_size() * 2.0 * map.scale_k()), "map: the hero stands at 2 points an art pixel")
	game._close_map()


## What the exports leave out: every preset skips build/, where an earlier export's icon
## pictures would otherwise ship inside the next one (about 1 MB, found 2026-10-29), and the
## map ships as its four screens, not also as the whole map.png.
## Settings sits in the middle at every width (polish QA 2026-10-30, major 1), and a card opened
## from it hides its panel, whose frame stood out on each side (minor 8).
func _check_settings_card() -> void:
	await _open(5)
	if is_instance_valid(game.title_layer):
		game._close_title()
	var was := root.size
	game.settings_sheet.visible = true
	for size in [Vector2i(320, 568), Vector2i(360, 640), Vector2i(375, 667), Vector2i(390, 844), Vector2i(430, 932)]:
		root.size = size
		await _pause(0.2)
		var rect: Rect2 = game.settings_panel.get_global_rect()
		var screen: float = game.get_viewport().get_visible_rect().size.x
		_expect(absf(rect.get_center().x - screen / 2.0) < 0.6 and rect.position.x >= 15.5, "settings: the card is in the middle at %d wide, x %.1f, width %.1f, screen %.1f" % [size.x, rect.position.x, rect.size.x, screen])
	root.size = was
	for key in ["credits_sheet", "privacy_sheet", "looks_sheet", "hero_picker"]:
		game.get(key).visible = true
		await process_frame
		_expect(not game.settings_panel.visible, "settings: %s hides the card behind it" % key)
		game.get(key).visible = false
		await process_frame
		_expect(game.settings_panel.visible, "settings: the card is back after %s" % key)
	game._open_story_list(game.settings_sheet.get_parent(), game.settings_panel.theme)
	await process_frame
	_expect(not game.settings_panel.visible, "settings: the Story list hides the card behind it")
	game.story_sheet.queue_free()
	await process_frame
	await process_frame
	_expect(game.settings_panel.visible, "settings: the card is back after the Story list")
	game.settings_sheet.visible = false


func _check_shipping() -> void:
	var presets := FileAccess.get_file_as_string("res://export_presets.cfg")
	var filters := []
	for line in presets.split("
"):
		if line.begins_with("exclude_filter="):
			filters.append(line)
	_expect(filters.size() == 5 and filters.all(func(l): return l.contains("build/*")), "ship: all 5 export presets leave out build/")
	var pictures := Array(DirAccess.get_files_at("res://sprites/map/")).filter(func(f): return f.ends_with(".png"))
	_expect(pictures == ["haze.png", "map-1.png", "map-2.png", "map-3.png", "map-4.png"], "ship: sprites/map/ holds only the four screens and the haze %s" % [pictures])


## How many banner bands show at once, at least a little
func _bands_up() -> int:
	return game.banner_bands.filter(func(b): return is_instance_valid(b) and b.get_parent().visible and b.modulate.a > 0.01).size()


## One banner at a time (full audit 2026-10-29, minor 2): level 80's name and a power tier
## that comes while it shows. The tier waits for the name to go, then shows by itself. A
## banner still waiting when another level opens is dropped. Each fades in, with Reduce
## motion too.
func _check_one_banner() -> void:
	await _open(80, {})
	game._close_title()
	var most := 0
	var shown := []
	var faded_in := true
	var began := Time.get_ticks_msec()
	var asked := false
	while Time.get_ticks_msec() - began < 7000:
		await _pause(0.02)
		var up := _bands_up()
		most = maxi(most, up)
		if up == 1:
			var band: Control = game.banner_bands.filter(func(b): return is_instance_valid(b) and b.modulate.a > 0.01)[0]
			var words: String = band.get_child(band.get_child_count() - 1).get_child(-1).text
			if shown.is_empty() or shown[-1] != words:
				shown.append(words)
				faded_in = faded_in and band.modulate.a < 0.5
			if not asked:
				asked = true
				game._banner("", game.GOLD, "Power: 1B!", 0.9, true)
	_expect(most == 1 and shown == ["The cursed stair", "Power: 1B!"] and faded_in,
		"banners: level 80's name, then the tier band after it, never both at once %s, most %d" % [shown, most])
	game._banner("", game.GOLD, "First", 0.9, true)
	game._banner("", game.GOLD, "Waiting", 0.9, true)
	game.level_number = 81
	game.load_level()
	await _pause(2.5)
	_expect(not game.banner_on and game.banner_queue.is_empty(), "banners: a banner still waiting when level 81 opens is dropped")


## The boss's lines take turns (full audit 2026-10-29, minor 1): four lines asked for 0.1 s
## apart show as the first and the last, the second at least LINE_LEAST + BALLOON_FADE +
## LINE_GAP after the first, and each balloon fades in. A new try drops a waiting line.
func _check_line_pace() -> void:
	await _open(25, {})
	game._close_title()
	await _pause(0.3)
	game._skip_entrance()
	await _pause(0.6)
	game.said.clear()
	var lines: Array = game.BOSS_LINES[25].towers
	var times := []
	var faded := true
	var began := Time.get_ticks_msec()
	var asked := 0
	var seen := 0
	while Time.get_ticks_msec() - began < 4000:
		if asked < lines.size() and Time.get_ticks_msec() - began >= asked * 100:
			game._boss_line(lines[asked])
			asked += 1
		if game.said.size() > seen:
			seen = game.said.size()
			times.append((Time.get_ticks_msec() - began) / 1000.0)
			faded = faded and is_instance_valid(game.show_balloon) and game.show_balloon.modulate.a < 0.9
		await _pause(0.01)
	var least: float = game.LINE_LEAST + game.BALLOON_FADE + game.LINE_GAP
	_expect(game.said == [lines[0][1], lines[3][1]] and times.size() == 2 and times[1] - times[0] >= least - 0.03 and faded,
		"lines: four quick lines show the first and the last, %.2f s apart (at least %.2f), each fading in" % [times[1] - times[0] if times.size() == 2 else -1.0, least])
	game.said.clear()
	game._boss_line(lines[0])
	game._boss_line(lines[1])
	game.show_retry = true
	game.load_level()
	await _pause(2.5)
	_expect(not game.said.has(lines[1][1]), "lines: a line waiting when the level opens again is dropped %s" % [game.said])


## A fork room's two numbers never touch (full audit 2026-10-29, minor 3): level 83, where
## "39B" and "18B" ran together, and every fork room of levels 81 to 99 at the start
func _check_fork_labels() -> void:
	var worst := ""
	var rooms := 0
	for n in range(81, 100):
		await _open(n, {})
		game._close_title()
		await _pause(0.15)
		var forks := {}
		for label in game.label_layer.get_children():
			if label is WorldLabel and label.visible and label.has_meta("fork"):
				var key: Vector2i = label.get_meta("room")
				forks[key] = forks.get(key, []) + [label]
		for pair in forks.values():
			if pair.size() != 2:
				continue
			rooms += 1
			var a: Rect2 = pair[0].box()
			var b: Rect2 = pair[1].box()
			if a.intersects(b):
				worst = "level %d room %s" % [n, pair[0].get_meta("room")]
	_expect(rooms > 0 and worst == "", "fork labels: %d fork rooms on levels 81 to 99 at the start, no two numbers touching %s" % [rooms, worst])


## The map follows the finger 1:1 (full audit 2026-10-29, minor 4): a press, a drag 200
## points down in steps and a hold moves the map 200 points; a drag back returns it; a
## short touch is still a tap
func _check_map_drag() -> void:
	await _open_climb(40, [])
	game._open_map()
	await _pause(0.3)
	var map: ClimbMap = game.climb_map
	map.scroll.scroll_vertical = 1500
	await process_frame
	var from: int = map.scroll.scroll_vertical
	var at := Vector2(200, 300)
	_drag(map, at, 0.0, true)
	for i in range(1, 21):
		_drag(map, at, 10.0 * i)
		await process_frame
	await _pause(0.15)
	_drag(map, at, 200.0, false)
	var moved: int = from - map.scroll.scroll_vertical
	_drag(map, at, 200.0, true)
	for i in range(1, 21):
		_drag(map, at, 200.0 - 10.0 * i)
		await process_frame
	await _pause(0.15)
	_drag(map, at, 0.0, false)
	await _pause(0.6)
	_expect(moved == 200 and map.scroll.scroll_vertical == from, "map drag: 200 points down moves the map %d points, and back returns it to %d (%d)" % [moved, from, map.scroll.scroll_vertical])
	game._go_back()


## One mouse event on the map's land at `at` moved `dy` points down, as the touch's
## emulated mouse sends it
func _drag(map: ClimbMap, at: Vector2, dy: float, press = null) -> void:
	var event: InputEventMouse
	if press == null:
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = press
	event.global_position = at + Vector2(0, dy)
	event.position = event.global_position - map.land.get_global_rect().position
	map._land_input(event)


## The cards' lists follow the finger 1:1 (QA re-check 2026-10-29, bug 1). Presses go in
## through the viewport, as the touch's emulated mouse sends them, at a 320 x 568 screen: a
## 40-point drag moves Credits, Settings and Looks 40 points; a drag that starts on a switch
## does not flip it, and a tap still does; a drag on Looks leaves Settings under it still.
func _check_card_drag() -> void:
	await _open(5)
	# The title screen lies over the cards until the first tap
	if is_instance_valid(game.title_layer):
		game._close_title()
	var was := root.size
	root.size = Vector2i(320, 568)
	game.credits_sheet.visible = true
	await _pause(0.3)
	var credits := _card_scroll(game.credits_sheet)
	var moved := await _finger_drag(credits, credits.get_global_rect().get_center(), -40.0)
	_expect(moved == 40, "card drag: a 40-point drag on Credits moves the text %d points" % moved)
	game.credits_sheet.visible = false
	game.settings_sheet.visible = true
	await _pause(0.3)
	var settings := _card_scroll(game.settings_sheet)
	var switch: Button = null
	for line in settings.find_children("*", "HBoxContainer", true, false):
		if line.get_child_count() == 2 and line.get_child(0) is Label and line.get_child(0).text == "Screen shake":
			switch = line.get_child(1)
	var shake: bool = game.shake_on
	var on_switch := switch.get_global_rect().get_center()
	moved = await _finger_drag(settings, on_switch, -40.0)
	var room := int(settings.get_v_scroll_bar().max_value - settings.get_v_scroll_bar().page)
	_expect(room >= 40 and moved == 40 and game.shake_on == shake, "card drag: a 40-point drag from Settings' Screen shake switch moves the list %d points of %d and leaves the switch %s" % [moved, room, "alone" if game.shake_on == shake else "flipped"])
	settings.scroll_vertical = 0
	await process_frame
	_finger(switch.get_global_rect().get_center(), true)
	await process_frame
	_finger(switch.get_global_rect().get_center(), false)
	await process_frame
	_expect(game.shake_on != shake, "card drag: a tap on the switch still flips it")
	if game.shake_on != shake:
		game.shake_on = shake
	game._open_looks()
	await _pause(0.3)
	var looks := _card_scroll(game.looks_sheet)
	var under := settings.scroll_vertical
	moved = await _finger_drag(looks, looks.get_global_rect().get_center(), -40.0)
	room = int(looks.get_v_scroll_bar().max_value - looks.get_v_scroll_bar().page)
	_expect(moved == mini(40, room) and settings.scroll_vertical == under, "card drag: a 40-point drag on Looks over Settings moves Looks %d points of %d and Settings %d" % [moved, room, settings.scroll_vertical - under])
	game.looks_sheet.visible = false
	game.settings_sheet.visible = false
	root.size = was
	await process_frame


func _card_scroll(sheet: Control) -> ScrollContainer:
	return sheet.find_children("*", "ScrollContainer", true, false)[0]


## Presses at `at`, drags `dy` points in 10-point steps a frame apart, holds, lets go, and
## returns how far the list moved under the finger, up counted as up
func _finger_drag(scroll: ScrollContainer, at: Vector2, dy: float) -> int:
	scroll.scroll_vertical = 0
	await process_frame
	var from := scroll.scroll_vertical
	_finger(at, true)
	var steps := int(absf(dy) / 10.0)
	for i in range(1, steps + 1):
		_finger(at + Vector2(0, dy * i / steps))
		await process_frame
	await _pause(0.15)
	var moved := scroll.scroll_vertical - from
	_finger(at + Vector2(0, dy), false)
	await _pause(0.4)
	# A hold before letting go leaves no glide
	return moved if scroll.scroll_vertical - from == moved else -1


## One mouse event at `at` in layout points, through the viewport as the screen sends it
func _finger(at: Vector2, press = null) -> void:
	var event: InputEventMouse
	if press == null:
		event = InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	else:
		event = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = press
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if press else 0
	event.position = root.get_final_transform() * at
	event.global_position = event.position
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## A stand-in for Google's SDK in ads.gd: a consent status the SDK kept, an update that
## succeeds or fails and may change it, a form that sets it when it closes, and ads that
## load at once, or wait while `hold` is set.
class FakeSdk:
	var status: int = ConsentInformation.ConsentStatus.UNKNOWN
	var update_fails := false
	var after_update := -1
	var form := false
	var after_form := -1
	var after_privacy := -1
	var hold := false
	var held := []
	var started := 0
	var loads := 0
	var destroyed := 0

	func consent_status() -> int:
		return status

	func form_available() -> bool:
		return form

	func update_consent(done: Callable, failed: Callable) -> void:
		if update_fails:
			failed.call()
			return
		if after_update >= 0:
			status = after_update
		done.call()

	func show_consent_form(done: Callable) -> void:
		if after_form >= 0:
			status = after_form
		done.call()

	func privacy_options_required() -> bool:
		return true

	func show_privacy_options(done: Callable) -> void:
		if after_privacy >= 0:
			status = after_privacy
		done.call()

	func start(done: Callable) -> void:
		started += 1
		done.call()

	func load_ad(_unit: String, loaded: Callable, _failed: Callable) -> void:
		loads += 1
		if hold:
			held.append(loaded)
		else:
			loaded.call(FakeAd.new(self))


class FakeAd:
	var sdk: FakeSdk

	func _init(from: FakeSdk) -> void:
		sdk = from

	func destroy() -> void:
		sdk.destroyed += 1


## An Ads node on a fake SDK, started as the game starts it
func _consent_ads(sdk: FakeSdk) -> Ads:
	var ads := Ads.new("", sdk)
	root.add_child(ads)
	return ads


## Ads start and load only when Google's consent tool allows ad requests (security audit
## 2026-11-04). Played on a fake SDK, since the plugin only runs on an iPhone.
func _check_ad_consent() -> void:
	var S := ConsentInformation.ConsentStatus
	_expect(Ads.may_request(S.OBTAINED) and Ads.may_request(S.NOT_REQUIRED) and not Ads.may_request(S.REQUIRED) and not Ads.may_request(S.UNKNOWN),
		"consent: ads may be requested only for OBTAINED or NOT_REQUIRED")
	var sdk := FakeSdk.new()
	sdk.update_fails = true
	var ads := _consent_ads(sdk)
	_expect(sdk.started == 0 and sdk.loads == 0 and ads.is_offered() and not ads.is_ready(),
		"consent: a new player whose consent check fails gets no SDK start and no ad")
	ads.load_ad()
	_expect(sdk.loads == 0, "consent: the card's Look for an ad loads nothing without consent")
	# The answer was only missing (no signal): coming back to the front asks again, and so
	# does the card, and an answer that allows ads starts them (QA 2026-11-04)
	sdk.update_fails = false
	sdk.after_update = S.REQUIRED
	ads.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_expect(sdk.started == 0 and sdk.status == S.REQUIRED, "consent: back at the front with the answer missing, the consent check runs again")
	sdk.status = S.UNKNOWN
	sdk.after_update = S.OBTAINED
	ads.load_ad()
	_expect(sdk.started == 1 and sdk.loads == 1 and ads.is_ready(), "consent: the card asks again, and an answer that allows ads loads one")
	ads.queue_free()
	sdk = FakeSdk.new()
	sdk.status = S.OBTAINED
	sdk.update_fails = true
	ads = _consent_ads(sdk)
	_expect(sdk.started == 1 and sdk.loads == 1 and ads.is_ready(),
		"consent: a returning player who consented before gets an ad when the check fails offline")
	ads.queue_free()
	sdk = FakeSdk.new()
	sdk.after_update = S.REQUIRED
	sdk.form = true
	sdk.after_form = S.OBTAINED
	ads = _consent_ads(sdk)
	_expect(sdk.started == 1 and ads.is_ready(), "consent: the EU form answered starts the ads after it closes")
	ads.queue_free()
	sdk = FakeSdk.new()
	sdk.after_update = S.REQUIRED
	sdk.form = true
	ads = _consent_ads(sdk)
	_expect(sdk.started == 0 and not ads.is_ready(), "consent: the EU form closed with an error and no answer starts nothing")
	ads.queue_free()
	sdk = FakeSdk.new()
	sdk.after_update = S.REQUIRED
	ads = _consent_ads(sdk)
	_expect(sdk.started == 0 and not ads.is_ready(), "consent: consent required with no form to show starts nothing")
	ads.queue_free()
	sdk = FakeSdk.new()
	sdk.after_update = S.NOT_REQUIRED
	ads = _consent_ads(sdk)
	_expect(sdk.started == 1 and sdk.loads == 1 and ads.is_ready(), "consent: where no consent is needed the ad loads")
	sdk.after_privacy = S.NOT_REQUIRED
	ads.show_privacy_options()
	_expect(sdk.destroyed == 1 and sdk.loads == 2 and ads.is_ready(),
		"consent: after the privacy choices close, the old ad is thrown away and a new one loads")
	sdk.after_privacy = S.REQUIRED
	ads.show_privacy_options()
	_expect(sdk.destroyed == 2 and sdk.loads == 2 and not ads.is_ready(),
		"consent: choices that no longer allow ads drop the loaded ad and load none")
	sdk.after_privacy = S.OBTAINED
	sdk.hold = true
	ads.show_privacy_options()
	_expect(sdk.loads == 3 and not ads.is_ready(), "consent: allowed again, a new ad starts loading")
	sdk.after_privacy = S.REQUIRED
	ads.show_privacy_options()
	sdk.held[0].call(FakeAd.new(sdk))
	_expect(sdk.destroyed == 3 and not ads.is_ready(), "consent: an ad that finishes loading after consent is taken back is thrown away")
	ads.queue_free()
	# The game with consent refused acts as an iPhone with no ad ready
	await _open(3, {})
	game.ads.free()
	sdk = FakeSdk.new()
	sdk.update_fails = true
	game.ads = Ads.new("", sdk)
	game.add_child(game.ads)
	game.egg = 2
	game.hearts = 1
	game._commit()
	await game.play(0, 0, 0)
	await _pause(3.0)
	_expect(game.card.visible and game.card_body.text.begins_with("No ad is ready right now.") and game.card_button.text == "Back to level 2"
		and game.card_cancel.text == "Look for an ad", "consent: without consent the out-of-hearts card says no ad is ready and offers the step back")
	game.card_cancel.pressed.emit()
	await _pause(0.5)
	_expect(game.card.visible and game.card_button.text == "Back to level 2" and sdk.loads == 0, "consent: Look for an ad still finds none, and asks Google for no ad")
	game.card_button.pressed.emit()
	await _pause(1.0)
	_expect(game.level_number == 2 and game.hearts == 1, "consent: the step back gives one heart on level 2")


const HOSTILE_DIR := "user://check-saves/hostile/"
## The player code in the mid-33 save the hostile checks start from
var hostile_id := ""


## Writes `text` as the save in a clean folder, with `backup` as settings.cfg.bak if given,
## and opens the game on it as a phone does
func _open_hostile(text: String, backup := "") -> String:
	DirAccess.make_dir_recursive_absolute(HOSTILE_DIR)
	for name in DirAccess.get_files_at(HOSTILE_DIR):
		DirAccess.remove_absolute(HOSTILE_DIR + name)
	var path := HOSTILE_DIR + "settings.cfg"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	if backup != "":
		file = FileAccess.open(path + ".bak", FileAccess.WRITE)
		file.store_string(backup)
		file.close()
	await _open_file(path)
	return path


## A version 2 save of the player in the middle of level 33, from the 1.1 save moved on
func _mid_33_v2() -> ConfigFile:
	await _open_hostile(FileAccess.get_file_as_string("res://tools/saves-v1/1.1-mid-33.cfg"))
	var save := ConfigFile.new()
	save.parse(game.files[0])
	return save


## Whether the game opened level 33 from its start, with the rest of the mid-33 save kept
func _fresh_33() -> bool:
	return game.level_number == 33 and game.state.power == game.level_start.hero and game.hero_at.is_empty() \
		and not game.state.cleared[0][0] and not game.state.cleared[0][1] and game.hearts == 2 and game.hero_kind == "girl" \
		and int(game.items.bomb) == 2 and game.player_id == hostile_id and game.files.size() > 0


## A save holding anything but plain data is refused before Godot's parser reads it, and
## handled like a damaged one: kept as .bad, then the backup or a new game. A save with a
## bad value inside the level in progress starts that level fresh and keeps the rest (security
## audit 2026-11-04). None of them may stop the game.
func _check_hostile_saves() -> void:
	var v2 := await _mid_33_v2()
	var good := v2.encode_to_text()
	hostile_id = v2.get_value("player", "id")
	_expect(SaveGuard.is_plain(good) and game.files.all(func(f): return SaveGuard.is_plain(f)),
		"hostile: every save the game writes passes the check")
	for f in DirAccess.get_files_at("res://tools/saves-v1/"):
		_expect(SaveGuard.is_plain(FileAccess.get_file_as_string("res://tools/saves-v1/" + f)), "hostile: the 1.x save %s passes the check" % f)
	var refused := {
		"an object": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=Object(RefCounted,\"script\":null)"),
		"an object with a space": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=Object (RefCounted)"),
		"an object inside a dictionary": good.replace("\"hint\": 1,", "\"hint\": Object(RefCounted),"),
		"a resource path": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=Resource(\"res://icon.svg\")"),
		"an ExtResource": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=ExtResource(\"1\")"),
		"a user:// path in a string": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=\"user://settings.cfg\""),
		"a Vector2": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=Vector2(1, 2)"),
		"a NodePath": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=^\"girl\""),
		"a bare & sign": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=&girl"),
		"a typed array": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=Array[Node]([])"),
		"two values on a line": good.replace("[hero]\n\nkind=\"girl\"", "[hero]\n\nkind=\"girl\" \"boy\""),
	}
	for what in refused:
		_expect(refused[what] != good and not SaveGuard.is_plain(refused[what]), "hostile: a save with %s is refused" % what)
	var huge := good + "\n[pad]\n\nx=\"%s\"\n" % "a".repeat(SaveGuard.MAX_BYTES)
	_expect(SaveGuard.is_plain(good + "\n[pad]\n\nx=\"aaaa\"\n") and SaveGuard.read("res://tools/saves-v1/1.1-new.cfg") != null,
		"hostile: plain extra data passes and a real file reads")
	# progress.hint = true on a progress without the key writes it as a StringName, which a
	# real 2.0 save may hold
	_expect(SaveGuard.is_plain(good.replace("\"hint\": true", "&\"hint\": true")) and good.contains("\"hint\": true"),
		"hostile: a StringName key, as the game itself can write, passes")
	# Refused with no backup: a new player, the file kept beside the save
	var path := await _open_hostile(refused["an object"])
	_expect(game.level_number == 1 and game.player_id != hostile_id and game.files.size() > 0 and SaveGuard.read(path) != null
		and FileAccess.get_file_as_string(path + ".bad") == refused["an object"],
		"hostile: an object in the save opens a new game, keeps the file as .bad, and writes a good save")
	# Refused with a good backup: the backup's game
	path = await _open_hostile(refused["a resource path"], good)
	_expect(game.level_number == 33 and game.state.power == 33200 and game.player_id == hostile_id and game.hero_kind == "girl"
		and FileAccess.get_file_as_string(path + ".bad") == refused["a resource path"],
		"hostile: a resource in the save falls back to the backup, which opens level 33 as it was")
	path = await _open_hostile(huge)
	_expect(game.level_number == 1 and FileAccess.file_exists(path + ".bad"), "hostile: a save over %d KB is refused" % (SaveGuard.MAX_BYTES / 1024))
	# A second refusal keeps the first refused file under a new name (QA 2026-11-04)
	var first := FileAccess.get_file_as_string(path + ".bad")
	var again := FileAccess.open(path, FileAccess.WRITE)
	again.store_string(refused["an ExtResource"])
	again.close()
	await _open_file(path)
	var older := Array(DirAccess.get_files_at(HOSTILE_DIR)).filter(func(n): return n.begins_with("settings.cfg.bad."))
	_expect(FileAccess.get_file_as_string(path + ".bad") == refused["an ExtResource"] and older.size() == 1
		and FileAccess.get_file_as_string(HOSTILE_DIR + older[0]) == first, "hostile: a second refused save keeps the first one as .bad.<time>")
	# Bad values inside the level in progress: level 33 starts fresh and the rest stays
	var progress: Dictionary = v2.get_value("progress", "level")
	var bad := {
		"now as a string": func(p): p.now = "now",
		"cleared as a number": func(p): p.now.cleared = 7,
		"a room as a string": func(p): p.now.cleared[0][0] = "yes",
		"power as a string": func(p): p.now.power = "33200",
		"power as an array": func(p): p.now.power = [1],
		"tower out of range": func(p): p.now.tower = 6,
		"the hero in no room": func(p): p.now.hero_at = { "t": 7, "f": 3 },
		"hero_at as an array": func(p): p.now.hero_at = [0, 1],
		"a door in no room": func(p): p.now.doors = { "6,0": 1 },
		"a door key that is not a room": func(p): p.now.doors = { "a,b": 0 },
		"too few towers": func(p): p.now.cleared = [[true, true, false]],
		"a tower too tall": func(p): p.now.cleared[0] = [true, true, false, false, false],
		"60 towers": func(p): p.now.cleared = range(60).map(func(_t): return [false, false]),
		"spent as an array": func(p): p.spent = [1],
		"spent of an unknown power-up": func(p): p.spent = { "gold": 1 },
		"a spent count as a string": func(p): p.spent = { "hint": "1" },
		"hint as a string": func(p): p.hint = "true",
		"id as a string": func(p): p.id = "647944019",
		"the level as a string": func(p): p.level = "33",
		"the level as an array": func(p): p.level = [33],
		"level 5000": func(p): p.level = 5000,
	}
	for what in bad:
		var copy: Dictionary = progress.duplicate(true)
		bad[what].call(copy)
		var save := ConfigFile.new()
		save.parse(good)
		save.set_value("progress", "level", copy)
		path = await _open_hostile(save.encode_to_text())
		var kept_file := FileAccess.file_exists(path + ".bad")
		if what in ["the level as a string", "the level as an array", "level 5000"]:
			# The level number itself is bad: the highest level opened, 33 here, from its start
			_expect(_fresh_33() and kept_file, "hostile: %s opens level 33 from its start, keeps the rest and the file" % what)
		else:
			_expect(_fresh_33() and kept_file and int(game.kept.progress.now.power) == game.level_start.hero,
				"hostile: %s starts level 33 fresh, keeps the rest of the save and the file" % what)
	# Wrong types and long lists elsewhere in the save
	var save := ConfigFile.new()
	save.parse(good)
	save.set_value("chests", "opened", range(5000).map(func(n): return n))
	save.set_value("story", "owed", range(2000).map(func(n): return "x%d" % n))
	save.set_value("tips", "taught", range(3000).map(func(n): return [n]))
	save.set_value("items", "owned", { "bomb": 1e300, "hint": -5, "rewind": "9", "shockwave": [1] })
	save.set_value("progress", "hearts", "3")
	save.set_value("egg", "cracks", 1e300)
	save.set_value("feel", "sound", "loud")
	save.set_value("feel", "labels", "huge")
	save.set_value("hero", "kind", "dragon")
	save.set_value("player", "id", "<script>")
	save.set_value("looks", "outfit", ["gold"])
	save.set_value("crowns", "mine", { "33": "big", "34": 1e300 })
	save.set_value("climb", "highest", -4)
	path = await _open_hostile(save.encode_to_text())
	_expect(game.level_number == 33 and game.state.power == 33200 and game.opened_chests.size() <= 1000 and game.owed.size() <= 32
		and game.taught.is_empty() and int(game.items.bomb) == 99999 and int(game.items.hint) == 0 and game.hearts == 3 and game.egg == game.EGG_CRACKS
		and game.sound_volume == 1.0 and game.label_style == "icons" and game.hero_kind == "" and game.player_id.length() == 8 and game.player_id != "<script>"
		and game.outfit == "knight" and game.climb_highest >= 1, "hostile: wrong types and long lists elsewhere fall back or are cut, and level 33 opens as it was")
