extends Node

const World = preload("res://scripts/world.gd")
const Routes = preload("res://scripts/routes.gd")
const Story = preload("res://scripts/story.gd")
const Sound = preload("res://scripts/sound.gd")
const SAVE = "user://night.cfg"
const MENU_Y = 388
const MENU_X = 109
const MENU_GAP = 53
var w = World.new(0)
var sound = Sound.new()
var mode = "title"
var menu = 0
var previous = ""
var resume_mode = ""
var talk = []
var line = 0
var bg = "title"
var after = ""
var time = 0.0
var elapsed = 0.0
var page_time = 0.0
var knocks = 0
var wave = 0
var checkpoint = -1
var records = []
var practice_best = 0
var practice_time = 60.0
var pad = false
var fading = 0.0
var confirm_reset = false
var closing := false
var config = ConfigFile.new()
var file_path = SAVE

func _ready():
	get_tree().auto_accept_quit = false
	add_child(sound)
	bind("left",[KEY_LEFT,KEY_A],JOY_BUTTON_DPAD_LEFT,JOY_AXIS_LEFT_X,-1)
	bind("right",[KEY_RIGHT,KEY_D],JOY_BUTTON_DPAD_RIGHT,JOY_AXIS_LEFT_X,1)
	bind("up",[KEY_UP,KEY_W],JOY_BUTTON_DPAD_UP,JOY_AXIS_LEFT_Y,-1)
	bind("down",[KEY_DOWN,KEY_S],JOY_BUTTON_DPAD_DOWN,JOY_AXIS_LEFT_Y,1)
	bind("jump",[KEY_SPACE],JOY_BUTTON_A)
	bind("evade",[KEY_SHIFT,KEY_L],JOY_BUTTON_B)
	bind("light_attack",[KEY_J],JOY_BUTTON_X)
	bind("heavy_attack",[KEY_K],JOY_BUTTON_Y)
	bind("special",[KEY_I],JOY_BUTTON_LEFT_SHOULDER)
	bind("pause",[KEY_ESCAPE,KEY_P],JOY_BUTTON_START)
	bind("accept",[KEY_ENTER,KEY_KP_ENTER,KEY_E],JOY_BUTTON_A)
	bind("skip",[KEY_TAB],JOY_BUTTON_Y)
	bind("mute",[KEY_M],JOY_BUTTON_BACK)
	if "--test" in OS.get_cmdline_user_args():
		file_path = "user://test.cfg"
	if config.load(file_path)==OK:
		checkpoint = clampi(config.get_value("story","stage",-1),-1,Routes.BOSS)
		records = config.get_value("story","found",[])
		practice_best = config.get_value("training","best",0)
		sound.silent = config.get_value("options","mute",false)
	var adapter = RenderingServer.get_video_adapter_name().to_lower()
	low_power = config.get_value("options","low_power","llvmpipe" in adapter or "swiftshader" in adapter)
	if not Input.get_connected_joypads().is_empty():
		pad = true

func bind(action,keys,button,axis=-1,direction=0):
	if InputMap.has_action(action):
		return
	InputMap.add_action(action,.32)
	for key in keys:
		var event = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action,event)
	var joy = InputEventJoypadButton.new()
	joy.button_index = button
	InputMap.action_add_event(action,joy)
	if axis!=-1:
		var stick = InputEventJoypadMotion.new()
		stick.axis = axis
		stick.axis_value = direction
		InputMap.action_add_event(action,stick)

func save_game():
	config.set_value("story","stage",checkpoint)
	config.set_value("story","found",records)
	config.set_value("training","best",practice_best)
	config.set_value("options","mute",sound.silent)
	config.set_value("options","low_power",low_power)
	if config.save(file_path)!=OK:
		push_warning("기록 저장 실패")

func change(next):
	mode = next
	adjust_pixels()
	elapsed = 0
	page_time = 0
	menu = 0
	confirm_reset = false
	fading = .25

func scene(lines,image,next):
	talk = lines
	line = 0
	after = next
	bg = image
	change("dialogue")
	if image=="knock":
		wave = 0

func go_to(id):
	w = World.new(id)
	if id!=Routes.PRACTICE:
		checkpoint = id
		w.note_taken = records.has(id)
		save_game()
	else:
		practice_time = 60
	change("play")

func advance():
	match after:
		"start": go_to(0)
		"knock":
			knocks = 0
			change("knock")
		"chase": go_to(5)
		"mill": go_to(8)
		"ferry": go_to(10)
		"promise": go_to(12)
		"fight": go_to(Routes.BOSS)
		"ending": change("ending")

func choices():
	if mode=="title":
		if confirm_reset:
			return ["취소","처음부터 시작"]
		var items = ["새 이야기","경공 수련","조작법"]
		if not OS.has_feature("web"):
			items.append("게임 종료")
		if checkpoint>=0:
			items.push_front("이어하기")
		return items
	if mode=="paused":
		return ["계속하기","구간 재시작","장례 명부","조작법","제목으로"]
	if mode=="dead" or mode=="result":
		return ["다시 도전","제목으로"]
	return []

func menu_at(point):
	var x0 = MENU_X if mode=="title" else 503
	var y0 = MENU_Y if mode=="title" else 347
	if point.x<x0-12 or point.x>x0+290:
		return -1
	var row = floori((point.y-y0+31)/MENU_GAP)
	return row if row>=0 and row<choices().size() else -1

func _input(event):
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value)>.4):
		pad = true
	if event is InputEventKey or event is InputEventMouseButton:
		pad = false
	if event is InputEventKey and event.pressed and event.keycode==KEY_F10 and not event.echo:
		low_power = not low_power
		adjust_pixels()
		save_game()
		w.message("저사양 모드" if low_power else "고화질 모드",1.5)
	if event is InputEventKey and event.pressed and event.keycode==KEY_F11 and not event.echo:
		var full = DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		var row = menu_at(event.position/1.5)
		if row>=0:
			menu = row
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if row>=0 or choices().is_empty():
				accept()

func accept():
	match mode:
		"title","paused","dead","result":
			sound.play("wood1")
			match choices()[menu]:
				"이어하기": go_to(checkpoint)
				"새 이야기","처음부터 시작":
					if checkpoint>=0 and not confirm_reset:
						confirm_reset = true
						menu = 0
						return
					checkpoint = -1
					records = []
					save_game()
					scene(Story.OPEN,"title","start")
				"취소": confirm_reset = false
				"경공 수련": go_to(Routes.PRACTICE)
				"장례 명부": change("journal")
				"조작법":
					previous = mode
					change("help")
				"계속하기": change(resume_mode)
				"구간 재시작","다시 도전": go_to(w.stage)
				"제목으로": change("title")
				"게임 종료": _notification(NOTIFICATION_WM_CLOSE_REQUEST)
		"help": change(previous)
		"journal": change("paused")
		"dialogue":
			if page_time<.14:
				return
			if after=="knock" and line==0 and elapsed<1.1:
				return
			if line==talk.size()-1:
				advance()
			else:
				sound.play("wood0",1.16,-12)
				line += 1
				page_time = 0
		"knock":
			if page_time>.12:
				sound.play("wood1" if knocks<2 else "wood0")
				page_time = 0
				knocks += 1
				if knocks==3:
					wave = 0
					change("echo")
		"ending":
			if elapsed>.6:
				change("title")

func _physics_process(dt):
	time += dt
	elapsed += dt
	page_time += dt
	fading = maxf(0,fading-dt)
	var playing = mode=="play"
	sound.mix("knock" if mode=="dialogue" and after=="knock" and line<2 else mode,playing and (absf(w.vel.x)>150 or w.chain>0),
		playing and (w.stage==Routes.BOSS or w.enemies.any(func(e):return absf(e.pos.x-w.pos.x)<390)),dt)
	if Input.is_action_just_pressed("mute"):
		sound.silent = not sound.silent
		save_game()
	if Input.is_action_just_pressed("pause"):
		if playing:
			resume_mode = mode
			change("paused")
		elif mode=="paused":
			change(resume_mode)
		elif mode=="journal":
			change("paused")
		elif mode=="help":
			change(previous)
		elif mode=="title":
			confirm_reset = false
			menu = 0
		elif mode=="result" or mode=="dead":
			change("title")
		return
	if mode=="play":
		var action = ""
		for key in ["special","heavy_attack","light_attack"]:
			if Input.is_action_just_pressed(key):
				action = key
				break
		w.tick(Input.get_vector("left","right","up","down"),Input.is_action_just_pressed("jump"),Input.is_action_just_pressed("evade"),action)
		for key in w.sounds:
			sound.play(key,1+w.chain*.04 if key=="step" else randf_range(.94,1.04))
		w.sounds.clear()
		if w.note_taken and not records.has(w.stage):
			records.append(w.stage)
			save_game()
		if w.stage==Routes.PRACTICE:
			practice_time -= dt
			if practice_time<=0:
				practice_best = maxi(practice_best,w.best)
				save_game()
				change("result")
			elif w.finished:
				var old = w
				w = World.new(Routes.PRACTICE)
				w.steps = old.steps
				w.best = old.best
		elif w.hp<=0:
			change("dead")
		elif w.finished:
			sound.play("seal")
			match w.stage:
				Routes.COFFIN: scene(Story.KNOCK,"knock","knock")
				7: scene(Story.MILL,"town","mill")
				9: scene(Story.FERRY,"knock","ferry")
				11: scene(Story.PROMISE,"memory","promise")
				12: scene(Story.IRON,"iron","fight")
				Routes.BOSS: scene(Story.END,"ledger","ending")
				_: go_to(w.stage+1)
		return
	if mode=="echo":
		if wave<30 and elapsed>.68+wave*.13:
			sound.play("wood0" if wave%3==2 else "wood1",randf_range(.65,1.36),-minf(15,wave*.6))
			wave += 1
		if elapsed>4.48 and wave==30:
			sound.play("boom")
			wave += 1
		if elapsed>7.7 or (elapsed>4.6 and Input.is_action_just_pressed("accept")):
			scene(Story.CHASE,"town","chase")
		return
	if mode=="dialogue":
		if after=="knock" and line==0 and wave<3 and elapsed>[.08,.63,.82][wave]:
			sound.play("wood0" if wave==0 else "wood1")
			wave += 1
		if Input.is_action_just_pressed("skip"):
			advance()
			return
	if choices().size()>0:
		var change_row = int(Input.is_action_just_pressed("down"))-int(Input.is_action_just_pressed("up"))
		if change_row:
			menu = posmod(menu+change_row,choices().size())
			sound.play("wood0",1.22,-11)
	if Input.is_action_just_pressed("accept") or Input.is_action_just_pressed("jump"):
		accept()

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree() and not closing:
		closing = true
		set_process_input(false)
		set_physics_process(false)
		sound.shutdown()
		# Let the audio server release the looping streams before tearing down.
		await get_tree().create_timer(.16).timeout
		get_tree().quit()

# F10 keeps the game simulation at 60 Hz and renders the action at one pixel
# per world unit. Story illustrations and menus always use the full window.
var low_power = false

func adjust_pixels():
	var small = low_power and mode=="play"
	var window = get_window()
	var target_size = Vector2i(960,540) if small else Vector2i(1920,1080)
	if window.content_scale_size==target_size:
		return
	window.content_scale_size = target_size
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if small else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	$Stage.scale = Vector2.ONE * (1.0 if small else 2.0)
	$Interface.scale = Vector2.ONE * (.75 if small else 1.5)
