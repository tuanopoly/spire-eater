## Checks each level's best power, the crown's target (design/crowns-and-outfits-v1.md).
## `scripts/export-godot.mjs` in the folder above works it out with the web game's rules
## and writes it into levels.json as `best`, with `best_order`. For every level this plays
## `best_order` through Rules.enter from a fresh start and expects a win at exactly `best`.
## Then its own search, over every order and door with Godot's rules, expects no win to
## end higher. So the best is reachable in this game and nothing beats it.
##
##   godot --headless --path godot --script tools/check_best.gd
##
## Prints one line per level and "all passed", or the failures, and exits 1 on a failure.
extends SceneTree


func _init() -> void:
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	var failures := 0
	var start := Time.get_ticks_msec()
	for n in levels.size():
		var data: Dictionary = levels[n]
		var problem := ""
		if not data.has("best") or not data.has("best_order"):
			problem = "no best power in levels.json; run node scripts/export-godot.mjs"
		else:
			var best := int(data.best)
			var level := Rules.level_from_json(data)
			var state := Rules.create_state(level)
			for move in data.best_order:
				var result := Rules.enter(state, int(move[0]), int(move[1]), int(move[2]))
				if not result.ok or result.died:
					problem = "best_order move %s is not open or kills him" % [move]
					break
			if problem == "" and not state.won:
				problem = "best_order does not win"
			elif problem == "" and state.power != best:
				problem = "best_order wins at %d, not %d" % [state.power, best]
			if problem == "":
				var top := _highest(level)
				if top != best:
					problem = "a search finds %d as the best, not %d" % [top, best]
		if problem == "":
			print("ok    %d best %d" % [n + 1, int(data.best)])
		else:
			print("FAIL  %d %s" % [n + 1, problem])
			failures += 1
	print("all passed in %d ms" % (Time.get_ticks_msec() - start) if failures == 0 else "%d failed" % failures)
	quit(1 if failures > 0 else 0)


## The highest power any winning order ends with, or -1 if none wins. Chests are not moves
## and change nothing, so the search leaves them out, as the Hint's does.
func _highest(level: Dictionary) -> int:
	var cells := []
	for t in level.towers.size():
		for f in level.towers[t].size():
			var cell: Dictionary = level.towers[t][f]
			if cell.kind != "chest":
				var options := Rules.options_of(cell)
				cells.append({ "t": t, "options": options, "sorcerer": options.any(func(o): return o.kind == "sorcerer") })
	return _walk(cells, 0, level.hero, level.towers.size() - 1, {})


func _walk(cells: Array, mask: int, power: int, last: int, memo: Dictionary) -> int:
	if mask == (1 << cells.size()) - 1:
		return power
	var key := "%d:%d" % [mask, power]
	if memo.has(key):
		return memo[key]
	var t := -1
	for i in cells.size():
		if not (mask & (1 << i)):
			t = cells[i].t
			break
	var moves := 0
	for i in cells.size():
		if mask & (1 << i) and cells[i].t == t:
			moves += 1
	var best := -1
	for i in cells.size():
		if mask & (1 << i) or cells[i].t != t:
			continue
		for cell in cells[i].options:
			var next := Rules.apply_cell(power, cell, moves)
			if next < 0:
				continue
			if cell.kind == "boss" and t == last:
				best = maxi(best, next)
				continue
			var taken := mask | (1 << i)
			var sorcerers := 0
			for j in cells.size():
				if not (taken & (1 << j)) and cells[j].t == t and cells[j].sorcerer:
					sorcerers += 1
			best = maxi(best, _walk(cells, taken, Rules.robbed(next, sorcerers), last, memo))
	memo[key] = best
	return best
