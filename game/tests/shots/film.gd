extends Node
## Film strips of the moments that matter, to judge motion frame by frame:
##   godot --fixed-fps 60 --path game res://tests/shots/film.tscn -- --no-save --out=/tmp/film --only=crack,score

var out := "/tmp/film"
var only: PackedStringArray = []
var view := SubViewport.new()
var main: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	OS.low_processor_usage_mode = false
	seed(3)
	view.size = Vector2i(603, 1311)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	main = load("res://main.tscn").instantiate()
	main.safe_px = Rect2(0, 93, 603, 1167)
	view.add_child(main)
	await get_tree().process_frame
	await _scene("crack", "table", func() -> void: main.screen._crack_cookie(1), 14, 3)
	await _scene("keep", "table_boxing", func() -> void: main.screen._keep(0), 12, 3)
	await _scene("swap", "table", func() -> void: main.screen._swap(1), 10, 3)
	await _scene("sendback", "table", func() -> void: main.screen._send_back(), 12, 3)
	await _scene("score", "table_boxing", func() -> void:
		App.run.keep(0)
		main.screen._sync(false)
		App.run.s.lesson = true  # no box question after the last cookie
		App.run.s.day = 1
		main.screen._crack_cookie(1), 16, 9)
	await _scene("lucky", "table_boxing", func() -> void:
		App.run.keep(0)
		App.run.s.box = Staging.c(1, 2)
		App.run.s.plate[1] = Staging.c(22, 2)
		main.screen._sync(false)
		main.screen._crack_cookie(1), 21, 10)
	await _scene("big", "slips_sealed", func() -> void: main.screen._cookie.snap(), 14, 4)
	await _scene("check", "check", func() -> void: main.screen.enter(), 12, 4)
	get_tree().quit()


func _scene(title: String, stage: String, action: Callable, count: int, every: int) -> void:
	if not only.is_empty() and not only.has(title):
		return
	await Staging.stage(stage, main)
	for i in 6:
		await get_tree().process_frame
	Juice.finish_all()
	await get_tree().process_frame
	action.call()
	var frames: Array[Image] = []
	for i in count:
		await RenderingServer.frame_post_draw
		frames.append(view.get_texture().get_image())
		for k in every:
			await get_tree().process_frame
	var size := frames[0].get_size() / 2
	var columns := mini(count, 7)
	var sheet := Image.create(size.x * columns, size.y * ceili(float(count) / columns), false, Image.FORMAT_RGBA8)
	for i in count:
		frames[i].resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		frames[i].convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(frames[i], Rect2i(Vector2i.ZERO, size), Vector2i((i % columns) * size.x, (i / columns) * size.y))
	sheet.save_jpg("%s/%s.jpg" % [out, title], 0.9)
	print("film ", title)
	Juice.finish_all()
