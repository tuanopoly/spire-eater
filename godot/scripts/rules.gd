## The game rules, ported from src/game/rules.js. No drawing here.
##
## A level is { hero, towers }. `towers` is a list of towers, each a list of floors from
## bottom to top, and a floor holds one cell such as { kind = "enemy", value = 19000 }.
## src/game/rules.js explains every kind. Powers are 64-bit ints, exact to 9.2 quintillion.
class_name Rules

const HOSTILE := ["enemy", "boss", "grower", "sorcerer"]
## The word for a chest's power-up when it opens: the power-up buttons' own names, so a
## chest's WAVE is the button's Wave. The web game's chests still say SHOCKWAVE. A closed
## chest no longer says it (design/mystery-chests-v1.md, Tuan on 2026-10-30: "I don't want
## the chest to show what's in it").
const CHEST_LABELS := { "hint": "HINT", "rewind": "REWIND", "bomb": "BOMB", "shockwave": "WAVE" }


## JSON numbers arrive as floats. Turns every value back into an int.
static func level_from_json(data: Dictionary) -> Dictionary:
	var towers := []
	for floors in data.towers:
		var tower := []
		for cell in floors:
			tower.append(_cell_from_json(cell))
		towers.append(tower)
	return { "hero": int(data.hero), "towers": towers }


static func _cell_from_json(cell: Dictionary) -> Dictionary:
	var out := cell.duplicate()
	if cell.has("value"):
		out.value = int(cell.value)
	if cell.has("options"):
		out.options = cell.options.map(_cell_from_json)
	return out


static func robbed(power: int, sorcerers: int) -> int:
	for i in sorcerers:
		power -= power / 10
	return power


static func options_of(cell: Dictionary) -> Array:
	return cell.options if cell.kind == "fork" else [cell]


static func grown_value(cell: Dictionary, moves: int) -> int:
	return cell.value * (1 << moves)


## The power after entering `cell`, or -1 if the hero dies.
static func apply_cell(power: int, cell: Dictionary, moves := 0) -> int:
	match cell.kind:
		"enemy", "boss", "sorcerer":
			return power + cell.value if power > cell.value else -1
		"grower":
			var value := grown_value(cell, moves)
			return power + value if power > value else -1
		"potion":
			return power + cell.value
		"mult":
			return power * cell.value
		"curse":
			var next: int = power - cell.value
			return next if next > 0 else -1
		"halve":
			return (power + 1) / 2
		"mirror":
			return cell.value
		"chest":
			return power
	push_error("unknown cell kind %s" % cell.kind)
	return -1


static func create_state(level: Dictionary) -> Dictionary:
	var cleared := []
	for floors in level.towers:
		cleared.append(floors.map(func(cell): return cell.kind == "chest" and cell.get("opened", false)))
	return { "level": level, "power": level.hero, "cleared": cleared, "doors": {}, "tower": 0, "dead": false, "won": false }


static func is_open(state: Dictionary, t: int, f: int) -> bool:
	return not state.dead and not state.won and t == state.tower and not state.cleared[t][f]


## How many rooms of tower t are cleared, which is how many times its growers have doubled.
static func moves_in(state: Dictionary, t: int) -> int:
	var n := 0
	var floors: Array = state.level.towers[t]
	for f in floors.size():
		if state.cleared[t][f] and floors[f].kind != "chest":
			n += 1
	return n


static func sorcerers_in(state: Dictionary, t: int) -> int:
	var n := 0
	var floors: Array = state.level.towers[t]
	for f in floors.size():
		if not state.cleared[t][f] and options_of(floors[f]).any(func(o): return o.kind == "sorcerer"):
			n += 1
	return n


static func _is_final_blow(level: Dictionary, t: int, cell: Dictionary) -> bool:
	return cell.kind == "boss" and t == level.towers.size() - 1


## Enters floor f of tower t, through door `side` on a fork. Changes `state` and returns
## { ok, cell, before, after, drained, died, tower_cleared, won }, as enter() in rules.js.
static func enter(state: Dictionary, t: int, f: int, side := 0) -> Dictionary:
	if not is_open(state, t, f):
		return { "ok": false }
	var options := options_of(state.level.towers[t][f])
	var cell: Dictionary = options[side] if side < options.size() else options[0]
	var before: int = state.power
	var chest: bool = cell.kind == "chest"
	var after := before if chest else apply_cell(before, cell, moves_in(state, t))
	if after < 0:
		state.dead = true
		return { "ok": true, "cell": cell, "before": before, "after": before, "died": true }
	state.power = after
	state.cleared[t][f] = true
	if options.size() > 1:
		state.doors["%d,%d" % [t, f]] = side
	var final_blow := _is_final_blow(state.level, t, cell)
	var drained := 0 if chest or final_blow else after - robbed(after, sorcerers_in(state, t))
	state.power -= drained
	var tower_cleared: bool = state.cleared[t].all(func(c): return c)
	if final_blow or (tower_cleared and t == state.level.towers.size() - 1):
		state.won = true
	elif tower_cleared:
		state.tower = t + 1
	var item: String = cell.item if chest and not cell.get("opened", false) else ""
	return { "ok": true, "cell": cell, "before": before, "after": state.power, "drained": drained, "item": item, "died": false, "tower_cleared": tower_cleared, "won": state.won }


## 950, 12.4K, 3.12M, 2.5B, 1.1T: `digits` significant digits, always rounded down, so a
## bigger number never reads smaller. A number that `digits` would cut is shown whole.
static func format_power(n: int, digits := 3) -> String:
	var whole := str(n)
	if n < 10_000 or digits >= whole.length():
		return whole
	for unit in [[1_000_000_000_000, "T"], [1_000_000_000, "B"], [1_000_000, "M"], [1_000, "K"]]:
		if n >= unit[0]:
			var head := str(n / unit[0])
			var tail := str(n % unit[0]).pad_zeros(str(unit[0]).length() - 1)
			tail = tail.left(maxi(digits - head.length(), 0)).rstrip("0")
			return head + ("." + tail if tail != "" else "") + unit[1]
	return whole


static func format_hero(n: int, digits := 3) -> String:
	return format_power(n, digits)


## The fewest digits, three or more, that keep the hero's number from looking the same as
## any number he is weighed against when the two are not the same. Both are rounded down
## the same way, so a fight he loses can never show him the bigger number. On level 94
## two digits made 1,236,796,000,000 read 1.23T against a brute's 1.2T, and the brute won.
static func digits_for(power: int, values: Array) -> int:
	var digits := 3
	while true:
		var hero := format_power(power, digits)
		if values.all(func(v: int): return v == power or format_power(v, digits) != hero):
			return digits
		digits += 1
	return digits


## The numbers on a level's rooms that a player weighs against the hero's: every fight,
## the mirror's new power and the curse that kills him if it is not smaller.
static func compared_values(state: Dictionary) -> Array:
	var values := []
	for t in state.level.towers.size():
		var moves := moves_in(state, t) if t == state.tower else 0
		for f in state.level.towers[t].size():
			if state.cleared[t][f]:
				continue
			for cell in options_of(state.level.towers[t][f]):
				if cell.kind == "grower":
					values.append(grown_value(cell, moves))
				elif cell.kind in HOSTILE or cell.kind in ["mirror", "curse"]:
					values.append(cell.value)
	return values


static func cell_label(cell: Dictionary, moves := 0, digits := 3) -> String:
	match cell.kind:
		"enemy", "boss", "sorcerer":
			return format_power(cell.value, digits)
		"grower":
			return format_power(grown_value(cell, moves), digits)
		"potion":
			return "+" + format_power(cell.value)
		"mult":
			return "×%d" % cell.value
		"curse":
			return "−" + format_power(cell.value, digits)
		"halve":
			return "÷2"
		"mirror":
			return "=" + format_power(cell.value, digits)
		"chest":
			return "" if cell.get("opened", false) else "?"
	return ""


# ---------- power-ups, ported from rules.js and shop.js ----------

## The four power-ups, in the order the bottom bar shows them, and what a new player owns.
const ITEMS := ["hint", "rewind", "bomb", "shockwave"]
const STARTER_ITEMS := { "hint": 1, "rewind": 1, "bomb": 1, "shockwave": 0 }
const BOSS_HINT := "Boss level. Power-ups are locked. Just you and three hearts."


## Levels 25, 50, 75 and 100, where the power-ups are locked.
static func is_boss_level(n: int) -> bool:
	return n > 0 and n % 25 == 0


## A copy of the parts of a state that moves change, for a Rewind and for planning ahead.
static func copy_state(state: Dictionary) -> Dictionary:
	var out := state.duplicate()
	out.cleared = state.cleared.map(func(row): return row.duplicate())
	out.doors = state.doors.duplicate()
	return out


## The level with its chests open and empty, as on a try after the one that took them.
## `which` lists the chests to open by index, counting the level's chests from 0, towers
## left to right and floors bottom to top. Without it, every chest opens.
static func open_chests(level: Dictionary, which = null) -> Dictionary:
	var towers := []
	var index := 0
	for floors in level.towers:
		var tower := []
		for cell in floors:
			var out: Dictionary = cell
			if cell.kind == "chest":
				if which == null or index in which:
					out = cell.duplicate()
					out.opened = true
				index += 1
			tower.append(out)
		towers.append(tower)
	return { "hero": level.hero, "towers": towers }


## What the Bomb does to the rest of the current tower, without changing anything. Enemies
## die however strong and give their power, growers count as taken last, potions and
## multipliers are collected with multipliers last, traps break, chests open, a mirror counts
## only when it raises the hero, and a fork takes whichever door ends higher.
## Returns { rooms: [{ f, side, cell, effect }], after }, effect "kill", "take" or "break",
## or {} when the tower has nothing left.
static func plan_tower(state: Dictionary) -> Dictionary:
	if state.dead or state.won:
		return {}
	var t: int = state.tower
	var moves := moves_in(state, t)
	var floors := []
	var forks := []
	for f in state.level.towers[t].size():
		if not state.cleared[t][f]:
			var options := options_of(state.level.towers[t][f])
			if options.size() > 1:
				forks.append(floors.size())
			floors.append({ "f": f, "options": options })
	if floors.is_empty():
		return {}
	var best := {}
	for combo in 1 << forks.size():
		var picked := []
		for i in floors.size():
			var side := 0
			if floors[i].options.size() > 1:
				side = (combo >> forks.find(i)) & 1
			picked.append({ "f": floors[i].f, "side": side, "cell": floors[i].options[side] })
		var mirror := 0
		for r in picked:
			if r.cell.kind == "mirror":
				mirror = maxi(mirror, r.cell.value)
		var after: int = maxi(state.power, mirror)
		var growers := []
		var counted := 0
		for r in picked:
			var kind: String = r.cell.kind
			if kind != "chest":
				counted += 1
			if kind == "grower":
				growers.append(r.cell)
			elif kind in HOSTILE or kind == "potion":
				after += r.cell.value
		growers.sort_custom(func(a, b): return a.value > b.value)
		for i in growers.size():
			after += grown_value(growers[i], moves + counted - 1 - i)
		for r in picked:
			if r.cell.kind == "mult":
				after *= r.cell.value
		if best.is_empty() or after > best.after:
			var used_mirror := false
			for r in picked:
				var kind: String = r.cell.kind
				if kind in HOSTILE:
					r.effect = "kill"
				elif kind in ["potion", "mult", "chest"]:
					r.effect = "take"
				elif kind == "mirror" and mirror > state.power and r.cell.value == mirror and not used_mirror:
					r.effect = "take"
					used_mirror = true
				else:
					r.effect = "break"
			best = { "rooms": picked, "after": after }
	return best


static func _apply_tower_plan(state: Dictionary, plan: Dictionary) -> void:
	var t: int = state.tower
	state.power = plan.after
	for r in plan.rooms:
		state.cleared[t][r.f] = true
		if options_of(state.level.towers[t][r.f]).size() > 1:
			state.doors["%d,%d" % [t, r.f]] = r.side
	if t == state.level.towers.size() - 1:
		state.won = true
	else:
		state.tower = t + 1


## Whether the rooms a plan blasts are all chests, which a Bomb is wasted on.
static func only_chests(rooms: Array) -> bool:
	return rooms.all(func(r): return r.cell.kind == "chest")


## The Bomb: clears the current tower. Returns { ok, t, rooms, before, after, won }. A
## tower with only its chest left is refused, since a tap takes the chest for free (QA
## 2026-10-03, #24).
static func bomb(state: Dictionary) -> Dictionary:
	var plan := plan_tower(state)
	if plan.is_empty() or only_chests(plan.rooms):
		return { "ok": false }
	var t: int = state.tower
	var before: int = state.power
	_apply_tower_plan(state, plan)
	return { "ok": true, "t": t, "rooms": plan.rooms, "before": before, "after": state.power, "tower_cleared": true, "won": state.won }


## What the Shockwave does: the way the Bomb takes through every tower left, one after
## another. Returns { towers: [{ t, rooms }], after }, or {} when the level is over.
static func plan_level(state: Dictionary) -> Dictionary:
	var sim := copy_state(state)
	var towers := []
	var plan := plan_tower(sim)
	while not plan.is_empty():
		towers.append({ "t": sim.tower, "rooms": plan.rooms })
		_apply_tower_plan(sim, plan)
		plan = plan_tower(sim)
	return {} if towers.is_empty() else { "towers": towers, "after": sim.power }


## The Shockwave: clears the rest of the level, which wins it.
static func shockwave(state: Dictionary) -> Dictionary:
	var plan := plan_level(state)
	if plan.is_empty():
		return { "ok": false }
	var before: int = state.power
	for tower in plan.towers:
		_apply_tower_plan(state, plan_tower(state))
	return { "ok": true, "towers": plan.towers, "before": before, "after": state.power, "tower_cleared": true, "won": state.won }


## The Hint: the first room of a winning order from here, as { t, f, side }, or {} if no
## order wins. Chests are not moves, so the search leaves them out, but a tower with only
## its chest left waits for the chest. The rest of the level is searched first, so a level
## already lost gets no Hint, not even one that points at its chest (QA 2026-10-03, #22).
static func next_move(state: Dictionary) -> Dictionary:
	if state.dead or state.won:
		return {}
	var now: int = state.tower
	var chests_left := true
	var first_chest := -1
	for f in state.level.towers[now].size():
		if not state.cleared[now][f]:
			if state.level.towers[now][f].kind == "chest":
				if first_chest < 0:
					first_chest = f
			else:
				chests_left = false
	var chest_move := { "t": now, "f": first_chest, "side": 0 } if chests_left and first_chest >= 0 else {}
	# Every room still to play, from the open tower on
	var cells := []
	var last: int = state.level.towers.size() - 1
	for t in range(now, last + 1):
		for f in state.level.towers[t].size():
			var cell: Dictionary = state.level.towers[t][f]
			if not state.cleared[t][f] and cell.kind != "chest":
				cells.append({ "t": t, "f": f, "options": options_of(cell),
					"sorcerer": options_of(cell).any(func(o): return o.kind == "sorcerer") })
	# Nothing but chests left: the level is as good as won
	if cells.is_empty():
		return chest_move
	var base := {}
	for t in range(now, last + 1):
		base[t] = moves_in(state, t)
	var path := _win_from(cells, 0, state.power, base, last, {})
	if path.is_empty():
		return {}
	if not chest_move.is_empty():
		return chest_move
	return path[0]


## Searches every order of play and both doors of every fork for one that wins. `mask` has
## a bit for each room taken. Returns the moves from here, or [] if none wins. `lost`
## remembers the dead ends.
static func _win_from(cells: Array, mask: int, power: int, base: Dictionary, last: int, lost: Dictionary) -> Array:
	var key := "%d:%d" % [mask, power]
	if lost.has(key):
		return []
	var t := -1
	for i in cells.size():
		if not (mask & (1 << i)):
			t = cells[i].t
			break
	var moves: int = base[t]
	for i in cells.size():
		if mask & (1 << i) and cells[i].t == t:
			moves += 1
	for i in cells.size():
		if mask & (1 << i) or cells[i].t != t:
			continue
		var options: Array = cells[i].options
		for side in options.size():
			var next := apply_cell(power, options[side], moves)
			if next < 0:
				continue
			var move := { "t": t, "f": cells[i].f, "side": side }
			if options[side].kind == "boss" and t == last:
				return [move]
			var taken := mask | (1 << i)
			if taken == (1 << cells.size()) - 1:
				return [move]
			var sorcerers := 0
			for j in cells.size():
				if not (taken & (1 << j)) and cells[j].t == t and cells[j].sorcerer:
					sorcerers += 1
			var rest := _win_from(cells, taken, robbed(next, sorcerers), base, last, lost)
			if not rest.is_empty():
				return [move] + rest
	lost[key] = true
	return []
