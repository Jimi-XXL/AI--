extends Node2D

const Routes = preload("res://scripts/routes.gd")
const World = preload("res://scripts/world.gd")
const JADE = World.JADE
const GOLD = World.GOLD
const RED = World.RED
const INK = Color("0b131d")
const GATEHOUSE = preload("res://art/frame.png")
const LAMP = preload("res://art/lantern.png")
const HERO = preload("res://art/hero.png")
const FOES = preload("res://art/foes.png")
const VALLEY = preload("res://art/valley.jpg")
const GATE = preload("res://art/gate.jpg")
const TRAIN = preload("res://art/procession.png")
const ROOF = preload("res://art/roof.png")
const ANCHORS = [82,85,86,82,79,75,76,78,75,84,75,79]
const FEET = [137,137,137,137,126,117,126,126,122,131,136,110]
const FOE_X = [119,91,100,119,101,122]
const FOE_Y = [255,255,255,250,242,238]
@onready var game = get_parent()
var w
var t: float
var cam: float

func _ready():
	texture_filter = TEXTURE_FILTER_NEAREST

func _process(_dt):
	queue_redraw()

func _draw():
	if game.mode not in ["play","paused","dead","result"] and not (game.mode=="help" and game.previous=="paused"):
		return
	w = game.w
	t = w.clock
	cam = roundf(w.camera+sin(t*172)*w.shake)
	var night = w.stage<5 or w.stage in [7,9,10,Routes.PRACTICE]
	var scroll = clampf(cam/maxf(1,w.length-960),0,1)
	var col = Color("bccad6") if night else Color("cfced4")
	if w.stage in [2,3,8,11]:
		col = Color("fcddbf")
	draw_texture_rect(VALLEY if night else GATE,Rect2(roundf(-190*scroll),-56,1152,648),false,col)
	draw_rect(Rect2(0,0,960,540),Color(.03,.09,.15,.18 if night else .37))
	for i in 12:
		var x = fposmod(121*i-t*21-cam*.21,1300)-164
		var y = 354+sin(t*.68+i*73)*75
		ellipse(Vector2(x,y),Vector2(178,26),Color(.68,.79,.83,.024))
	for r in w.roofs:
		if r.kind in ["road","arena","eave"] or r.x+r.w<cam-50 or r.x>cam+1010:
			continue
		var frame_width = 225 if r.y<=315 else 188
		var center = r.x+r.w/2.0
		draw_texture_rect(GATEHOUSE,Rect2(center-cam-frame_width/2.0,r.y+13,frame_width,w.floor_y-r.y-8),false,Color(.53,.64,.73,.95))
	if w.stage!=Routes.BOSS:
		for i in range(-1,4):
			var x = roundf(fposmod(t*36-cam*.5,403)+i*403)
			draw_texture_rect(TRAIN,Rect2(x,414+sin(t*5+i)*1.7,408,71),false,Color(.82,.87,.93,.8))
	draw_set_transform(Vector2(-cam,roundf(w.shake*sin(t*128)*.6)))
	for r in w.roofs:
		if r.x+r.w<cam-40 or r.x>cam+1000 or r.gone>0:
			continue
		if r.kind=="road":
			var start = floori(cam/560)
			for i in range(start,start+3):
				draw_texture_rect_region(ROOF,Rect2(i*560,r.y-14,560,105),Rect2(153,0,1230,232),Color("8498a7"))
		else:
			var height = 155 if r.kind=="arena" else (48 if r.kind=="eave" else 70)
			var tint = Color("ffba76") if r.break_in>0 else Color.WHITE
			if r.kind=="brittle":
				tint *= Color("f4c49a")
			draw_texture_rect(ROOF,Rect2(r.x-12,r.y-height*.165,r.w+24,height),false,tint)
			if r.kind=="brittle":
				for j in 6:
					var pt = Vector2(r.x+j*39+19,r.y+3)
					draw_polyline([pt,pt+Vector2(9,10),pt+Vector2(5,14),pt+Vector2(12,26)],INK,2)
	if w.stage!=Routes.BOSS:
		beacon(Vector2(w.length-104,w.exit_y),w.locked)
		if w.stage==Routes.COFFIN:
			draw_texture_rect(TRAIN,Rect2(w.length-435,357,654,115),false)
	if not w.note_taken and visible_x(w.note.x):
		var n = w.note+Vector2(0,sin(t*3)*4)
		glow(n,GOLD,23)
		draw_rect(Rect2(n-Vector2(9,12),Vector2(18,24)),INK)
		draw_rect(Rect2(n-Vector2(7,10),Vector2(14,20)),Color("f6d8a0"))
		for j in 3:
			draw_line(n+Vector2(-4,-6+j*4),n+Vector2(4,-6+j*4),INK,1)
		draw_rect(Rect2(n+Vector2(1,4),Vector2(4,4)),Color("a65534"))
	for item in w.pads:
		if visible_x(item.pos.x) and not item.gone:
			target(item)
	for e in w.enemies:
		if visible_x(e.pos.x):
			enemy(e)
	for ghost in w.trail:
		hero(ghost.p,ghost.dir,5,Color(.35,.96,.94,ghost.t*1.9))
	var frame = hero_frame()
	var tint = Color(1.4,1.42,1.43,1)
	if w.hurt>0:
		tint = Color(2,.75,.68)
	elif w.invul>0 and sin(t*42)>0:
		tint.a = .55
	if w.grounded:
		ellipse(w.pos,Vector2(28,4),Color(0,0,0,.62))
	hero(w.pos,w.face,frame,tint)
	for f in w.fx:
		effect(f)
	draw_set_transform(Vector2.ZERO)
	if w.flash>0:
		draw_rect(Rect2(0,0,960,540),Color(1,.18,.05,w.flash*1.5))

func visible_x(x):
	return x>=cam-241 and x<=cam+1201

func ellipse(p,r,col):
	var points = PackedVector2Array()
	for j in 24:
		points.append(p+Vector2.from_angle(j*TAU/24)*r)
	draw_colored_polygon(points,col)

func glow(p,col,size):
	for j in range(5,0,-1):
		draw_circle(p,size*j/4.0,Color(col,.057))

func diamond(p,r,col):
	draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r*.72,p+Vector2.DOWN*r,p+Vector2.LEFT*r*.72],col)

func beacon(p,lock):
	var col = Color("a7b4bb") if lock else GOLD
	draw_line(p,p-Vector2(0,154),INK,3)
	draw_rect(Rect2(p-Vector2(17,143),Vector2(34,96)),Color("151f29"))
	draw_rect(Rect2(p-Vector2(15,141),Vector2(30,91)),col,false,1)
	glow(p-Vector2(0,93),col,30)
	var pt = p-Vector2(0,93+sin(t*3)*5)
	diamond(pt,15,col)
	diamond(pt,11,INK)
	if lock:
		draw_rect(Rect2(pt-Vector2(4,2),Vector2(8,7)),col)
		draw_arc(pt-Vector2(0,2),3,PI,TAU,12,col,1)
	else:
		draw_polyline([pt-Vector2(3,6),pt+Vector2(3,0),pt+Vector2(-3,6)],col,2)

func target(item):
	var p = item.pos.round()
	var lit = item.rest<=0
	var col = JADE if lit else Color("697577")
	match item.kind:
		"bier":
			draw_texture_rect(TRAIN,Rect2(p.x-225,p.y-9,450,80),false)
			draw_line(p-Vector2(45,0),p+Vector2(45,0),col,2)
		"lamp":
			glow(p,JADE if lit else GOLD,24)
			draw_texture_rect(LAMP,Rect2(p.x-16,p.y-31,32,83),false,Color.WHITE if lit else Color(.44,.52,.63))
			if lit:
				glow(p,GOLD,14)
		"paper":
			glow(p,JADE,17)
			draw_set_transform(p-Vector2(cam,0),sin(t*2+item.base.x)*.38)
			draw_rect(Rect2(-16,-8,32,16),INK)
			draw_rect(Rect2(-15,-7,30,14),Color("f7edd0"))
			draw_rect(Rect2(-12,-5,24,10),Color("c6a471"),false,1)
			draw_rect(Rect2(-3,-3,6,6),Color("305e60"))
			draw_set_transform(Vector2(-cam,0))
		"bolt":
			draw_line(p,p-Vector2(signf(item.v.x)*36,0),GOLD,3)
			diamond(p,6,Color.WHITE)
		"tile":
			if item.v.y>0:
				ellipse(Vector2(p.x,w.floor_y),Vector2(29,6),Color(0,0,0,.65))
				draw_line(Vector2(p.x-19,w.floor_y),Vector2(p.x+19,w.floor_y),GOLD,2)
				if p.y<62:
					diamond(Vector2(p.x,65),7,GOLD)
			draw_colored_polygon([p+Vector2(-22,-6),p+Vector2(22,-6),p+Vector2(13,9),p+Vector2(-12,8)],INK)
			draw_line(p-Vector2(19,5),p+Vector2(19,-5),col,3)
	if lit:
		mark(p-Vector2(0,31 if item.kind=="lamp" else 17))

func mark(p):
	var close = p.distance_to(w.pos)<86 and not w.grounded
	var d = 9 if close else 6
	diamond(p,d+2,INK)
	diamond(p,d,JADE)
	diamond(p,d*.50,Color.WHITE if close else INK)

func hero_frame():
	if w.hurt>0 or w.hp==0:
		return 3
	if w.dash>0:
		return 5
	if w.attack!="":
		if w.attack=="plunge":
			return 11
		if not w.struck:
			return 11 if w.attack in ["break","heavy"] else 2
		return 2 if w.attack in ["land","cut2"] else 10
	if not w.grounded:
		return 8 if w.vel.y<0 else 9
	if absf(w.vel.x)>28:
		return 4+int(t*13)%4
	return 0

func hero(p,dir,i,col):
	var h = 104
	var x = ANCHORS[i]*h/144.0
	var y = FEET[i]*h/144.0
	if i==0:
		y += sin(t*3)*.9
	draw_set_transform((p-Vector2(cam,0)).round(),0,Vector2(dir,1))
	draw_texture_rect_region(HERO,Rect2(roundf(-x),roundf(-y),h,h),Rect2(i%4*144,floori(i/4.0)*144,144,144),col)
	draw_set_transform(Vector2(-cam,0))

func enemy(e):
	var boss = e.kind=="boss"
	var tell = e.phase=="tell"
	var swing = e.phase=="active" or e.phase=="stun"
	var i = (1 if tell else (2 if swing else 0)) if boss else (5 if e.kind=="archer" else (4 if swing else 3))
	var p = e.pos.round()
	var h = 148 if boss else 96
	var color = Color(2.5,2.3,2) if e.flash>0 else Color(1.15,1.15,1.15)
	if e.phase=="stun":
		color = Color(.6,.9,.96)
	ellipse(p,Vector2(h*.32,5),Color(0,0,0,.61))
	draw_set_transform(p-Vector2(cam,0),0,Vector2(-e.face,1))
	draw_texture_rect_region(FOES,Rect2(roundf(-FOE_X[i]*h/256.0),roundf(-FOE_Y[i]*h/256.0),h,h),Rect2(i%3*256,floori(i/3.0)*256,256,256),color)
	draw_set_transform(Vector2(-cam,0))
	if not boss:
		var at = p-Vector2(27,109)
		draw_rect(Rect2(at,Vector2(54,5)),INK)
		draw_rect(Rect2(at+Vector2.ONE,Vector2(52.0*e.hp/e.max,3)),GOLD)
		draw_rect(Rect2(at+Vector2(0,6),Vector2(54.0*e.guard/60,2)),JADE)
	if e.rest<=0 and not w.grounded:
		mark(w.target_point(e)-Vector2(0,13))
	if tell:
		var red = e.move in ["rush","quake"]
		var col = RED if red else GOLD
		var pt = p-Vector2(0,164 if boss else 126)
		glow(pt,col,20)
		diamond(pt,13,INK)
		diamond(pt,9,col)
		draw_arc(pt,14,-PI*.5,TAU*(1-e.timer/e.delay)-PI*.5,34,col,2,true)
		if e.move=="quake":
			draw_line(Vector2(cam,p.y-4),Vector2(cam+960,p.y-4),Color(RED,.82),3)
		else:
			var span = {"rush":340,"shot":470,"swing":102,"slam":154}[e.move]
			var end = p+Vector2(e.face*span,-6)
			draw_line(p+Vector2(0,-6),end,Color(col,.7),2)
			draw_line(end,end-Vector2(13*e.face,9),col,2)

func effect(f):
	var u = 1-f.time/f.life
	var p = f.p
	var col = Color(f.color,1-u)
	match f.kind:
		"ring","lift":
			var v = Vector2(1,.26 if f.kind=="lift" else 1)
			var pts = PackedVector2Array()
			for j in 31:
				pts.append(p+Vector2.from_angle(TAU*j/30)*v*(11+u*60))
			draw_polyline(pts,col,3,true)
		"cut","special":
			var sp = f.kind=="special"
			for j in 3:
				var pts = PackedVector2Array()
				for k in 33:
					var a = (k/32.0-.5)*(TAU if sp else 2.5)+u-.6
					pts.append(p+Vector2.from_angle(a)*Vector2(f.dir, .56)*(62+u*(166 if sp else 61)+5*j))
				draw_polyline(pts,col,4 if j==0 else 1,true)
		"dash":
			for j in 7:
				draw_line(p+Vector2(-f.dir*49,j*6-22),p+Vector2(f.dir*(155+sin(j*5)*30),j*4-16),col,1)
		"spark":
			for j in 16:
				var v = Vector2.from_angle(j*2.4)*(45+sin(j*32)*29)
				draw_line(p+v*u,p+v*(u+.25),col,2)
