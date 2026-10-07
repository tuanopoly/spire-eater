## Checks that the numbers never lie. It walks every position a player can reach on every
## level and, at each one, reads the hero's number against every fight, mirror and curse
## the way the screen shows them. A fight he loses must never show him the bigger number,
## a fight he wins must show him the bigger number, and two different numbers must never
## read the same.
##
##   godot --headless --path godot --script tools/check_numbers.gd
extends SceneTree

const SAMPLES := [
	[950, 3, "950"], [9999, 3, "9999"], [12_345, 3, "12.3K"], [110_000, 3, "110K"],
	[110_660, 3, "110K"], [110_660, 4, "110.6K"], [110_660, 6, "110660"], [3_100_000, 3, "3.1M"],
	[3_129_999, 3, "3.12M"], [1_236_796_000_000, 3, "1.23T"], [1_280_000_000_000, 3, "1.28T"],
	[2_000_000_000, 3, "2B"], [1_050_000_000_000_000, 3, "1050T"],
]

var states := 0
var problems: Array = []
var by_digits := {}
var longest := ""


func _init() -> void:
	for s in SAMPLES:
		var got := Rules.format_power(s[0], s[1])
		if got != s[2]:
			problems.append("format_power(%d, %d) gave %s, not %s" % [s[0], s[1], got, s[2]])
	var levels: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/levels.json"))
	for n in levels.size():
		_walk(n + 1, Rules.create_state(Rules.level_from_json(levels[n])), {})
	print("%d positions, digits used %s, longest number %s" % [states, by_digits, longest])
	for p in problems.slice(0, 20):
		print(p)
	print("%d problems" % problems.size())
	quit(1 if problems else 0)


func _walk(n: int, state: Dictionary, seen: Dictionary) -> void:
	if state.won or state.dead:
		return
	var key := "%d|%d|%s" % [state.tower, state.power, state.cleared]
	if seen.has(key):
		return
	seen[key] = true
	states += 1
	var t: int = state.tower
	var moves := Rules.moves_in(state, t)
	var digits := Rules.digits_for(state.power, Rules.compared_values(state))
	by_digits[digits] = by_digits.get(digits, 0) + 1
	var hero := Rules.format_hero(state.power, digits)
	for f in state.level.towers[t].size():
		if state.cleared[t][f]:
			continue
		var options := Rules.options_of(state.level.towers[t][f])
		for side in options.size():
			var cell: Dictionary = options[side]
			_judge(n, state.power, hero, cell, moves, digits)
			var next := Rules.copy_state(state)
			Rules.enter(next, t, f, side)
			_walk(n, next, seen)


func _judge(n: int, power: int, hero: String, cell: Dictionary, moves: int, digits: int) -> void:
	var value: int
	if cell.kind == "grower":
		value = Rules.grown_value(cell, moves)
	elif cell.kind in Rules.HOSTILE or cell.kind in ["mirror", "curse"]:
		value = cell.value
	else:
		return
	var shown := Rules.format_power(value, digits)
	if shown.length() > longest.length():
		longest = shown
	var bad := ""
	if value != power and shown == hero:
		bad = "reads the same"
	elif cell.kind != "mirror":
		# A fight and a curse both kill him unless he is bigger
		var wins := power > value
		if wins != (_read(hero) > _read(shown)):
			bad = "wins" if wins else "loses"
	if bad != "":
		problems.append("level %d: hero %d (%s) against %s %d (%s) %s" % [n, power, hero, cell.kind, value, shown, bad])


func _read(text: String) -> float:
	var scale := { "K": 1e3, "M": 1e6, "B": 1e9, "T": 1e12 }
	var last := text.right(1)
	return float(text.left(-1)) * scale[last] if scale.has(last) else float(text)
