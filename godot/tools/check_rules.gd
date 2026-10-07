## Checks the power-up rules against the web game. For every level it prints what the Bomb
## and the Shockwave would leave the hero with at the start, then plays the level by taking
## the Hint every move and prints whether that wins and how many of its chests it took on
## the way, which must be all of them (QA 2026-10-03, #2). `scripts/check-godot-rules.mjs` in the
## folder above prints the same lines from rules.js, and the two outputs must match.
##
##   godot --headless --path godot --script tools/check_rules.gd > godot.txt
##   node scripts/check-godot-rules.mjs > web.txt
extends SceneTree


func _init() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	levels.append(JSON.parse_string(FileAccess.get_file_as_string("res://data/test-level.json")))
	for n in levels.size():
		var level := Rules.level_from_json(levels[n])
		var bomb := Rules.plan_tower(Rules.create_state(level))
		var wave := Rules.plan_level(Rules.create_state(level))
		var state := Rules.create_state(level)
		var moves := 0
		var start := Time.get_ticks_msec()
		while not state.won and not state.dead:
			var move := Rules.next_move(state)
			if move.is_empty():
				break
			Rules.enter(state, move.t, move.f, move.side)
			moves += 1
		var chests := 0
		var taken := 0
		for t in level.towers.size():
			for f in level.towers[t].size():
				if level.towers[t][f].kind == "chest":
					chests += 1
					if state.cleared[t][f]:
						taken += 1
		print("%d bomb=%d wave=%d hints=%s chests=%d/%d" % [n + 1, bomb.after, wave.after, "win" if state.won else "LOST", taken, chests])
		if Time.get_ticks_msec() - start > 1500:
			printerr("level %d: hints took %d ms" % [n + 1, Time.get_ticks_msec() - start])
	quit()
