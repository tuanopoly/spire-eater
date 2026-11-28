## A number that belongs to a point in the 3D world but is drawn flat on top of the picture,
## so the colour grading, glow and blur never touch it. It keeps the size a sign of
## `world_height` units would have standing at that point.
##
## It can carry an icon on its left, such as the sword and the skull that mark an enemy as
## safe or deadly without relying on colour, and a dark plate behind it.
class_name WorldLabel
extends Label

var world := Vector3.ZERO
var world_height := 0.58
## Extra size on top, for the pop when a number counts up.
var zoom := 1.0
## How tall the capitals stand as a share of the font size, until the label's owner sets it
var cap := 0.72
var icon: TextureRect
var plate: StyleBoxFlat
var laid_out := 0
## How far the icon reaches out left of the text, worked out with the layout
var reach := 0.0
## True while the screen's edge holds it in from where its point would put it
var held := false
## Whether the screen's edge may hold it in at all. An open chest's EMPTY is not held: it
## floated in the sky at the edge long after its tower had scrolled away.
var hold := true
## Another number this one stands just right of, however wide that one is, such as a
## gain beside the hero's number. Its own point then sets only its height.
var beside: WorldLabel

## The font sizes a label may be drawn at, each about 12% above the last. Godot keeps a
## separate set of glyph pictures for every size and outline it draws, so a label that
## took the exact size of its point made a new set nearly every frame of a zoom: on
## 2026-10-03 one level clear left 251 sizes of the numbers' font and 451 MB of texture.
## A label is now drawn at the step just above its size and shrunk to fit.
const STEP := 1.122462   # the sixth root of 2


## The smallest step that is at least `want` pixels.
static func raster(want: float) -> int:
	return int(round(8.0 * pow(STEP, ceilf(log(maxf(want, 8.0) / 8.0) / log(STEP) - 0.001))))


func _init(font: Font, height := 0.58, with_plate := false) -> void:
	world_height = height
	# It waits off the screen until its first place(). A number made between two frames,
	# such as a gain, was drawn for one frame in the top-left corner before it was placed.
	position = Vector2(-100000, -100000)
	label_settings = LabelSettings.new()
	label_settings.font = font
	label_settings.outline_color = Color(0.1, 0.06, 0.14)
	label_settings.shadow_color = Color(0, 0, 0, 0.35)
	label_settings.shadow_offset = Vector2(0, 3)
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The plate is see-through unless asked for
	plate = StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.06, 0.12, 0.78 if with_plate else 0.0)
	add_theme_stylebox_override("normal", plate)


## Shows a picture left of the text, or none.
func set_icon(texture: Texture2D) -> void:
	if texture == null:
		if icon != null:
			icon.visible = false
	else:
		if icon == null:
			icon = TextureRect.new()
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(icon)
		icon.texture = texture
		icon.visible = true
	laid_out = 0   # lay out again on the next place()


func place(camera: Camera3D) -> void:
	if not visible:
		return
	var at := camera.unproject_position(world)
	var px := (at - camera.unproject_position(world + Vector3(0, world_height, 0))).length() * zoom
	var want := maxf(px / cap, 8.0)
	var font_size := raster(want)
	var k := want / font_size
	# Only a new size lays the label out again. Setting the plate every frame made every
	# number redraw every frame, which a phone's browser felt.
	if laid_out != font_size:
		laid_out = font_size
		label_settings.font_size = font_size
		# The outline, icon and plate follow the height of the digits, which is the same
		# in every font, and not the font size, which is not
		var em := font_size * cap / 0.72
		label_settings.outline_size = maxi(int(em * 0.24), 2)
		size = Vector2.ZERO
		# The icon stands left of the text, outside the label's own box, and the two
		# together are centred on the point. The plate reaches out to cover both.
		var pad := em * 0.2
		reach = 0.0
		if icon != null and icon.visible:
			var side := em * 0.95
			reach = side + em * 0.06
			icon.size = Vector2(side, side)
		plate.set_corner_radius_all(int(em * 0.3))
		plate.expand_margin_left = pad + reach
		plate.expand_margin_right = pad
	var fit := get_minimum_size()
	if size != fit:
		size = fit
	if scale.x != k:
		scale = Vector2(k, k)
	# Its size on the screen, which the shrinking sets
	var shown := size * k
	if icon != null and icon.visible:
		var icon_at := Vector2(-reach, (size.y - icon.size.y) / 2)
		if icon.position != icon_at:
			icon.position = icon_at
		# The label's colour is set on its modulate, which tints its children too. The
		# pixel icons carry their own colours, and the skull's bone face must stay light
		# for colourblind players (2026-10-07), so the icon undoes the tint and keeps
		# only the fade.
		var m := modulate
		var own := Color(1.0 / maxf(m.r, 0.05), 1.0 / maxf(m.g, 0.05), 1.0 / maxf(m.b, 0.05))
		if icon.modulate != own:
			icon.modulate = own
	var spot := at - shown / 2 + Vector2(reach * k / 2, 0)
	if is_instance_valid(beside) and beside.visible:
		spot.x = beside.box().end.x + reach * k + want * 0.15
	# A number near the screen's edge is kept whole, a little in from the edge, so the half
	# of the next tower a phone shows can be read without swiping. Once its point has gone
	# past the edge it slides out after it, so a far tower's numbers do not crowd the edge.
	var screen := get_viewport_rect().size
	var edge := want * 0.3
	var free := spot
	if hold:
		free.x = minf(free.x, screen.x - edge - shown.x + maxf(at.x - screen.x, 0.0) * 2.0)
		free.x = maxf(free.x, edge + reach * k - maxf(-at.x, 0.0) * 2.0)
		free.y = minf(free.y, screen.y - edge - shown.y + maxf(at.y - screen.y, 0.0) * 2.0)
		free.y = maxf(free.y, edge - maxf(-at.y, 0.0) * 2.0)
	held = free != spot
	if position != free:
		position = free


## The rectangle it covers on the screen, its icon included.
func box() -> Rect2:
	return Rect2(position.x - reach * scale.x, position.y, (size.x + reach) * scale.x, size.y * scale.y)
