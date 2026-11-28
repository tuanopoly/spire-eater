## Reads the save safely. The save is a Godot ConfigFile, and Godot's parser for that format
## can build objects and load resources from a value such as `Object(...)` or
## `Resource("res://...")`, so a crafted file could do more than set numbers (security audit
## 2026-11-04). `read` checks the text first and hands the parser only plain data: strings,
## numbers, true, false, null, arrays and dictionaries, which is all the game ever writes. A
## file that fails is treated like a damaged one. `clean_progress` and `fits_level` then check
## the level in progress field by field, so a wrong value there starts the level fresh rather
## than stopping the game.
##
## Why the save stays a ConfigFile and not JSON: the check here means the parser never sees
## anything but plain data, which is the whole of the risk, and every 1.0, 1.1 and 2.0 save
## would still need this path to move on. A second format would double the loading and backup
## code that real saves depend on, in a security patch, for no further protection.
class_name SaveGuard
extends RefCounted

## A real save is about 1 to 3 KB. A bigger file is not one the game wrote.
const MAX_BYTES := 256 * 1024
## The only words a value may hold outside a string
const WORDS := ["true", "false", "null", "inf", "inf_neg", "nan"]
## Calls that build an object or load a file, refused anywhere in the file, even inside what
## looks like a string, in case the parser reads quotes differently from the check
const CALLS := "(?i)\\b(Object|Resource|ExtResource|SubResource|preload|load|Callable|Signal|Script|GDScript)\\s*\\("
## The biggest level: 5 towers of 4 rooms. A little room above it for later levels.
const MAX_TOWERS := 8
const MAX_FLOORS := 8
## The hero's power on the strongest level's best win is about 2e14
const MAX_POWER := 100000000000000000


## The save at `path` as a ConfigFile, or null if it is missing, too big, holds anything but
## plain data, or does not parse.
static func read(path: String) -> ConfigFile:
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_BYTES:
		return null
	var text := file.get_as_text()
	file.close()
	if not is_plain(text):
		return null
	var config := ConfigFile.new()
	# The parser reads the text that was checked, never the file again
	if config.parse(text) != OK:
		return null
	return config


## Whether a save's text holds only plain data: sections, simple keys, and values made of
## strings (and StringNames, &"name"), numbers, true, false, null, nan and inf, in arrays and
## dictionaries. No constructor of any kind (Object, Resource, Vector2, PackedStringArray,
## typed arrays) and no file path.
static func is_plain(text: String) -> bool:
	if text.length() > MAX_BYTES or text.contains("://"):
		return false
	var calls := RegEx.create_from_string(CALLS)
	if calls.search(text) != null:
		return false
	var i := 0
	var n := text.length()
	var depth := 0
	# At depth 0, a line is a section, a comment or `key=value`
	var in_value := false
	var done := false
	while i < n:
		var c := text[i]
		if c == "\n":
			if depth == 0:
				in_value = false
				done = false
			i += 1
			continue
		if c == " " or c == "\t" or c == "\r":
			i += 1
			continue
		if depth == 0 and not in_value:
			if c == ";" or c == "#":
				while i < n and text[i] != "\n":
					i += 1
				continue
			if c == "[":
				var close := text.find("]", i)
				var line_end := text.find("\n", i)
				if close < 0 or (line_end >= 0 and close > line_end):
					return false
				if not _is_name(text.substr(i + 1, close - i - 1)):
					return false
				i = close + 1
				continue
			var equals := text.find("=", i)
			var line_end := text.find("\n", i)
			if equals < 0 or (line_end >= 0 and equals > line_end):
				return false
			if not _is_name(text.substr(i, equals - i).strip_edges()):
				return false
			i = equals + 1
			in_value = true
			continue
		# Inside a value. One value to a key: once it is whole, only the end of the line may follow
		if done:
			return false
		# A string, or a StringName, &"name": the game's own `progress.hint = true` writes a
		# key that way when the key is new
		if c == "\"" or (c == "&" and i + 1 < n and text[i + 1] == "\""):
			i += 2 if c == "&" else 1
			while i < n and text[i] != "\"":
				if text[i] == "\\":
					i += 1
				i += 1
			if i >= n:
				return false
			i += 1
		elif c in ["[", "{"]:
			depth += 1
			if depth > 16:
				return false
			i += 1
		elif c in ["]", "}"]:
			depth -= 1
			if depth < 0:
				return false
			i += 1
		elif c == "," or c == ":":
			if depth == 0:
				return false
			i += 1
		elif c.is_valid_int() or c in ["-", "+", "."]:
			while i < n and (text[i].is_valid_int() or text[i] in ["-", "+", ".", "e", "E"]):
				i += 1
		elif _is_word_start(c):
			var from := i
			while i < n and (_is_word_start(text[i]) or text[i].is_valid_int()):
				i += 1
			if not WORDS.has(text.substr(from, i - from)):
				return false
		else:
			# Anything else, such as ( & ^ @ =, is not plain data
			return false
		done = depth == 0
	return depth == 0 and (done or not in_value)


static func _is_name(name: String) -> bool:
	if name.is_empty() or name.length() > 64:
		return false
	for c in name:
		if not (_is_word_start(c) or c.is_valid_int()):
			return false
	return true


static func _is_word_start(c: String) -> bool:
	return (c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or c == "_"


## A whole number from the save between `low` and `high`, or `fallback` if the value is not
## a finite number. Out of range, it is held at the nearer end.
static func whole(value: Variant, low: int, high: int, fallback: int) -> int:
	if typeof(value) == TYPE_INT:
		return clampi(value, low, high)
	if typeof(value) == TYPE_FLOAT and is_finite(value):
		return int(clampf(value, low, high))
	return fallback


## A number from the save between `low` and `high`, or `fallback`
static func fraction(value: Variant, low: float, high: float, fallback: float) -> float:
	if typeof(value) in [TYPE_INT, TYPE_FLOAT] and is_finite(float(value)):
		return clampf(float(value), low, high)
	return fallback


## A list from the save, no longer than `most`, or [] if it is not a list
static func list(value: Variant, most: int) -> Array:
	if typeof(value) != TYPE_ARRAY:
		return []
	return value.slice(0, most)


## Whether a value is a whole number from `low` to `high`, as an int or a float
static func _is_whole(value: Variant, low: int, high: int) -> bool:
	if typeof(value) == TYPE_INT:
		return value >= low and value <= high
	if typeof(value) == TYPE_FLOAT:
		return is_finite(value) and value == floorf(value) and value >= low and value <= high
	return false


## The level in progress from a save, with every field checked and in its right type. The
## level number stays if it is good. The rest of the try (the id, the snapshot, the Hint paid
## for and the power-ups spent) stays only if all of it is good; otherwise the level starts
## fresh. {} if even the level number is bad.
static func clean_progress(raw: Variant, items: Array) -> Dictionary:
	if typeof(raw) != TYPE_DICTIONARY or not _is_whole(raw.get("level"), 1, 100):
		return {}
	var out := { "level": int(raw.level) }
	if typeof(raw.get("refilled")) == TYPE_BOOL:
		out["refilled"] = raw.refilled
	var now := _clean_now(raw.get("now"))
	if typeof(raw.get("id")) != TYPE_INT or now.is_empty():
		return out
	var spent := {}
	var raw_spent = raw.get("spent", {})
	if typeof(raw_spent) != TYPE_DICTIONARY or raw_spent.size() > items.size():
		return out
	for id in raw_spent:
		if not items.has(id) or not _is_whole(raw_spent[id], 0, 999):
			return out
		spent[id] = int(raw_spent[id])
	var hint = raw.get("hint", false)
	if typeof(hint) != TYPE_BOOL:
		return out
	# Keys written as strings, as _keep_progress writes them
	out["id"] = raw.id
	out["now"] = now
	out["hint"] = hint
	out["spent"] = spent
	return out


## A saved snapshot of a level (see `_snapshot` in main.gd) with each field checked, or {}.
static func _clean_now(now: Variant) -> Dictionary:
	if typeof(now) != TYPE_DICTIONARY:
		return {}
	if not _is_whole(now.get("power"), -MAX_POWER, MAX_POWER) or not _is_whole(now.get("tower"), 0, MAX_TOWERS - 1):
		return {}
	var cleared = now.get("cleared")
	if typeof(cleared) != TYPE_ARRAY or cleared.is_empty() or cleared.size() > MAX_TOWERS:
		return {}
	var rows := []
	for row in cleared:
		if typeof(row) != TYPE_ARRAY or row.is_empty() or row.size() > MAX_FLOORS:
			return {}
		for room in row:
			if typeof(room) != TYPE_BOOL:
				return {}
		rows.append(row.duplicate())
	var doors = now.get("doors")
	if typeof(doors) != TYPE_DICTIONARY or doors.size() > MAX_TOWERS * MAX_FLOORS:
		return {}
	var clean_doors := {}
	for key in doors:
		if typeof(key) != TYPE_STRING or _room_of(key).is_empty() or not _is_whole(doors[key], 0, 1):
			return {}
		clean_doors[key] = int(doors[key])
	var at = now.get("hero_at")
	if typeof(at) != TYPE_DICTIONARY:
		return {}
	var clean_at := {}
	if not at.is_empty():
		if at.size() != 2 or not _is_whole(at.get("t"), 0, MAX_TOWERS - 1) or not _is_whole(at.get("f"), 0, MAX_FLOORS - 1):
			return {}
		clean_at = { "t": int(at.t), "f": int(at.f) }
	return { "power": int(now.power), "tower": int(now.tower), "cleared": rows, "doors": clean_doors, "hero_at": clean_at }


## [tower, floor] from a door's key "T,F", or [] if it is not one
static func _room_of(key: String) -> Array:
	var parts := key.split(",")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return []
	var t := int(parts[0])
	var f := int(parts[1])
	if t < 0 or t >= MAX_TOWERS or f < 0 or f >= MAX_FLOORS:
		return []
	return [t, f]


## Whether a checked snapshot fits the level as it is built now: a row of rooms for each
## tower, the open tower, the hero's room and every door inside it.
static func fits_level(now: Dictionary, level: Dictionary) -> bool:
	var towers: Array = level.towers
	var cleared: Array = now.get("cleared", [])
	if cleared.size() != towers.size() or int(now.get("tower", -1)) >= towers.size():
		return false
	for t in towers.size():
		if cleared[t].size() != towers[t].size():
			return false
	var at: Dictionary = now.get("hero_at", {})
	if not at.is_empty() and (at.t >= towers.size() or at.f >= towers[at.t].size()):
		return false
	for key in now.get("doors", {}):
		var room := _room_of(key)
		if room.is_empty() or room[0] >= towers.size() or room[1] >= towers[room[0]].size():
			return false
	return true
