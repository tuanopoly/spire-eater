## Times the rooms: plays levels with the Hint's moves and measures how long each move
## holds the game before the next tap can play, by what the room holds. Fast play (2B in
## design/overhaul-plan-v1.md) was measured with it on 2026-10-29.
##
##   godot --headless --path godot --script tools/time_rooms.gd -- --levels=10,33,60 [--fast]
##
## Prints each level's moves and total, then the average by room kind.
extends SceneTree

const MAIN := "res://scripts/main.gd"

var game: Node


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var options := {}
	for arg in OS.get_cmdline_user_args():
		var parts := arg.trim_prefix("--").split("=", true, 1)
		options[parts[0]] = parts[1] if parts.size() > 1 else ""
	var by_kind := {}
	var all := 0.0
	var count := 0
	for n in str(options.get("levels", "10,33,60")).split(",", false):
		await _open(int(n), options.has("fast"))
		var total := 0.0
		var line := []
		while not game.state.won and not game.state.dead:
			var move: Dictionary = Rules.next_move(game.state)
			if move.is_empty():
				break
			var kind: String = Rules.options_of(game.state.level.towers[move.t][move.f])[move.side].kind
			var start := Time.get_ticks_usec()
			game.play.call_deferred(move.t, move.f, move.side)
			await process_frame
			# A win holds the game under its card, so a win is timed to the card
			while game.busy and not game.card.visible:
				await process_frame
			var seconds := (Time.get_ticks_usec() - start) / 1e6
			if game.state.won:
				kind = "win"
			total += seconds
			line.append("%s %.2f" % [kind, seconds])
			if kind != "win":
				all += seconds
				count += 1
			if not by_kind.has(kind):
				by_kind[kind] = []
			by_kind[kind].append(seconds)
		print("level %s: %d moves, %.1f s: %s" % [n, line.size(), total, ", ".join(line)])
	for kind in by_kind:
		var times: Array = by_kind[kind]
		print("%-9s %5.2f s over %d" % [kind, times.reduce(func(a, b): return a + b) / times.size(), times.size()])
	print("every room but the last: %.2f s on average over %d" % [all / maxi(count, 1), count])
	quit()


## A new game on `level` that saves nothing.
func _open(level: int, fast: bool) -> void:
	if is_instance_valid(game):
		game.free()
	var script := GDScript.new()
	script.source_code = """extends "%s"
var level := 1
var use_fast := false
func _read_args() -> void:
	args = { "nosave": "", "mute": "", "level": str(level), "hero": "boy", "moves": "" }
	if use_fast:
		args.fast = ""
""" % MAIN
	script.reload()
	game = script.new()
	game.level = level
	game.use_fast = fast
	root.add_child(game)
	await create_timer(1.6).timeout
