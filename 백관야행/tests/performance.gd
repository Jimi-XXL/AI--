extends SceneTree
## Render a fixed five-second sample using the active renderer (not --headless).
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or not "--test" in OS.get_cmdline_user_args():
		printerr("Use a display and pass -- --test")
		quit(2)
		return
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.low_power = "--low" in OS.get_cmdline_user_args()
	game.go_to(6)
	await create_timer(1.0).timeout
	var start = Time.get_ticks_msec()
	var frames = Engine.get_frames_drawn()
	Input.action_press("right")
	for i in 10:
		Input.action_press("jump")
		await create_timer(.10).timeout
		Input.action_release("jump")
		await create_timer(.4).timeout
	Input.action_release("right")
	var fps = (Engine.get_frames_drawn()-frames)*1000.0/(Time.get_ticks_msec()-start)
	print(RenderingServer.get_video_adapter_name()," ",root.size," rendered fps = ",fps)
	game.queue_free()
	await create_timer(.3).timeout
	quit()
