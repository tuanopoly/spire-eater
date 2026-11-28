## Writes real version 1 saves, the ones 1.0 and 1.1 players have on their phones, into
## tools/saves-v1/, for check_saves.gd to open in 2.0. It runs the old game's own main.gd,
## changed only to write its save to a file here, keep away from any old "Tower Climb"
## save on this computer and take no options from the command line. So the files are what
## the old _save() writes, key for key. Made on 2026-10-29 before save version 2:
##
##   git show d9f12a4~1:godot/scripts/main.gd > main-1.0.gd   # the code of 1.0.0
##   git show eb83853:godot/scripts/main.gd > main-1.1.gd     # the code of 1.1.0
##   godot --headless --path godot --script tools/make_v1_saves.gd -- --source=main-1.0.gd --name=1.0
##   godot --headless --path godot --script tools/make_v1_saves.gd -- --source=main-1.1.gd --name=1.1
##
## The paths after --source are Windows paths. It writes five players for each version:
## new, mid-33, egg-ready, no-hearts and second-climb.
extends SceneTree

const OUT := "res://tools/saves-v1/"

var source := ""
var version := ""
var game: Node
var sample := ""


func _init() -> void:
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts[0] == "source":
			source = parts[1]
		elif parts[0] == "name":
			version = parts[1]
	_run.call_deferred()


func _run() -> void:
	if source == "" or version == "" or not FileAccess.file_exists(source):
		printerr("give --source=PATH to an old main.gd and --name=1.0 or 1.1")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	await _new_player()
	await _mid_33()
	await _egg_ready()
	await _no_hearts()
	await _second_climb()
	quit()


func _pause(seconds: float) -> void:
	await create_timer(seconds).timeout


## The old main.gd, saving to tools/saves-v1/NAME-CASE.cfg, as a game on `level`. `ad`
## fakes an ad for 1.1, which 1.0 ignores.
func _open(case: String, level: int, more := {}) -> void:
	if is_instance_valid(game):
		game.free()
	sample = ProjectSettings.globalize_path(OUT + "%s-%s.cfg" % [version, case])
	for end in ["", ".tmp", ".bak", ".bad"]:
		if FileAccess.file_exists(sample + end):
			DirAccess.remove_absolute(sample + end)
	var code := FileAccess.get_file_as_string(source)
	var options := { "mute": "", "level": str(level) }
	options.merge(more)
	for swap in [
		['const SETTINGS := "user://settings.cfg"', 'const SETTINGS := "%s"' % sample],
		["func _move_old_save() -> void:\n", "func _move_old_save() -> void:\n\treturn\n"],
		["func _read_args() -> void:\n", "func _read_args() -> void:\n\targs = %s\n\treturn\n" % var_to_str(options)],
	]:
		if not code.contains(swap[0]):
			printerr("the old main.gd has no %s" % swap[0])
			quit(1)
			return
		code = code.replace(swap[0], swap[1])
	var script := GDScript.new()
	script.source_code = code
	if script.reload() != OK:
		printerr("the old main.gd does not compile")
		quit(1)
		return
	game = script.new()
	root.add_child(game)
	await _pause(1.4)


func _done(case: String) -> void:
	await _pause(0.3)
	game.free()
	for end in [".tmp", ".bak", ".bad"]:
		if FileAccess.file_exists(sample + end):
			DirAccess.remove_absolute(sample + end)
	print("%s %s: %s" % [version, case, "written" if FileAccess.file_exists(sample) else "MISSING"])


## Opened the game once and has not picked a hero yet.
func _new_player() -> void:
	await _open("new", 1)
	await _done("new")


## The girl, at level 33 with two rooms taken and a Hint up, settings changed, three chests
## opened on earlier levels, the first story scenes seen, one heart lost and one crack in
## the egg.
func _mid_33() -> void:
	await _open("mid-33", 33)
	game.hero_kind = "girl"
	game.shake_on = false
	game.vibrate_on = false
	game.label_style = "plates"
	game.sound_volume = 0.5
	game.music_volume = 0.3
	game.swiped = true
	for id in ["hint", "rewind", "bomb"]:
		game.taught[id] = true
	game.items = { "hint": 2, "rewind": 1, "bomb": 2, "shockwave": 1 }
	for n in [8, 12, 22]:
		game.opened_chests[n] = true
	for key in ["intro", "24", "25"]:
		game.story_seen[key] = true
	game.egg = 1
	game.hearts = 2
	game._commit()
	for i in 2:
		var move: Dictionary = Rules.next_move(game.state)
		await game.play(move.t, move.f, move.side)
	game._use_hint()
	await _done("mid-33")


## At the start of level 40 with the egg ready to open.
func _egg_ready() -> void:
	await _open("egg-ready", 40, { "hero": "boy", "egg": "3" })
	game.items = { "hint": 4, "rewind": 3, "bomb": 2, "shockwave": 1 }
	for key in ["intro", "24", "25"]:
		game.story_seen[key] = true
	game._commit()
	await _done("egg-ready")


## Lost the last heart on level 12 and closed the game on the out-of-hearts card, with an
## ad ready on 1.1. The save holds no hearts.
func _no_hearts() -> void:
	await _open("no-hearts", 12, { "hero": "boy", "ad": "ready", "calm": "" })
	game.hearts = 1
	game.egg = 2
	game.story_seen["intro"] = true
	game._commit()
	# The first room of level 12 that kills him
	var killer := {}
	for f in game.state.level.towers[0].size():
		var options: Array = Rules.options_of(game.state.level.towers[0][f])
		for side in options.size():
			if killer.is_empty() and Rules.apply_cell(game.state.power, options[side], 0) < 0:
				killer = { "f": f, "side": side }
	await game.play(0, killer.f, killer.side)
	await _pause(3.0)
	await _done("no-hearts")


## Beat level 100, saw its scene and the ending, and climbs again: now at level 3 of the
## second climb, with level 2's chest taken this climb.
func _second_climb() -> void:
	await _open("second-climb", 100, { "hero": "girl", "calm": "" })
	for key in ["intro", "24", "25", "49", "50", "74", "75", "99"]:
		game.story_seen[key] = true
	for n in [8, 12, 22, 60, 90]:
		game.opened_chests[n] = true
	game._commit()
	Rules.shockwave(game.state)
	game._record_win()
	# Scene 100 skipped, then Climb again on the ending
	game.story_seen["100"] = true
	game.owed.erase("100")
	game.owed.erase("ending")
	game._commit()
	for n in [1, 2]:
		game.level_number = n
		game.load_level()
		await _pause(0.2)
		if n == 2:
			game.opened_chests[2] = true
		Rules.shockwave(game.state)
		game._record_win()
	await _done("second-climb")
