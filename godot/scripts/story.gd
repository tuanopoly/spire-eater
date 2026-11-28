class_name StoryPlayer
extends CanvasLayer
## One story scene played as a motion manga page, Tuan's idea on 2026-10-03: the shaped
## panels fill a paper page and arrive one per tap, each with its speech balloon, and the
## pictures drift slowly so a still panel never looks frozen. Skip ends it at any time.
## The scenes and their words are in res://story/scenes.json; the pictures, drawn with GPT
## Image 2.5 in colour manga style, are res://story/panels/ID.jpg, or ID-boy.jpg and
## ID-girl.jpg for a panel with the hero in it.

signal finished

const PAPER := Color(0.97, 0.95, 0.9)
const INK := Color(0.07, 0.06, 0.08)
## A dark page, black with white lines, for the Dark Lord
const NIGHT := Color(0.05, 0.04, 0.06)
const SIDE := 12.0
## The widest the page gets, as a share of the screen's height. The panels are drawn for a
## phone held upright, and on a tablet held sideways a page as wide as the screen cropped
## the faces off, 2026-10-03. A wider screen centres a page this wide on the paper.
const PAGE_SHAPE := 0.62
## The hero's balloons are pale gold, so a child can tell the hero's words from the
const BOX_FILL := Color(1.0, 0.98, 0.86)

var scene: Dictionary
var hero_kind := "boy"
var font: Font
var calm := false
var sfx := func(_name: String): pass
var top_room := 0.0
var bottom_room := 0.0
## For tests: turn to the next step by itself after this many seconds
var auto := 0.0

var page: Control
var frames := []
var steps := []
var step := -1
var ready_at := 0
var tap_hint: Label
var skip_button: Button
var closing := false
var dark := false
## The page inside the margins, which panel frames and balloon places are measured in
var area: Rect2
## How much taller the page's panels are drawn than scenes.json gives them, so a page whose
## last panel stops short reaches the bottom, see _fill_for
var fill := 1.0
var fonts := {}
## For placing balloons by hand: a grid over the page in its own units, and no balloons
var grid := false


static func load_scenes() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://story/scenes.json")).scenes


func _ready() -> void:
	layer = 6
	dark = scene.get("page", "") == "dark"
	fonts = {"say": load("res://fonts/bubble-sans.otf"), "shout": load("res://fonts/bangers.ttf")}
	var paper := ColorRect.new()
	paper.color = NIGHT if dark else PAPER
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	paper.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_next())
	add_child(paper)
	page = Control.new()
	page.clip_contents = true
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper.add_child(page)
	skip_button = Button.new()
	skip_button.text = "Skip"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.add_theme_font_override("font", font)
	UiKit.dark_button(skip_button)
	skip_button.pressed.connect(skip)
	paper.add_child(skip_button)
	tap_hint = Label.new()
	tap_hint.text = "Tap to go on"
	tap_hint.add_theme_font_override("font", font)
	UiKit.words(tap_hint, UiKit.SMALL)
	# On a small plate, since a panel that runs off the page may lie under it. The plate
	# is nearly solid and the blink stops at 80%, so the words keep a contrast of at least
	# 5 to 1 on the paper. It faded to 35% until 2026-10-05, pale grey on cream.
	var hint_plate := UiKit.nine("toggle-off", 4)
	hint_plate.content_margin_left = 10
	hint_plate.content_margin_right = 10
	tap_hint.add_theme_stylebox_override("normal", hint_plate)
	tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tap_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tap_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tap_hint.modulate.a = 0.0
	paper.add_child(tap_hint)
	if not calm:
		var blink := tap_hint.create_tween().set_loops()
		blink.tween_property(tap_hint, "self_modulate:a", 0.8, 0.7).set_trans(Tween.TRANS_SINE)
		blink.tween_property(tap_hint, "self_modulate:a", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_lay_out()
	# The page is laid out again when the phone turns or the window changes size
	get_viewport().size_changed.connect(_lay_out_again)
	if grid:
		var lines := Control.new()
		lines.set_anchors_preset(Control.PRESET_FULL_RECT)
		lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.draw.connect(func():
			for k in 11:
				var x := area.position.x + area.size.x * k / 10.0
				var y := area.position.y + area.size.y * k / 10.0
				var c := Color(1, 0.1, 0.6, 0.8 if k % 5 == 0 else 0.45)
				lines.draw_line(Vector2(x, 0), Vector2(x, area.end.y + 40), c, 1.0)
				lines.draw_line(Vector2(0, y), Vector2(area.end.x + 12, y), c, 1.0)
				lines.draw_string(font, Vector2(x + 2, area.position.y - 4), str(k / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c)
				lines.draw_string(font, Vector2(2, y - 2), str(k / 10.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, c))
		lines.position = page.position
		add_child(lines)
	_next()


## Each panel is a shape on the page, given in scenes.json as points from 0,0 at the page's
## top left to 1,1 at its bottom right. Tuan asked for manga shapes, not a stack of
## rectangles, 2026-10-03: slanted cuts, panels that run off the page, small panels laid
## over big ones, and burst-shaped edges for impacts. Each picture is cropped to fill the
## part of its shape that is on the screen.
func _lay_out() -> void:
	var screen := get_viewport().get_visible_rect().size
	var wide := minf(screen.x, screen.y * PAGE_SHAPE)
	page.position = Vector2((screen.x - wide) / 2, 0)
	page.size = Vector2(wide, screen.y)
	area = Rect2(SIDE, top_room, wide - SIDE * 2, screen.y - top_room - bottom_room)
	# Skip at the page's top right, 52 tall so a finger finds it: it was 42, 2026-10-05
	skip_button.position = page.position + Vector2(area.end.x - 88, top_room - 60)
	skip_button.size = Vector2(88, 52)
	tap_hint.position = page.position + Vector2(area.end.x - 112, screen.y - bottom_room + 6)
	tap_hint.size = Vector2(112, 28)
	var panels: Array = scene.panels
	# The grid is in scenes.json's own units, for placing balloons
	fill = 1.0 if grid else _fill_for(panels)
	for i in panels.size():
		var panel: Dictionary = panels[i]
		var points := PackedVector2Array()
		for p in panel.frame:
			points.append(_on_page(p))
		frames.append(_frame(panel, points, Rect2(Vector2.ZERO, page.size)))
		for w in panel.words.size():
			steps.append([i, w])
		# A panel with no words, such as a pair of eyes, is a step of its own that plays by
		# itself, so it adds rhythm without adding a tap
		if panel.words.is_empty():
			steps.append([i, -1])


## A page whose lowest panel ends above the page's foot left a strip of empty paper under it:
## the 2.0 beats end at 0.92 and level 66's at 0.98 (producer, 2026-10-29). Every panel,
## balloon and tail is drawn that much taller, so the last panel reaches the foot and each
## picture shows a little less of its width. A page that already reaches it, or runs past
## it, stays as it is, and no page stretches by more than a quarter.
static func _fill_for(panels: Array) -> float:
	var lowest := 0.0
	for panel in panels:
		for p in panel.frame:
			lowest = maxf(lowest, float(p[1]))
	if lowest >= 0.995 or lowest < 0.8:
		return 1.0
	return 1.0 / lowest


## A point in page units, 0,0 at the page's top left and 1,1 at its bottom right, on the screen
func _on_page(p: Array) -> Vector2:
	return area.position + Vector2(float(p[0]), float(p[1]) * fill) * area.size


## Lays the page out for the screen's new size, with the panels and balloons shown so far
## shown again at once
func _lay_out_again() -> void:
	if closing:
		return
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	frames.clear()
	steps.clear()
	_lay_out()
	var shown := {}
	for k in range(0, mini(step + 1, steps.size())):
		var at: Array = steps[k]
		var frame: Control = frames[at[0]]
		if not shown.has(at[0]):
			shown[at[0]] = true
			frame.modulate.a = 1.0
			_zoom(frame, 1.08 if not calm else 1.0)
		if at[1] >= 0 and not grid:
			_add_balloon(scene.panels[at[0]].words[at[1]], frame, 0.0, true)


func _frame(panel: Dictionary, points: PackedVector2Array, screen: Rect2) -> Control:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	var seen := box.intersection(screen)
	var frame := Control.new()
	frame.position = box.position
	frame.size = box.size
	frame.pivot_offset = seen.get_center() - box.position
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.modulate.a = 0.0
	page.add_child(frame)
	var local := PackedVector2Array()
	for p in points:
		local.append(p - box.position)
	var style: String = panel.get("style", "")
	var outline := _jag(local) if style == "jagged" else local
	var picture := Polygon2D.new()
	picture.polygon = outline
	var name: String = panel.id + ("-" + hero_kind if "hero" in panel.cast else "")
	var path := "res://story/panels/%s.jpg" % name
	if ResourceLoader.exists(path):
		picture.texture = load(path)
	else:
		# A panel not drawn yet shows grey, so the scene still plays
		picture.color = Color(0.75, 0.73, 0.7)
	frame.add_child(picture)
	frame.set_meta("picture", picture)
	frame.set_meta("crop", Rect2(seen.position - box.position, seen.size))
	var focus: Array = panel.get("focus", [0.5, 0.5])
	frame.set_meta("focus", Vector2(focus[0], focus[1]))
	_zoom(frame, 1.0)
	# An inset has a thick paper edge round its black line, to lift it off the panel below
	if style == "inset":
		frame.add_child(_outline(outline, 12.0, NIGHT if dark else PAPER))
	frame.add_child(_outline(outline, 3.0, PAPER if dark else INK))
	# Balloons are placed by where the panel comes to rest, not where it slides in from,
	# and inside the shape's own slanted edges
	frame.set_meta("home", seen)
	frame.set_meta("shape", points)
	return frame


func _outline(points: PackedVector2Array, width: float, color: Color) -> Line2D:
	var line := Line2D.new()
	line.points = points
	line.closed = true
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_SHARP
	line.antialiased = true
	return line


## Turns each edge into a zigzag, for a panel that bursts like an impact
func _jag(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	var middle := Vector2.ZERO
	for p in points:
		middle += p / points.size()
	var flip := false
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var count := maxi(2, int(a.distance_to(b) / 18.0))
		for k in count:
			var p := a.lerp(b, float(k) / count)
			var outward := (p - middle).normalized()
			out.append(p + outward * (7.0 if flip else -3.0))
			flip = not flip
	return out


## Fits the picture over the part of the panel on the screen, `amount` times closer
func _zoom(frame: Control, amount: float) -> void:
	var picture: Polygon2D = frame.get_meta("picture")
	if picture.texture == null:
		return
	var crop: Rect2 = frame.get_meta("crop")
	var tex := picture.texture.get_size()
	var scale := maxf(crop.size.x / tex.x, crop.size.y / tex.y) * amount
	# The crop centres on the panel's focus, such as eyes low in the picture, but never
	# past the picture's edge
	var half := crop.size / scale / 2
	var focus: Vector2 = frame.get_meta("focus") * tex
	focus = focus.clamp(half, tex - half)
	var uv := PackedVector2Array()
	for p in picture.polygon:
		uv.append(focus + (p - crop.get_center()) / scale)
	picture.uv = uv


## The top or bottom edge of the panel's shape at x, for placing a balloon inside it
func _edge(shape: PackedVector2Array, x: float, top: bool) -> float:
	var ys := []
	for i in shape.size():
		var a := shape[i]
		var b := shape[(i + 1) % shape.size()]
		if (a.x <= x and x <= b.x) or (b.x <= x and x <= a.x):
			ys.append(a.y if is_equal_approx(a.x, b.x) else lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	if ys.is_empty():
		return NAN
	return ys.min() if top else ys.max()


func _next(tapped := true) -> void:
	if closing or (tapped and Time.get_ticks_msec() < ready_at):
		return
	if tapped and step >= 0:
		sfx.call("click")
	step += 1
	if step >= steps.size():
		_close()
		return
	tap_hint.modulate.a = 0.0
	var at: Array = steps[step]
	var panel: Dictionary = scene.panels[at[0]]
	var frame: Control = frames[at[0]]
	var delay := 0.0
	if at[1] <= 0:
		_show_frame(frame, panel, at[0])
		delay = 0.35 if not calm else 0.1
	if at[1] < 0:
		# Taps wait while it shows, then the next step comes by itself
		ready_at = Time.get_ticks_msec() + 2000
		get_tree().create_timer(0.7).timeout.connect(func(): _next(false))
		return
	if not grid:
		_add_balloon(panel.words[at[1]], frame, delay)
	ready_at = Time.get_ticks_msec() + int((delay + 0.35) * 1000)
	var hint := create_tween()
	hint.tween_interval(delay + 0.9)
	hint.tween_property(tap_hint, "modulate:a", 1.0, 0.3)
	# The test's page turns stop on the last step, so it can be photographed
	if auto > 0.0 and step < steps.size() - 1:
		get_tree().create_timer(auto + delay + 0.4).timeout.connect(_next)


## A panel slides in from alternate sides, a big reveal marked "punch" punches in with a shake, and every
## picture then drifts closer for the rest of the scene. Reduce motion only fades them in.
func _show_frame(frame: Control, panel: Dictionary, index: int) -> void:
	var settle := frame.position
	var tween := create_tween().set_parallel()
	tween.tween_property(frame, "modulate:a", 1.0, 0.25)
	if calm:
		return
	if panel.get("punch", false):
		sfx.call("boss")
		frame.scale = Vector2.ONE * 1.12
		tween.tween_property(frame, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		var shake := create_tween()
		shake.tween_interval(0.2)
		for i in 6:
			shake.tween_property(frame, "position", settle + Vector2(randf_range(-6, 6), randf_range(-4, 4)), 0.035)
		shake.tween_property(frame, "position", settle, 0.04)
	else:
		sfx.call("jump")
		frame.position.x += 60.0 if index % 2 == 0 else -60.0
		tween.tween_property(frame, "position", settle, 0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var drift := frame.create_tween()
	drift.tween_method(func(amount: float): _zoom(frame, amount), 1.0, 1.08, 9.0).set_trans(Tween.TRANS_SINE)


## A balloon goes where scenes.json's "pos" puts its middle, in page units like a panel's
## frame, and its tail points at "tail", the speaker's mouth or the panel edge the voice
## comes from. Each was placed by hand after looking at its panel, 2026-10-03, so no balloon
## covers a face, a hand or the action. Without "pos", it sits in the panel's corner "at".
func _add_balloon(words: Dictionary, frame: Control, delay: float, at_once := false) -> void:
	var balloon := Balloon.new()
	balloon.kind = words.kind
	balloon.text = words.text
	balloon.fonts = fonts
	balloon.seed = words.text.hash()
	page.add_child(balloon)
	balloon.fit()
	var home: Rect2 = frame.get_meta("home")
	var center: Vector2
	if words.has("pos"):
		center = _on_page(words.pos)
	else:
		var corner: String = words.get("at", "tl")
		var half := balloon.reach + Vector2(10, 10)
		center = Vector2(home.position.x + half.x if corner.ends_with("l") else home.end.x - half.x,
				home.position.y + half.y if corner.begins_with("t") else home.end.y - half.y)
	# A caption box keeps its whole self on the page
	var screen := page.size
	center = center.clamp(balloon.reach + Vector2(4, 4), screen - balloon.reach - Vector2(4, 4))
	balloon.position = center
	if words.has("tail"):
		balloon.tail = _on_page(words.tail) - center
	balloon.queue_redraw()
	if at_once:
		return
	balloon.modulate.a = 0.0
	var pop := create_tween()
	pop.tween_interval(delay)
	pop.tween_property(balloon, "modulate:a", 1.0, 0.01)
	if not calm:
		balloon.scale = Vector2.ONE * 0.6
		pop.tween_property(balloon, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Skip, or Back on a phone, ends the scene at once
func skip() -> void:
	sfx.call("click")
	_close()


func _close() -> void:
	if closing:
		return
	closing = true
	var fade := create_tween()
	for child in get_children():
		if child is CanvasItem:
			fade.parallel().tween_property(child, "modulate:a", 0.0, 0.3)
	await fade.finished
	finished.emit()
	queue_free()


## A balloon as English manga letters it, drawn round its middle: a hand-inked oval with
## a thin curved tail for "say", a wobbly cloud for a weak voice, "weak", an uneven spiky
## burst for "shout", and a square caption, "box". The words are small capitals in Bubble
## Sans, shouts in Bangers, with wide white space round them, as in the reference pages
## in scratch/manga-composition-research/ that Tuan's research saved. Until 2026-10-03 they
## were rounded boxes packed edge to edge in the game's title font.
class Balloon:
	extends Control

	var kind := "say"
	var text := ""
	var fonts := {}
	var seed := 0
	## Where the tail points, from the middle; none when it is zero
	var tail := Vector2.ZERO
	## Half the shape's width and height, without the tail
	var reach := Vector2.ZERO
	var label: Label

	func fit() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var size_px: int = {"say": 16, "weak": 15, "shout": 25, "box": 13}[kind]
		var widest: float = {"say": 150.0, "weak": 140.0, "shout": 170.0, "box": 200.0}[kind]
		var face: Font = fonts.shout if kind == "shout" else fonts.say
		label = Label.new()
		label.text = text.to_upper()
		label.add_theme_font_override("font", face)
		label.add_theme_font_size_override("font_size", size_px)
		label.add_theme_color_override("font_color", StoryPlayer.INK)
		label.add_theme_constant_override("line_spacing", -2)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if kind == "box" else HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(label)
		var one_line := face.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var w := minf(one_line + 2.0, widest)
		label.size = Vector2(w, 0)
		var h := label.get_minimum_size().y
		# Balanced lines, as a letterer sets them: the narrowest width that still needs no
		# more lines, so no word is left alone on the last line
		var lines := label.get_line_count()
		while lines > 1 and w > 40.0:
			label.size = Vector2(w - 4.0, 0)
			if label.get_line_count() > lines:
				break
			w -= 4.0
		label.size = Vector2(w, 0)
		h = label.get_minimum_size().y
		label.size = Vector2(w, h)
		label.position = -label.size / 2
		match kind:
			"box":
				reach = label.size / 2 + Vector2(9, 6)
			"shout":
				reach = Vector2(w / 2 * 1.3 + 22, h / 2 * 1.5 + 20)
			_:
				# An oval round the words with room to spare: tall and narrow, like manga's
				reach = Vector2(w / 2 * 1.2 + 12, h / 2 * 1.3 + 11)

	func _wobble(a: float, amount: float, offset: float) -> float:
		return 1.0 + amount * (sin(a * 3.0 + seed % 7 + offset) * 0.6 + sin(a * 7.0 + seed % 11) * 0.4)

	func _ring(scale_by: Vector2, amount: float, grow: float, bumps := 0.0) -> PackedVector2Array:
		var points := PackedVector2Array()
		for i in 64:
			var a := TAU * i / 64
			var r := _wobble(a, amount, 0.0) + bumps * absf(sin(a * 6.5))
			points.append(Vector2(cos(a) * (scale_by.x * r + grow), sin(a) * (scale_by.y * r + grow)))
		return points

	## A thin curved wedge from the oval's edge to the tip
	func _tail(width: float, shorten: float) -> PackedVector2Array:
		var angle := tail.angle()
		var base := Vector2(cos(angle) * reach.x * 0.8, sin(angle) * reach.y * 0.8)
		# A short tail that points toward the speaker; reaching all the way to the mouth
		# drew lines across faces
		var edge := 1.0 / sqrt(pow(cos(angle) / reach.x, 2) + pow(sin(angle) / reach.y, 2))
		var tip := tail.normalized() * minf(tail.length(), edge + 34.0) - tail.normalized() * shorten
		var side := (tip - base).orthogonal().normalized()
		var bend := side * (tip - base).length() * 0.18
		var points := PackedVector2Array()
		for k in 9:
			var t := k / 8.0
			var at := base.lerp(tip, t) + bend * sin(t * PI)
			points.append(at + side * width * (1.0 - t))
		for k in range(8, -1, -1):
			var t := k / 8.0
			var at := base.lerp(tip, t) + bend * sin(t * PI)
			points.append(at - side * width * (1.0 - t))
		return points

	func _draw() -> void:
		var ink := StoryPlayer.INK
		var fill := Color.WHITE
		var has_tail := tail.length() > reach.length() * 0.6
		match kind:
			"box":
				var r := Rect2(-reach, reach * 2)
				draw_rect(r, StoryPlayer.BOX_FILL)
				draw_rect(r, ink, false, 2.5)
			"shout":
				var outer := PackedVector2Array()
				var inner := PackedVector2Array()
				var spikes := 15
				for i in spikes * 2:
					var a := TAU * i / (spikes * 2) + 0.1
					var out := 1.0 + 0.22 * absf(sin(i * 12.9898 + seed)) if i % 2 == 0 else 0.8
					var p := Vector2(cos(a) * reach.x, sin(a) * reach.y) * out
					outer.append(p)
					inner.append(p * (1.0 - 5.0 / reach.x))
				draw_colored_polygon(outer, ink)
				draw_colored_polygon(inner, fill)
			_:
				var weak := kind == "weak"
				var bumps := 0.06 if weak else 0.0
				if has_tail:
					draw_colored_polygon(_tail(8.0, 0.0), ink)
				# The ink line swells and thins like a brush: the outer edge wobbles more
				draw_colored_polygon(_ring(reach, 0.025, 2.0 if weak else 3.4, bumps), ink)
				if has_tail:
					draw_colored_polygon(_tail(5.0, 5.0), fill)
				draw_colored_polygon(_ring(reach, 0.012, 0.0, bumps), fill)
