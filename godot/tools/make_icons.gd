## Draws the gear to sprites/ui/ as a 96-pixel picture. The four power-up icons are drawn
## pictures since 2026-10-02, made by art/tools/power_icons.py. The label's sword and skull
## are pixel art since 2026-10-02, cut by art/tools/ui_pixel.py, which also gives the skull
## its bone face (2026-10-07); they are no longer drawn here, so this cannot overwrite them.
## Run it again after changing a path or a colour, then let the editor import the pictures:
##
##   godot --headless --path godot --script tools/make_icons.gd
extends SceneTree

const STYLE := 'stroke-linejoin="round" stroke-linecap="round"'
const EDGE := "#1a0f24"
const ICONS := {
	# A gear for the settings button: a toothed ring round a hub
	"gear": '<g fill="none" stroke="#f2e6c8" %s><circle cx="12" cy="12" r="8.2" stroke-width="3.4" stroke-dasharray="3.4 3.04" stroke-linecap="butt"/><circle cx="12" cy="12" r="5.6" stroke-width="3"/></g>',
}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://sprites/ui")
	for id in ICONS:
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">%s</svg>' % (ICONS[id] % STYLE)
		var image := Image.new()
		if image.load_svg_from_string(svg, 4.0) != OK:
			printerr("could not draw ", id)
			continue
		image.save_png("res://sprites/ui/%s.png" % id)
		print("drew ", id)
	quit()
