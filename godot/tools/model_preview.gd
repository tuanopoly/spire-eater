## Renders a GLB from four sides on a plain background and saves one strip, to check a
## generated model before it goes into the game.
##
##   Godot --path godot --resolution 1600x520 res://tools/model_preview.tscn -- --model=C:/a.glb --out=C:/a.png [--turn=90]
extends Node3D


func _ready() -> void:
	var args := {}
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		args[parts[0]] = parts[1] if parts.size() > 1 else ""
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(args.model, state) != OK:
		push_error("could not read " + args.model)
		get_tree().quit(1)
		return
	var model: Node3D = doc.generate_scene(state)
	add_child(model)
	model.rotation_degrees.y = float(args.get("turn", "0"))

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("d8d4cc")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.6
	add_child(sun)
	sun.look_at_from_position(Vector3(-3, 4, 5), Vector3.ZERO)

	# Frame the model's bounds.
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = mesh.global_transform * mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	var center := box.get_center()
	var radius := box.size.length() / 2
	var camera := Camera3D.new()
	camera.fov = 30
	add_child(camera)
	var dist := radius / tan(deg_to_rad(15)) * 1.05

	var shots: Array[Image] = []
	for angle in [0, 90, 180, 270]:
		var dir := Vector3(sin(deg_to_rad(angle)), 0.15, cos(deg_to_rad(angle))).normalized()
		camera.look_at_from_position(center + dir * dist, center)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		shots.append(get_viewport().get_texture().get_image())
	var w := shots[0].get_width() / 4
	var h := shots[0].get_height()
	var strip := Image.create(w * 4, h, false, shots[0].get_format())
	for i in 4:
		strip.blit_rect(shots[i], Rect2i((shots[i].get_width() - w) / 2, 0, w, h), Vector2i(i * w, 0))
	strip.save_png(args.out)
	print("size ", box.size, " saved ", args.out)
	get_tree().quit()
