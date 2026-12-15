extends Node

var layers = {}
var clips = {}
var silent = false

func _ready():
	for key in ["theme","run","battle","rain"]:
		var player = AudioStreamPlayer.new()
		player.stream = load("res://audio/"+key+".ogg")
		player.stream.loop = true
		player.volume_db = -60
		add_child(player)
		layers[key] = player
	for key in ["boom","hit","impact","seal","step","warning","wind","wood0","wood1"]:
		clips[key] = load("res://audio/"+key+".wav")
	for channel in layers.values():
		channel.play()

func play(key, pitch=1.0, gain=0.0):
	if silent or get_child_count()>26:
		return
	var player = AudioStreamPlayer.new()
	player.stream = clips[key]
	player.pitch_scale = pitch
	player.volume_db = {"wind":-17,"step":-10,"boom":-5,"seal":-9}.get(key,-5)+gain
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func mix(mode, moving, danger, dt):
	var quiet = mode in ["knock","echo","paused","help","dead","journal"]
	var levels = {"rain":-24 if quiet else -16,"theme":-57 if quiet else -9,
		"run":-10 if moving and not quiet else -57,"battle":-8 if danger and not quiet else -57}
	for key in layers:
		layers[key].volume_db = move_toward(layers[key].volume_db,-72 if silent else levels[key],dt*53)

func shutdown():
	for channel in get_children():
		channel.stop()
		channel.stream = null
	layers.clear()
