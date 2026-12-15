extends SceneTree
## Replays gameplay in fixed ticks; uses the same input path as the player.
const World = preload("res://scripts/world.gd")
const Routes = preload("res://scripts/routes.gd")
var failures := 0
var checks := 0

func check(ok,what):
	checks += 1
	if not ok:
		printerr("FAIL ",what)
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	mechanics()
	more_mechanics()
	for id in Routes.BOSS+1:
		replay(id)
	if "--test" in OS.get_cmdline_user_args():
		await flow()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func mechanics():
	var w = World.new(0)
	check(w.pos.y==w.ground_at(w.pos.x),"start on roof")
	w.tick(Vector2.RIGHT,true,false,"")
	check(not w.grounded and w.vel.y<0,"jump")
	for i in 10:
		w.tick(Vector2.RIGHT,false,false,"")
	w.tick(Vector2.RIGHT,false,true,"")
	check(w.dash_cd>0 and w.evade_time>0 and w.dash>w.evade_time,"evade timing")
	w.damage(0,20)
	check(w.hp==100,"dash invulnerability")
	for kind in ["paper","lamp","bier","tile","bolt","enemy"]:
		w = World.new(0)
		w.pads.clear()
		w.pos = Vector2(400,200)
		w.grounded = false
		w.dash_cd = .4
		if kind=="enemy":
			w.spawn("guard",400,280,390,440)
		else:
			w.pad(kind,400,200)
			w.pads[0].base.x=0 if kind=="bier" else 400
			if kind=="bier":
				w.pads[0].base.x=PI*128
		w.tick(Vector2.RIGHT,true,false,"")
		check(w.chain==1 and w.vel.y<0 and w.dash_cd==0,kind+" step")
		w.tick(Vector2.RIGHT,true,false,"")
		check(w.chain==1,kind+" duplicate")
	w = World.new(0)
	for action in ["light_attack","light_attack","heavy_attack"]:
		w.tick(Vector2.ZERO,false,false,action)
		if action=="heavy_attack":
			check(w.attack=="break","combo finisher")
		for i in 21:
			w.tick(Vector2.ZERO,false,false,"")
	check(w.qi==35,"no energy on miss")
	w = World.new(13)
	var boss = w.enemies[0]
	w.pos.x = boss.pos.x-70
	boss.phase = "tell"
	boss.timer = .18
	w.tick(Vector2.RIGHT,false,true,"")
	for i in 6:
		w.tick(Vector2.RIGHT,false,false,"")
	check(boss.hp==World.BOSS_HP-65,"perfect crossing hits once")
	w = World.new(7)
	var brittle = w.roofs.filter(func(r):return r.kind=="brittle")[0]
	w.pos = Vector2(brittle.x+50,brittle.y)
	for i in 38:
		w.tick(Vector2.ZERO,false,false,"")
	check(brittle.gone>0 and w.pads.any(func(p):return p.kind=="tile"),"collapsing roof makes targets")
	w = World.new(0)
	w.pos = w.note
	w.tick(Vector2.ZERO,false,false,"")
	check(w.note_taken,"ledger")
	w = World.new(0)
	w.hp = 8
	w.damage(1,19)
	check(w.hp==0,"lethal hit")

func replay(id):
	var w = World.new(id)
	var rage = false
	for frame in 60*200:
		var dir = 1
		var down = 0
		var attack = ""
		var jump = false
		var dash = false
		if w.locked:
			var e = w.enemies[0]
			var dx = e.pos.x-w.pos.x
			var dy = e.pos.y-w.pos.y
			dir = signf(dx) if absf(dx)>64 or w.face*dx<0 else 0
			if absf(dx)<120 and absf(dy)<78 and (w.grounded or absf(dy+w.vel.y*.09)<78):
				if w.attack_time<.12:
					attack = "special" if w.qi>=50 else ("heavy_attack" if w.grounded else "light_attack")
			if dy<-72 and w.grounded and absf(dx)<200:
				jump = true
			if dy>80 and w.grounded:
				down = 1
				jump = true
			if e.phase=="tell" and e.timer<.125 and absf(dx)<175:
				if e.move=="quake":
					jump = true
				else:
					dir = signf(dx)
					dash = true
			rage = rage or e.rage
		else:
			jump = w.grounded and (w.pos.x>w.length-275 or frame%11==0)
			if not w.grounded and w.vel.y>0 and w.pos.x<w.length-350:
				jump = frame%7==0
		w.tick(Vector2(dir,down),jump,dash,attack)
		w.sounds.clear()
		if w.finished or w.hp<=0:
			print(id," ",w.name,"  ",frame/60.0,"s hp=",w.hp," steps=",w.steps," best=",w.best," kills=",w.kills)
			break
	check(w.finished and w.hp>0,"clear "+w.name+" at "+str(w.pos)+" enemies="+str(w.enemies.size()))
	if id==Routes.BOSS:
		check(rage,"phase 2")

func flow():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.checkpoint = -1
	game.accept()
	check(game.mode=="dialogue","menu")
	game.advance()
	check(game.mode=="play" and game.w.stage==0,"opening")
	game.go_to(4)
	game.w.finished = true
	game.w.pos=Vector2(game.w.length-104,game.w.exit_y)
	game._physics_process(World.STEP)
	game.advance()
	check(game.mode=="knock","signal")
	for i in 3:
		game.page_time = .5
		game.accept()
	check(game.mode=="echo","three presses")
	game.elapsed=8
	game._physics_process(World.STEP)
	game.advance()
	check(game.mode=="play" and game.w.stage==5,"chase")
	for id in [7,9,11]:
		game.go_to(id)
		game.w.enemies.clear()
		game.w.finished = true
		game._physics_process(World.STEP)
		check(game.mode=="dialogue","interlude %d"%id)
		game.advance()
		check(game.w.stage==id+1 and game.mode=="play","interlude resumes")
	game.go_to(12)
	game.w.finished=true
	game._physics_process(World.STEP)
	game.advance()
	check(game.w.stage==13 and game.mode=="play","iron")
	game.w.enemies.clear()
	game._physics_process(World.STEP)
	game.advance()
	check(game.mode=="ending","ending")
	game.go_to(14)
	game.practice_time=.001
	game._physics_process(World.STEP)
	check(game.mode=="result" and game.checkpoint==13,"training preserves save")
	var saved = ConfigFile.new()
	check(saved.load(game.file_path)==OK and saved.get_value("story","stage")==13,"load checkpoint from disk")
	game.go_to(5)
	game.w.hp = 0
	game._physics_process(World.STEP)
	check(game.mode=="dead","death screen")
	game.accept()
	check(game.mode=="play" and game.w.hp==100 and game.w.stage==5,"restart from checkpoint")
	await create_timer(.12).timeout
	game.queue_free()
	await create_timer(.27).timeout

func more_mechanics():
	var w = World.new(0)
	w.tick(Vector2.DOWN,true,false,"")
	for i in 43:
		w.tick(Vector2.ZERO,false,false,"")
	check(w.grounded and w.pos.y==Routes.ROAD,"drop to street")
	w = World.new(0)
	w.pos = Vector2(350,307) # left edge of second roof, away from the lamp
	w.grounded = false
	w.tick(Vector2.ZERO,true,false,"")
	check(w.vel.y<0 and w.wall_used!=null,"wall kick")
	w = World.new(1)
	w.pos = Vector2(w.length-100,w.exit_y)
	w.tick(Vector2.ZERO,false,false,"")
	check(not w.finished and w.required_steps>0,"step goal is enforced")
	w = World.new(0)
	w.pads.clear()
	w.pad("bier",300,392)
	w.update_targets()
	w.pos = w.pads[0].pos-Vector2(0,.3)
	w.vel = Vector2(0,60)
	w.tick(Vector2.ZERO,false,false,"")
	check(w.ride!=null,"land on moving coffin")
	var initial = w.pos
	for i in 8:
		w.tick(Vector2.ZERO,false,false,"")
	check(w.pos.distance_to(initial)>1 and w.grounded,"coffin carries passenger")
	w.tick(Vector2.ZERO,true,false,"")
	check(w.steps==1 and w.vel.y<0,"leap from coffin")
	w = World.new(13)
	w.collapse()
	check(w.roofs.any(func(r):return r.gone>0) and w.pads.any(func(p):return p.kind=="tile"),"boss damages eaves")
	w = World.new(0)
	w.tick(Vector2.ZERO,false,false,"special")
	check(w.qi==35 and w.attack=="","insufficient energy")
	w.qi = 50
	w.tick(Vector2.ZERO,false,false,"special")
	check(w.qi==0 and w.attack=="special","special consumes 50")
