extends SceneTree
## Run with a display and -- --test. Captures the real game viewport.
var game
func _initialize():
	call_deferred("run")

func shot(id):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var path="user://"+id+".png"
	var result = root.get_texture().get_image().save_png(path)
	print(ProjectSettings.globalize_path(path)," ",result)

func run():
	if not "--test" in OS.get_cmdline_user_args():
		printerr("Use -- --test to isolate saves")
		quit(2)
		return
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.time = 2.0
	game.low_power = false
	game.checkpoint = -1
	await shot("title")
	game.mode="help"
	game.previous="title"
	await shot("help")
	game.scene(game.Story.OPEN,"title","start")
	game.fading=0
	await shot("story")
	for n in [0,1,4,5,7,13]:
		game.go_to(n)
		game.fading=0
		var w = game.w
		for i in (98 if n>0 else 20):
			w.tick(Vector2.RIGHT if n>0 else Vector2.ZERO,i==82 and n!=13,false,"")
		await shot("stage"+str(n))
	game.change("echo")
	game.elapsed=3.1
	game.fading=0
	await shot("echo")
	game.queue_free()
	await create_timer(.26).timeout
	quit()
