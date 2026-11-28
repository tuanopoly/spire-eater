## The warm UI kit, art/overhaul/ui/README.md: the sizes, colours and plates every card, bar and
## button shares. One art pixel is 2 points. A nine-patch tiles its edges with hard pixels.
##
## The sizes are for fonts/jersey-10-spire-ui.ttf, whose em is 1500 units (tools/make_ui_font.py),
## so that whole numbers land on the kit's font pixels: DISPLAY is the kit's 56, TITLE its 37.33,
## BODY its 28 and SMALL its 18.67.
class_name UiKit
extends RefCounted

const DISPLAY := 60
const TITLE := 40
const BODY := 30
const SMALL := 20
const C_TITLE := Color("ffd36b")
const C_BODY := Color("f3e6c4")
const C_SECOND := Color("b5a07c")
const C_OFF := Color("6e6052")
const C_INK := Color("1a110d")
const C_ON_GOLD := Color("3a2212")
const C_SHADE := Color("9a6a2a")
const C_LIT := Color("f6d77a")
const C_GOLD := Color("e0b04a")
## How tall the capitals stand as a share of the font size
const CAP := 0.5


## A piece of the kit from sprites/ui/ as a nine-patch. `content` is the margin round what it
## holds; below 0 it is the nine-patch's own.
static func nine(piece: String, margin: int, content := -1.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://sprites/ui/%s.png" % piece)
	s.set_texture_margin_all(margin)
	# Plain tiling: fitting whole tiles scales them a little, and with hard pixels that drops a
	# column every so often, which showed as seams down the bricks on a wide panel
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	if content >= 0.0:
		s.set_content_margin_all(content)
	return s


## The panel of every card and bar box
static func frame(content := 12.0) -> StyleBoxTexture:
	return nine("frame-warm", 6, content)


## A font pixel in whole points, for shadows: the body's 1.5 rounds up
static func _pixel(size: int) -> int:
	return ceili(size / 20.0)


## A line step of 16 font pixels. The font's line is 20 of them, and 31 points at the body's
## size, where Godot rounds up its ascent and its descent.
static func line_spacing(size: int) -> int:
	return -7 if size == BODY else -size / 5


## Theme defaults for what sits inside a card: the body's size and colour
static func theme(font: Font) -> Theme:
	var t := Theme.new()
	t.default_font = font
	t.default_font_size = BODY
	t.set_color("font_color", "Label", C_BODY)
	t.set_color("font_shadow_color", "Label", C_INK)
	t.set_constant("shadow_offset_x", "Label", _pixel(BODY))
	t.set_constant("shadow_offset_y", "Label", _pixel(BODY))
	t.set_constant("line_spacing", "Label", line_spacing(BODY))
	# A 4 point scroll bar
	var bar := StyleBoxFlat.new()
	bar.bg_color = Color("221812")
	bar.content_margin_left = 2
	bar.content_margin_right = 2
	var grab := StyleBoxFlat.new()
	grab.bg_color = C_SHADE
	grab.content_margin_left = 2
	grab.content_margin_right = 2
	t.set_stylebox("scroll", "VScrollBar", bar)
	for look in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(look, "VScrollBar", grab)
	return t


## A label at one of the kit's sizes, with its line step and its one font pixel of ink shadow
static func words(label: Label, size: int, colour := C_BODY, shadow := true) -> void:
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	label.add_theme_constant_override("line_spacing", line_spacing(size))
	label.add_theme_color_override("font_shadow_color", C_INK if shadow else Color(0, 0, 0, 0))
	label.add_theme_constant_override("shadow_offset_x", _pixel(size))
	label.add_theme_constant_override("shadow_offset_y", _pixel(size))
	label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## A card's title, centred
static func title(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words(label, TITLE, C_TITLE)
	return label


## The gold plate: the main button of a card. Its words sit a point above the middle, and a
## point below it while pressed.
static func gold_button(b: Button, size := TITLE) -> void:
	var normal := _plate("button-gold")
	var pressed := _plate("button-gold-pressed")
	var disabled := _plate("button-gold-disabled")
	normal.content_margin_bottom = 6
	disabled.content_margin_bottom = 6
	pressed.content_margin_top = 6
	_plates(b, normal, pressed, disabled, C_ON_GOLD, C_OFF, size)


## The dark plate: the second button, Back, Change, Skip or Later
static func dark_button(b: Button, size := BODY) -> void:
	_plates(b, _plate("button-dark"), _plate("button-dark-pressed"), _plate("button-dark-disabled"), C_TITLE, C_OFF, size)


## The small plates of an On or Off switch
static func toggle(b: Button, on: bool) -> void:
	var plate := nine("toggle-on" if on else "toggle-off", 4, 4.0)
	_plates(b, plate, plate, plate, C_ON_GOLD if on else C_SECOND, C_OFF, BODY)


static func _plate(piece: String) -> StyleBoxTexture:
	var s := nine(piece, 6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


static func _plates(b: Button, normal: StyleBox, pressed: StyleBox, disabled: StyleBox, colour: Color, off: Color, size: int) -> void:
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", size)
	for look in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(look, colour)
	b.add_theme_color_override("font_disabled_color", off)
	b.add_theme_constant_override("outline_size", 0)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## The rule under a card's title: a shaded gold line with a small lit diamond in its middle,
## 2 points an art pixel.
static func divider() -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(220, 6)
	rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.draw.connect(func():
		var w := rule.size.x
		# The star's middle pixel is 2 points wide, so it starts a point left of the middle
		var middle := floorf(w / 2.0) - 1.0
		rule.draw_rect(Rect2(4, 2, w - 8, 2), C_SHADE)
		for at: Vector2 in [Vector2(middle, 0), Vector2(middle - 2, 2), Vector2(middle + 2, 2), Vector2(middle, 4)]:
			rule.draw_rect(Rect2(at, Vector2(2, 2)), C_LIT)
		rule.draw_rect(Rect2(middle, 2, 2, 2), C_GOLD))
	return rule
