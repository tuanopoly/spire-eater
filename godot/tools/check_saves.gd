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
	await _check_egg()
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
func _read_args() -> void:
	args = { "nosave": "", "mute": "", "calm": "", "level": str(level), "hero": "boy" }
func _load_save() -> void:
	super()
	if not saved.is_empty():
		items = saved.items.duplicate()
		for n in saved.opened:
			opened_chests[int(n)] = true
		progress = saved.progress.duplicate(true)
		hearts = saved.hearts
		for key in saved.seen:
			story_seen[key] = true
		owed = saved.owed.duplicate()
		egg = saved.get("egg", 0)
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
	_expect(chest >= 0 and not game.opened_chests.has(level), "%s: level %d has a closed chest in tower 1" % [id, level])
	game.saves.clear()
	await game.call("_use_" + id)
	var during: Array = game.saves.duplicate()
	var after: Dictionary = game.kept.duplicate(true)
	_expect(int(after.items[id]) == 0 and int(after.items.rewind) == 1 and after.opened.has(level),
		"%s: after it, the %s is spent and the chest paid one Rewind" % [id, id])
	for saved in [before] + during:
		var whole_before: bool = int(saved.items[id]) == 1 and int(saved.items.rewind) == 0 and not saved.opened.has(level)
		var whole_after: bool = int(saved.items[id]) == 0 and int(saved.items.rewind) == 1 and saved.opened.has(level)
		_expect(whole_before or whole_after, "%s: a save holds all of the blast or none: %s" % [id, JSON.stringify(saved.items)])
	# Reopen from the state before and blast again: one Rewind, never two
	await _open(level, before)
	await game.call("_use_" + id)
	_expect(int(game.kept.items.rewind) == 1 and int(game.kept.items[id]) == 0,
		"%s: reopened before the blast and blasted again, the chest pays once" % id)
	# The half save the old game wrote mid-blast: chest paid, board and power-up as before.
	# Blasting again from it must not pay the chest a second time.
	var half: Dictionary = before.duplicate(true)
	half.opened = [level]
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
		var paid: bool = saved.opened.has(12)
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
	var egg_before: int = game.egg
	game._record_win()
	_expect(game.egg == egg_before, "hearts: a win after a refill does not crack the egg")


## A level won with every heart cracks the egg once, a lost heart mends it unless it is
## ready, and opening it saves the prize and the empty egg together.
func _check_egg() -> void:
	await _open(3, {})
	for n in [3, 4]:
		game.level_number = n
		game.progress = { "level": n }
		game.hearts = game.HEARTS
		game._record_win()
	_expect(int(game.kept.egg) == 2, "egg: two clean wins crack it twice")
	game._lose_heart()
	_expect(int(game.kept.egg) == 0, "egg: a lost heart mends it")
	for n in [5, 6, 7]:
		game.level_number = n
		game.progress = { "level": n }
		game.hearts = game.HEARTS
		game._record_win()
		game._record_win()
	_expect(int(game.kept.egg) == 3, "egg: three clean wins make it ready, a second record of a win does not count")
	game._lose_heart()
	_expect(int(game.kept.egg) == 3, "egg: a ready egg stays ready after a lost heart")
	var before: int = game.items.values().reduce(func(a, b): return a + b)
	game.saves.clear()
	await game._open_egg()
	var saved: Dictionary = game.saves[0]
	var after: int = saved.items.values().reduce(func(a, b): return a + b)
	_expect(int(saved.egg) == 0 and after - before >= 1 and after - before <= 3, "egg: opening it saves one to three more power-ups and an empty egg at once")
