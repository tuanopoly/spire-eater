class_name BossBar
extends Control
## The power bar of a story boss's level, from design/boss-shows-v1.md: the hero's head at
## the left end, the boss's at the right, and a gold fill between them on a log scale from
## the level's start power to the boss's, so each doubling moves it the same distance. The
## boss's number sits inside it at the right, red while the hero is under it. Once the
## hero's power is over the boss's, the fill and the number turn green.

## The bar's height and the heads' size, in points
const HEIGHT := 20.0
const ICON := 32.0
const FILL := Color("ffc23a")
const PASSED := Color("5ee07a")
const UNDER := Color("ff6a5a")
const PLATE := Color(0.09, 0.07, 0.09, 0.86)
const EDGE := Color("e0b04a")
## How long the fill takes to move, in step with the hero's number counting up
const MOVE := 0.3

var start_power := 1
var boss_power := 2
## What the fill shows now, from 0 to 1
var shown := 0.0
var passed := false
## Under Reduce motion the fill jumps and the boss's head does not shake
var calm := false
var hero_icon: TextureRect
var boss_icon: TextureRect
var number: Label
var move: Tween


## How full the bar is at `power`: ln(power / start) over ln(boss / start), held between 0
## and 1, so it is half full at the square root of start times boss.
static func fill_for(power: int, start: int, boss: int) -> float:
	if power <= start or boss <= start:
		return 0.0
	return clampf(log(float(power) / start) / log(float(boss) / start), 0.0, 1.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_icon = _icon()
	boss_icon = _icon()
	number = Label.new()
	number.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(number)
	resized.connect(_lay_out)


func _icon() -> TextureRect:
	var icon := TextureRect.new()
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size = Vector2(ICON, ICON)
	icon.pivot_offset = Vector2(ICON, ICON) / 2
	add_child(icon)
	return icon


## The number's font, the pixel font of the numbers in the world
func set_font(font: Font) -> void:
	var look := LabelSettings.new()
	look.font = font
	look.font_size = 24
	look.outline_size = 5
	look.outline_color = Color(0.06, 0.04, 0.07)
	number.label_settings = look


## A new level: its start and boss powers, the two heads and the hero's power now, shown
## at once
func setup(start: int, boss: int, hero_head: Texture2D, boss_head: Texture2D, power: int) -> void:
	start_power = start
	boss_power = boss
	hero_icon.texture = hero_head
	boss_icon.texture = boss_head
	number.text = Rules.format_power(boss)
	passed = power > boss
	shown = fill_for(power, start, boss)
	_colour()
	queue_redraw()


## Follows the hero's power. Returns true the moment it first goes over the boss's.
func set_power(power: int) -> bool:
	var was := passed
	passed = power > boss_power
	var to := fill_for(power, start_power, boss_power)
	if move != null and move.is_valid():
		move.kill()
	if calm:
		shown = to
		queue_redraw()
	else:
		move = create_tween()
		move.tween_method(func(v: float):
			shown = v
			queue_redraw(), shown, to, MOVE).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_colour()
	return passed and not was


## The boss's head shakes once, when the hero passes him
func shake_boss() -> void:
	if calm:
		return
	var tween := create_tween()
	for side in [-0.3, 0.3, -0.2, 0.0]:
		tween.tween_property(boss_icon, "rotation", side, 0.05)


func _colour() -> void:
	if number.label_settings != null:
		number.label_settings.font_color = PASSED if passed else UNDER
	queue_redraw()


## The track between the two heads, in the bar's own units
func track() -> Rect2:
	return Rect2(ICON * 0.5, (ICON - HEIGHT) / 2, size.x - ICON, HEIGHT)


func _lay_out() -> void:
	hero_icon.position = Vector2.ZERO
	boss_icon.position = Vector2(size.x - ICON, 0)
	var t := track()
	number.position = Vector2(t.position.x, t.position.y - 4)
	number.size = Vector2(t.size.x - ICON * 0.5 - 4, t.size.y + 6)
	queue_redraw()


func _draw() -> void:
	var t := track()
	var plate := StyleBoxFlat.new()
	plate.bg_color = PLATE
	plate.border_color = EDGE
	plate.set_border_width_all(2)
	plate.set_corner_radius_all(int(HEIGHT / 2))
	draw_style_box(plate, t)
	# The fill starts past the hero's head and ends under the boss's
	var inner := Rect2(t.position + Vector2(ICON * 0.5, 3), Vector2(t.size.x - ICON, t.size.y - 6))
	if shown > 0.0:
		var bar := StyleBoxFlat.new()
		bar.bg_color = PASSED if passed else FILL
		bar.set_corner_radius_all(int((HEIGHT - 6) / 2))
		draw_style_box(bar, Rect2(inner.position, Vector2(maxf(inner.size.x * shown, inner.size.y), inner.size.y)))
