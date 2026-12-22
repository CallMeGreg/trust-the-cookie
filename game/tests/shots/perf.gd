extends Node
## Is a still screen really still, and how heavy is a frame?
##   godot --path game res://tests/shots/perf.tscn -- --no-save

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	get_window().size = Vector2i(603, 1311)
	var main: Main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	for scene: String in ["title", "dawn", "table", "table_last", "table_pick", "lucky_break", "shop", "slips_sealed", "check", "won", "settings"]:
		await Staging.stage(scene, main)
		for i in 5:
			await get_tree().process_frame
		Juice.finish_all()
		await get_tree().create_timer(0.8).timeout
		var drawn := Engine.get_frames_drawn()
		var spent := 0.0
		var ticks := 0
		var start := Time.get_ticks_msec()
		while Time.get_ticks_msec() - start < 2000:
			await get_tree().process_frame
			spent += Performance.get_monitor(Performance.TIME_PROCESS)
			ticks += 1
		print("%-14s idle redraws %5.1f/s   draw calls %4d   script+ui %.2f ms   textures %d MB   nodes %d   orphans %d" % [scene, (Engine.get_frames_drawn() - drawn) / 2.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), 1000.0 * spent / ticks,
			Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
			Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)])
	print_orphan_nodes()
	get_tree().quit()
