extends Node
## Renders real screens at real device sizes, without a device:
##   godot --path game res://tests/shots/shots.tscn -- --no-save --out=/tmp/shots [--only=table,shop] [--device=phone,pad]
## Used to review the layout, and for the README and store pictures.

const DEVICES := {
	"phone": [Vector2i(1206, 2622), Rect2(0, 186, 1206, 2334)],  # iPhone 17 Pro
	"14": [Vector2i(1170, 2532), Rect2(0, 141, 1170, 2289)],  # iPhone 14
	"max": [Vector2i(1320, 2868), Rect2(0, 186, 1320, 2580)],
	"se": [Vector2i(750, 1334), Rect2(0, 40, 750, 1294)],
	"android": [Vector2i(1080, 2400), Rect2(0, 100, 1080, 2230)],
	"pad": [Vector2i(2420, 1668), Rect2(0, 48, 2420, 1580)],  # iPad Pro 11
	"pad_tall": [Vector2i(1668, 2420), Rect2(0, 48, 1668, 2332)],
	"mac": [Vector2i(2880, 1800), Rect2(0, 0, 2880, 1800)],
	"deck": [Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
	"hd": [Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
}

var out := "/tmp/shots"
var only: PackedStringArray = []
var devices: PackedStringArray = ["phone"]
var view: SubViewport
var main: Main


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a.begins_with("--device="):
			devices = a.trim_prefix("--device=").split(",")
		elif a.begins_with("--text="):
			App.settings.values.text_size = a.trim_prefix("--text=").to_int()
		elif a == "--contrast":
			App.settings.values.high_contrast = true
		elif a == "--left":
			App.settings.values.left_handed = true
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	OS.low_processor_usage_mode = false  # otherwise a still screen never draws again
	seed(7)
	for d in devices:
		await _device(d)
	get_tree().quit()


func _device(device: String) -> void:
	view = SubViewport.new()
	view.size = DEVICES[device][0]
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.gui_embed_subwindows = true
	add_child(view)
	main = load("res://main.tscn").instantiate()
	main.safe_px = DEVICES[device][1]
	view.add_child(main)
	await get_tree().process_frame
	for scene: String in Staging.ALL:
		if not only.is_empty() and not only.has(scene):
			continue
		main.close_sheet(true)
		await Staging.stage(scene, main)
		await _settle()
		view.get_texture().get_image().save_png("%s/%s_%s.png" % [out, device, scene])
		print("shot ", device, " ", scene)
	view.queue_free()
	await get_tree().process_frame


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame
	Juice.finish_all()
	for i in 3:
		await get_tree().process_frame
	Juice.finish_all()
	await RenderingServer.frame_post_draw
