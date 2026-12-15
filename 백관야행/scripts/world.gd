extends RefCounted

const Routes = preload("res://scripts/routes.gd")
const Footing = preload("res://scripts/footing.gd")
const MAX_HP = 100
const STEP = 1.0/60
const GRAVITY = 1390.0
const RUN = 304
const BOSS_HP = 2650
const JADE = Color("89efd7")
const GOLD = Color("ffd38b")
const RED = Color("ff503e")

var stage: int
var name: String
var mission: String
var bark: String
var locked := false
var length: float
var floor_y := Routes.ROAD
var roofs := []
var enemies := []
var pads := []
var fx := []
var sounds := []
var profiles = Footing.profiles()
var note := Vector2(-1000,-1000)
var note_taken := false
var pos := Vector2(138,310)
var vel := Vector2.ZERO
var face := 1.0
var camera := 0.0
var clock := 0.0
var shake := 0.0
var hp := MAX_HP
var qi := 35
var grounded := true
var standing = null
var drop_from = null
var ride = null
var required_steps := 0
var coyote := 0.0
var jump_buffer := 0.0
var dash := 0.0
var dash_cd := 0.0
var evade_time := 0.0
var invul := 0.0
var hurt := 0.0
var boost := 0.0
var attack := ""
var attack_time := 0.0
var attack_length := 0.0
var attack_buffer := 0.0
var buffered := ""
var combo := 0
var combo_window := 0.0
var struck := false
var chain := 0
var best := 0
var steps := 0
var kills := 0
var finished := false
var notice := ""
var notice_time := 0.0
var wall_used = null
var flash := 0.0
var stop := 0.0
var next_rock := 2.2
var trail := []
var exit_y := 310.0
var debris_bonus := 0.0
var waves_left := 0
var wave_delay := 0.0

func _init(id: int):
	stage = id
	Routes.make(self,id)
	required_steps = {1:2,2:3,3:4,6:4,7:5,9:6,10:6,12:7}.get(stage,0)
	if id == Routes.BOSS:
		pos.y = floor_y
	standing = surface_at(pos)
	exit_y = ground_at(length-110)
	if id == Routes.COFFIN:
		exit_y = 368

func platform(x,y,width,kind):
	roofs.append({"x":x,"y":y,"w":width,"kind":kind,"break_in":-1.0,"gone":0.0})

func pad(kind,x,y,vx=0,vy=0):
	pads.append({"kind":kind,"pos":Vector2(x,y),"base":Vector2(x,y),"v":Vector2(vx,vy),
		"rest":0.0,"gone":false,"age":0.0})

func spawn(kind,x,y,left,right):
	var life = {"boss":BOSS_HP,"guard":90,"archer":65}[kind]
	enemies.append({"kind":kind,"pos":Vector2(x,y),"left":left,"right":right,"hp":life,"max":life,
		"guard":0,"face":-1,"phase":"wait","timer":0.7,"num":0,"flash":0.0,"rest":0.0,
		"cycles":0,"move":"","rage":false,"follow":false,"above_time":0.0,"target":x,"hit":false,"delay":0.0})

func ground_at(x):
	var y = floor_y
	for r in roofs:
		if r.gone<=0 and x>=r.x and x<=r.x+r.w:
			y = minf(y,r.y)
	return y

func surface_at(p):
	for r in roofs:
		if r.gone<=0 and absf(p.y-r.y)<1 and p.x>=r.x and p.x<=r.x+r.w:
			return r
	return null

func effect(p,kind,col=JADE,duration=.32,dir=1):
	fx.append({"p":p,"kind":kind,"color":col,"time":duration,"life":duration,"dir":dir})

func message(s,time=1.0):
	notice = s
	notice_time = time

func tick(axis: Vector2,jump: bool,evade: bool,action: String):
	if stop>0:
		stop -= STEP
		return
	clock += STEP
	for key in ["invul","evade_time","hurt","boost","dash_cd","dash","jump_buffer","attack_buffer","combo_window","coyote","flash","notice_time"]:
		set(key,maxf(0,get(key)-STEP))
	shake = move_toward(shake,0,STEP*29)
	for f in fx:
		f.time -= STEP
	fx = fx.filter(func(f): return f.time>0)
	for ghost in trail:
		ghost.t -= STEP
	trail = trail.filter(func(g): return g.t>0)
	update_targets()
	if jump:
		jump_buffer = .17
	if action != "":
		buffered = action
		attack_buffer = .19
	if hurt<=0:
		if evade and dash_cd<=0:
			start_dash(axis)
		if dash<=0:
			if absf(axis.x)>.2 and attack_time<=0:
				face = signf(axis.x)
			if jump_buffer>0:
				try_jump(axis)
			if attack_buffer>0 and attack_time<=0:
				start_attack(buffered)
	move_player(axis)
	update_attack()
	for e in enemies:
		if e.hp>0 and absf(e.pos.x-pos.x)<750:
			update_enemy(e)
	enemies = enemies.filter(func(e): return e.hp>0)
	if locked and enemies.is_empty():
		locked = false
		sounds.append("seal")
		message("봉쇄 해제",1.4)
	if not note_taken and pos.distance_to(note+Vector2(0,37))<65:
		note_taken = true
		sounds.append("seal")
		message(Routes.NOTES[stage],5.0)
	if stage == Routes.BOSS:
		finished = enemies.is_empty()
	elif pos.x>=length-151 and absf(pos.y-exit_y)<65:
		if not locked and steps>=required_steps:
			finished = true
		elif steps<required_steps:
			if notice_time<=0:
				message("등롱과 상여를 밟아라  ·  답보 %d회 남음"%(required_steps-steps),1.8)
		elif notice_time<=0:
			message("남은 호위  ·  %d명     ◀" % enemies.size())
	camera = clampf(lerpf(camera,pos.x-395+clampf(vel.x*.29,-115,145),.092),0,length-960)

func start_dash(axis):
	dash = .158
	dash_cd = .64
	evade_time = .135
	attack_time = 0
	attack = ""
	attack_buffer = 0
	if absf(axis.x)>.2:
		face = signf(axis.x)
	if axis.length()<.3:
		axis = Vector2(face,0)
	vel = axis.normalized()*1040
	sounds.append("wind")
	effect(pos-Vector2(0,38),"dash",JADE,.22,face)

func try_jump(axis):
	if grounded and axis.y>.55 and pos.y<floor_y:
		drop_from = standing
		grounded = false
		ride = null
		pos.y += 4
		vel.y = 130
		coyote = 0
		jump_buffer = 0
		return
	if grounded or coyote>0:
		if ride!=null and ride.rest<=0:
			grounded = false
			coyote = 0
			step_on(ride,axis.x)
			ride = null
			return
		vel.y = -627
		grounded = false
		coyote = 0
		jump_buffer = 0
		sounds.append("wind")
		effect(pos,"lift",Color("d1d9ce"))
		return
	var best_target = null
	var distance = 74.0
	for item in pads+enemies:
		if item.rest>0 or item.get("gone",false):
			continue
		var at = target_point(item)
		var diff = at-pos
		if diff.y < -50 or diff.y>69:
			continue
		if diff.length()<distance:
			best_target = item
			distance = diff.length()
	if best_target!=null:
		step_on(best_target,axis.x)
		return
	for r in roofs:
		if r==wall_used or r.gone>0 or r.kind=="road":
			continue
		if pos.y>r.y and pos.y<r.y+114 and minf(absf(pos.x-r.x),absf(pos.x-r.x-r.w))<28:
			wall_used = r
			jump_buffer = 0
			vel = Vector2(face*285,-632)
			effect(pos,"lift")
			sounds.append("wind")
			return

func target_point(item):
	if item.has("hp"):
		return item.pos-Vector2(0,124 if item.kind=="boss" else 80)
	return item.pos

func step_on(item,dir):
	var kind = "enemy" if item.has("hp") else item.kind
	var profile = profiles[kind]
	var at = target_point(item)
	item.rest = profile.delay
	if profile.delay < 0:
		item.gone = true
	if kind=="enemy":
		deal(item,9,14)
	if kind=="tile":
		debris_bonus = 2.7
		message("기와 답보  ·  낙하 공격 강화",1.7)
	vel = Vector2((signf(dir) if absf(dir)>.2 else face)*profile.boost,-profile.lift)
	chain += 1
	best = maxi(best,chain)
	steps += 1
	qi = mini(100,qi+9)
	boost = .22
	wall_used = null
	dash_cd = 0
	jump_buffer = 0
	if attack=="plunge":
		attack_time = 0
		attack = ""
	effect(at,"lift")
	sounds.append("step")

func move_player(axis):
	var old = pos
	if ride!=null and grounded:
		pos.x += ride.v.x*STEP
		pos.y = ride.pos.y
	ride = null
	if dash>0:
		trail.append({"p":pos,"dir":face,"t":.19})
	else:
		if hurt<=0 and boost<=0:
			var target = axis.x * RUN
			if attack_time>0 and grounded:
				target *= .48
			vel.x = move_toward(vel.x,target,STEP*(2650 if grounded else 1490))
		vel.y = minf(900,vel.y+GRAVITY*STEP)
		if attack=="plunge":
			vel.y = 890
	var was_grounded = grounded
	pos += vel*STEP
	pos.x = clampf(pos.x,23,length-23)
	if pos.y<83:
		pos.y = 83
		vel.y = maxf(vel.y,0)
	grounded = false
	standing = null
	if vel.y>=0:
		for r in roofs:
			if r==drop_from or r.gone>0 or pos.x<r.x or pos.x>r.x+r.w:
				continue
			if old.y<=r.y+.5 and pos.y>=r.y:
				pos.y = r.y
				standing = r
		if drop_from!=null and pos.y>drop_from.y+12:
			drop_from = null
		for p in pads:
			if p.kind=="bier" and absf(p.pos.x-pos.x)<52 and old.y<=p.pos.y+.7 and pos.y>=p.pos.y-.7:
				ride = p
				pos.y = p.pos.y
				standing = null
		if standing!=null or ride!=null:
			if standing!=null and standing.kind=="brittle" and standing.break_in<0:
				standing.break_in = .53
				sounds.append("warning")
			grounded = true
			chain = 0
			wall_used = null
			vel.y = 0
			if attack=="plunge":
				strike()
				attack_time = .17
				attack = "land"
				sounds.append("impact")
				shake = 4
				effect(pos,"lift",GOLD)
			if not was_grounded:
				effect(pos,"lift",Color("bcc6bc"),.18)
	if was_grounded and not grounded:
		coyote = .10
	if dash>0 and dash<=STEP:
		vel = vel.limit_length(335)

func start_attack(key):
	attack_buffer = 0
	if key=="special" and qi<50:
		message("내공 50 필요  ·  적중과 답보로 회복")
		return
	var heavy = key=="heavy_attack"
	if combo_window<=0:
		combo = 0
	if key=="special":
		attack = "special"
		qi -= 50
		invul = maxf(invul,.45)
	elif not grounded:
		attack = "plunge" if heavy else "air"
	elif heavy:
		attack = ["heavy","thrust","break"][combo]
	else:
		attack = ["cut","cut2","finish"][combo]
	combo = 0 if heavy or key=="special" else (combo+1)%3
	combo_window = .66
	attack_length = {"heavy":.48,"plunge":.86,"special":.54,"break":.42,"thrust":.31}.get(attack,.24)
	attack_time = attack_length
	struck = false
	if attack=="thrust":
		vel.x = 535*face
		boost = .12
	sounds.append("wind")

func update_attack():
	if attack_time<=0:
		return
	attack_time = maxf(attack_time-STEP,0)
	if attack!="plunge" and not struck and attack_time<attack_length*.71:
		strike()
	if attack_time<=0:
		attack = ""

func strike():
	struck = true
	var power = attack in ["plunge","heavy","break","special"]
	var reach = 224 if attack=="special" else (132 if power else 112)
	var force = {"special":85,"plunge":44,"heavy":32,"break":49,"thrust":24,"finish":26}.get(attack,16)
	var col = JADE if attack=="special" else (GOLD if power else Color("fff7de"))
	effect(pos-Vector2(0,37),attack if attack=="special" else "cut",col,.23,face)
	for e in enemies:
		var diff = e.pos-pos
		if e.hp<=0 or absf(diff.x)>reach or absf(diff.y)>(136 if attack=="special" else 81):
			continue
		if diff.x*face < -32 and attack not in ["special","plunge"]:
			continue
		var damage_value = force
		if attack=="plunge" and debris_bonus>0:
			damage_value = 132
			debris_bonus = 0
			sounds.append("boom")
			effect(pos,"ring",JADE,.6)
		if e.kind=="boss" and e.phase in ["tell","active"] and attack!="plunge":
			damage_value = maxi(1,int(damage_value*.55))
		var guarded = e.phase=="wait" and e.kind!="archer" and diff.x*e.face<=0 and not power
		if e.phase=="stun":
			damage_value *= 2 if power else 1.5
		deal(e,int(damage_value*.45) if guarded else int(damage_value),46 if power else 12)
		if attack!="special":
			qi = mini(100,qi+7)
		if guarded:
			effect(e.pos-Vector2(0,48),"ring",GOLD)
		if power:
			shake = 4
		stop = .056 if power else .029

func deal(e,amount,posture):
	e.hp -= amount
	e.flash = .13
	effect(e.pos-Vector2(0,45),"spark",GOLD,.28)
	sounds.append("hit")
	if e.hp<=0:
		kills += 1
		shake = 5
		effect(e.pos-Vector2(0,56),"ring",GOLD,.49)
		hp = mini(MAX_HP,hp+7)
		return
	if e.phase!="stun":
		e.guard += posture
		if e.guard>= (255 if e.kind=="boss" else 60):
			e.phase = "stun"
			e.guard = 0
			e.timer = 1.55 if e.kind=="boss" else 1.05
			effect(e.pos-Vector2(0,60),"ring",JADE)
			sounds.append("impact")
			message("자세 붕괴  ·  강공격",.85)

func damage(from_x,amount):
	if invul>0 or evade_time>0 or hp<=0:
		return
	hp = maxi(hp-amount,0)
	invul = .92
	hurt = .26
	vel = Vector2(235 if from_x<=pos.x else -235,-206)
	dash = 0
	attack = ""
	attack_time = 0
	shake = 6
	flash = .12
	sounds.append("impact")
	effect(pos-Vector2(0,39),"spark",RED)

func update_targets():
	debris_bonus = maxf(0,debris_bonus-STEP)
	if waves_left>0:
		wave_delay -= STEP
		if wave_delay<=0:
			waves_left -= 1
			drop_rocks(clampf(pos.x+vel.x*.38,126,length-126))
			wave_delay = .77
	for r in roofs:
		r.gone = maxf(0,r.gone-STEP)
		if r.break_in>0:
			r.break_in -= STEP
			if r.break_in<=0:
				r.gone = 5.0
				shatter(r.x+125,r.y)
	if stage in [7,10,12]:
		next_rock -= STEP
		if next_rock<=0:
			drop_rocks(clampf(pos.x+vel.x*.64,115,length-115))
			next_rock = 3.8
	for item in pads:
		item.age += STEP
		item.rest = maxf(0,item.rest-STEP)
		match item.kind:
			"paper","lamp":
				item.pos.y = item.base.y+sin(item.age*2.8+item.base.x)*6
			"bier":
				var old_x = item.pos.x
				item.pos.x = item.base.x + 123*sin(clock*1.28+item.base.x)
				item.v.x = (item.pos.x-old_x)/STEP
				item.pos.y = item.base.y + 4*sin(clock*5)
			"tile","bolt":
				item.pos += item.v*STEP
				if item.kind=="tile":
					item.v.y += STEP*386
				if item.age>5 or item.pos.y>floor_y+36 or absf(item.pos.x-pos.x)>950:
					item.gone = true
				elif item.pos.distance_to(pos-Vector2(0,44))<26 and (item.kind=="bolt" or item.v.y>=0):
					damage(item.pos.x,10)
					item.gone = true
	pads = pads.filter(func(item):return not item.gone)

func shatter(x,y):
	for j in 5:
		pad("tile",x+(j-2)*38,y,(j-2)*41,-251-35*(j%3))
	sounds.append("boom")
	shake = 5

func drop_rocks(x):
	sounds.append("warning")
	for i in 3:
		pad("tile",x+(i-1)*109,-35-i*61,0,94)

func update_enemy(e):
	var boss = e.kind=="boss"
	var archer = e.kind=="archer"
	e.flash = maxf(0,e.flash-STEP)
	e.rest = maxf(0,e.rest-STEP)
	e.timer -= STEP
	var dx = pos.x-e.pos.x
	var dist = absf(dx)
	if not boss:
		# Pursue a runner using the street instead of swinging at empty air overhead.
		if dist<305 and pos.y>e.pos.y+93:
			e.above_time += STEP
			if e.above_time>.58:
				e.follow = true
		else:
			e.above_time = 0
		e.pos.y = minf(floor_y if e.follow else ground_at(e.pos.x),e.pos.y+STEP*522)
	if boss and e.hp<BOSS_HP*.54 and not e.rage:
		e.rage = true
		e.phase = "wait"
		e.timer = .9
		e.num = 2
		message("철산   “백 명입니다. 이 길을 내줄 순 없습니다!”",3.2)
		collapse()
	if boss and e.phase=="retreat":
		var u = clampf(1-e.timer/.76,0,1)
		e.pos.x = lerpf(e.origin,e.target,u)
		e.pos.y = floor_y-sin(PI*u)*185
		if e.timer<=0:
			e.pos.y = floor_y
			e.phase = "wait"
			e.timer = .24
			collapse()
		return
	if e.phase=="stun":
		if e.timer<=0:
			e.phase = "wait"
			e.timer = .25
			if boss:
				e.phase = "retreat"
				e.timer = .76
				e.origin = e.pos.x
				e.target = 831 if e.pos.x<480 else 129
				e.cycles += 1
				sounds.append("wind")
		return
	if e.phase=="wait":
		if dist>10:
			e.face = signf(dx)
		if dist> (360 if archer else 78):
			e.pos.x = clampf(e.pos.x+e.face*STEP*(117 if boss else 74),e.left+32,e.right-32)
		if e.timer<=0 and (boss or archer or absf(pos.y-e.pos.y)<78) and dist< (570 if archer else (800 if boss else 149)):
			e.phase = "tell"
			e.move = "shot" if archer else "swing"
			if boss:
				e.move = (["slam","rush","quake","rush"] if e.rage else ["slam","rush","quake"])[e.num%(4 if e.rage else 3)]
				if dist>245 and e.move=="slam":
					e.move = "rush"
			e.timer = (.84 if boss else .63) - (.15 if e.rage else 0.0)
			e.delay = e.timer
			e.num += 1
			e.target = pos.x
			e.hit = false
			if e.move in ["rush","quake"]:
				sounds.append("warning")
	elif e.phase=="tell":
		# A perfect crossing requires both timing and an actual crossing.
		if dash>0 and e.timer<.21 and dist<44 and absf(pos.y-e.pos.y)<103 and vel.x*e.face<0:
			e.phase = "recover"
			e.timer = .83
			deal(e,65,66)
			qi = mini(100,qi+22)
			message("일  섬",.86)
			shake = 6
			stop = .079
			effect(e.pos-Vector2(0,60),"dash",Color.WHITE,.4,face)
			sounds.append("seal")
		elif e.timer<=0:
			e.phase = "active"
			e.timer = .41 if e.move=="rush" else .18
			if archer:
				pad("bolt",e.pos.x,e.pos.y-55,e.face*290,clampf((pos.y-e.pos.y)*290/maxf(100,dist),-155,155))
			if e.move=="quake":
				shatter(e.pos.x,e.pos.y-18)
				collapse()
			if e.move=="slam":
				shatter(e.pos.x+e.face*92,e.pos.y-14)
			effect(e.pos-Vector2(0,40),"cut",RED if boss else GOLD,.25,e.face)
	elif e.phase=="active":
		if e.move=="rush":
			e.pos.x = clampf(e.pos.x+e.face*STEP*805,56,length-56)
		var in_range = dist<(154 if boss else 98) and dx*e.face>=-40 and absf(e.pos.y-pos.y)<(100 if boss else 62)
		if e.move=="quake":
			in_range = pos.y>floor_y-46
		if in_range and not archer and not e.hit:
			damage(e.pos.x,19 if boss else 12)
			e.hit = true
		if e.timer<=0:
			e.phase = "recover"
			e.timer = .81 if boss else .54
	elif e.timer<=0:
		e.phase = "wait"
		e.timer = (.13 if e.rage else .34) if boss else .68

func collapse():
	# Iron takes out the closest intact side roof. Loose tiles can be stepped on.
	var nearest = null
	for r in roofs:
		if r.kind!="eave" or r.gone>0:
			continue
		if nearest==null or absf(r.x+r.w/2.0-pos.x)<absf(nearest.x+nearest.w/2.0-pos.x):
			nearest = r
	if nearest!=null:
		nearest.gone = 10.0
		shatter(nearest.x+nearest.w/2.0,nearest.y)
	waves_left = 3 if enemies[0].rage else 1
	wave_delay = .25
