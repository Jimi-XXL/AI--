extends Node2D

const Routes = preload("res://scripts/routes.gd")
const BG = {"memory":preload("res://art/memory.jpg"),"ledger":preload("res://art/ledger.jpg"),"title":preload("res://art/title.jpg"),"knock":preload("res://art/knock.jpg"),
	"iron":preload("res://art/iron.jpg"),"town":preload("res://art/gate.jpg")}
const PROCESSION = preload("res://art/echo.jpg")
const BRUSH = preload("res://fonts/brush.ttf")
const BOLD = preload("res://fonts/Bold.otf")
const FONT = preload("res://fonts/Regular.otf")
const INK = Color("08121d")
const PAPER = Color("f6ecd4")
const GOLD = Color("efc282")
const SOFT = Color("c6c9c4")
const JADE = Color("95f2dc")
const TIPS = [
	["A D   이동     SPACE   점프     SHIFT   섬보","방향키   이동     A   점프     B   섬보"],
	["발밑에 비취빛 표식이 올 때   SPACE   답보","발밑에 비취빛 표식이 올 때   A   답보"],
	["등롱 근처에서 한 번 더 점프   ·   답보 시 섬보 회복"],
	["처마 끝에서 점프하면 벽차기   ·   위쪽의 금빛 장부를 모아 보세요"],
	["맨 앞의 검은 관으로 다가가세요"],
	["J   약공격     K   강공격     J J K   파쇄초     ↓ + SPACE   내려가기","X   약공격     Y   강공격     X X Y   파쇄초     ↓ + A   내려가기"],
	["공중에서   K   낙하 공격     I   흑도 비기","공중에서   Y   낙하 공격     LB   흑도 비기"],
	["금빛 그림자가 보이면 이동   ·   떨어지는 기와도 발판이 됩니다"],
	["공격이 닿기 직전 상대를 향해 섬보로 관통하면 일섬"],
	["방향과 섬보를 함께 누르면 공중에서도 방향을 정할 수 있습니다"],
	["갈색 지붕은 무너집니다   ·   기와를 밟고 다시 도약하세요"],
	["비취색 자세 막대를 채워 방어를 깨고 강공격"],
	["두루마리에 닿으면 장례 명부의 단서를 얻습니다"],
	["붉은 바닥은 점프   ·   돌진은 섬보   ·   자세 붕괴 후 강공격"],
	["비취빛 표식 근처에서 다시 점프   ·   착지 전까지 연속 답보"],
]
@onready var game = get_parent()
var w
var t: float
var prompt: String
var shadow_top: GradientTexture2D
var shadow_bottom: GradientTexture2D

func _ready():
	shadow_top = gradient(false)
	shadow_bottom = gradient(true)

func gradient(reverse):
	var tex = GradientTexture2D.new()
	tex.width = 8
	tex.height = 256
	tex.gradient = Gradient.new()
	tex.gradient.colors = PackedColorArray([Color(INK,.98),Color(INK,0)])
	tex.fill_from = Vector2(0,1 if reverse else 0)
	tex.fill_to = Vector2(0,0 if reverse else 1)
	return tex

func _process(_dt):
	queue_redraw()

func label(s,x,y,size=21,color=PAPER,font=BOLD,center=false):
	var at = Vector2(x,y)
	if center:
		at.x -= font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x*.5
	at = at.round()
	draw_string(font,at+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(.02,.03,.04,color.a*.75))
	draw_string(font,at,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func box(x,y,width,h,col):
	draw_rect(Rect2(x,y,width,h),col)

func line(a,b,color=GOLD,width=1.0):
	draw_line(Vector2(a[0],a[1]),Vector2(b[0],b[1]),color,width,true)

func jewel(x,y,r,col=GOLD):
	draw_colored_polygon([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)],col)

func shade(alpha):
	box(0,0,1280,720,Color(INK,alpha))

func image_bg(key):
	var z = minf(game.elapsed*.004,.05)
	draw_texture_rect(BG[key],Rect2(-640*z,-360*z,1280*(1+z),720*(1+z)),false)

func _draw():
	w = game.w
	t = game.time
	prompt = "A" if game.pad else "ENTER"
	match game.mode:
		"title":
			image_bg("title")
			weather(true)
			title()
		"dialogue","knock":
			var memory = game.mode=="dialogue" and game.after=="knock" and game.line>=2
			var scene_image = "knock" if game.mode=="knock" else ("memory" if memory else game.bg)
			image_bg(scene_image)
			if scene_image!="memory":
				weather(false)
			dialogue()
		"echo": echoes()
		"play":
			weather(false)
			hud()
		"paused","dead","result":
			shade(.81)
			overlay()
		"journal":
			image_bg("ledger")
			shade(.91)
			label("장례 명부",640,85,36,PAPER,BOLD,true)
			for i in Routes.NOTES.size():
				var y = 144+38*i
				label("%02d    %s"%[i+1,Routes.MAPS[i][0]],212,y,18,GOLD)
				var found = game.records.has(i)
				label(Routes.NOTES[i] if found else "미발견",451,y,18,PAPER if found else SOFT,FONT)
			label(prompt+"   돌아가기",640,675,17,GOLD,BOLD,true)
		"help":
			if game.previous=="title":
				image_bg("title")
			shade(.91)
			help_page()
		"ending":
			image_bg("town")
			shade(.73)
			label("제  일  장      ·      끝",640,192,20,GOLD,BOLD,true)
			label("내 장례식",640,279,54,PAPER,BOLD,true)
			label("형님. 우리가 살려 보낸 사람들은 어디로 갔습니까?",640,369,25,PAPER,FONT,true)
			label("장례 명부   %d  /  13"%game.records.size(),640,466,19,JADE,BOLD,true)
			label("다음 이야기     죽은 자들의 거리",640,530,22,GOLD,FONT,true)
			label(prompt+"    제목으로",640,646,17,SOFT,BOLD,true)
	if game.fading>0:
		shade(game.fading*2.9)

func weather(paper):
	for i in 182:
		var x = fposmod(i*213.7-t*(70+i%5*25),1340)
		var y = fposmod(i*79.41+t*(520+i%7*85),778)-48
		line([x,y],[x-4,y+17+i%18],Color(.84,.92,.99,.066+i%4*.021))
	if paper:
		for i in 17:
			var x = fposmod(i*146-t*(30+3*(i%6))+sin(i+t)*12,1340)
			var y = fposmod(i*211+t*(13+i%15),810)-25
			draw_set_transform(Vector2(x,y),sin(i*49+t)*1.9)
			box(-7,-4,14*(.3+absf(sin(t+i))),7,Color(PAPER,.32+i%3*.14))
		draw_set_transform(Vector2.ZERO)

func title():
	draw_texture_rect(shadow_bottom,Rect2(0,355,1280,365),false,Color(1,1,1,.91))
	line([111,125],[212,125],Color(GOLD,.72))
	line([421,125],[522,125],Color(GOLD,.72))
	jewel(216,125,3)
	jewel(417,125,3)
	label("백   관   야   행",317,133,21,GOLD,BOLD,true)
	label("百棺夜行",76,279,129,PAPER,BRUSH)
	box(593,232,32,54,Color("9d422e"))
	draw_rect(Rect2(596,235,26,48),Color("f2c79c"),false,1)
	label("鬼",598,256,21,PAPER,BRUSH)
	label("門",598,277,21,PAPER,BRUSH)
	if game.confirm_reset:
		label("현재 기록을 지우고 새 이야기를 시작할까요?",111,338,19,GOLD)
	options()
	var ctrl = "방향키   선택         A   결정         BACK   소리" if game.pad else "↑ ↓   선택          ENTER   결정          F11   전체 화면"
	label(ctrl,69,675,16,PAPER,BOLD)
	label(("음소거" if game.sound.silent else "소리 켜짐")+"     M",1132,675,15,PAPER,FONT)

func options():
	var on_title = game.mode=="title"
	var x = game.MENU_X if on_title else 503
	var y = game.MENU_Y if on_title else 347
	for i in game.choices().size():
		var active = game.menu==i
		if active:
			var end = x+275
			box(x-23,y-32,301,45,Color(INK,.67))
			line([x-23,y+14],[end,y+14],Color(GOLD,.5))
			jewel(x-3,y-8,7)
			jewel(x-3,y-8,4,INK)
			jewel(x-3,y-8,2)
			line([end-16,y-8],[end-5,y-8])
			line([end-10,y-13],[end-5,y-8])
		elif on_title:
			box(x-23,y-32,301,45,Color(INK,.32))
		label(game.choices()[i],x+24,y,24 if active else 22,GOLD if active else PAPER)
		if game.choices()[i]=="이어하기":
			label(Routes.MAPS[game.checkpoint][0],x+153,y-2,15,SOFT,FONT)
		y += game.MENU_GAP

func dialogue():
	draw_texture_rect(shadow_bottom,Rect2(0,294,1280,426),false)
	box(0,687,1280,33,INK)
	box(0,0,1280,33,INK)
	if game.mode=="knock":
		label("아우에게 답하라",640,510,25,GOLD,BOLD,true)
		for i in 3:
			var x = [556,608,722][i]
			jewel(x,560,13,GOLD)
			jewel(x,560,10,PAPER if game.knocks>i else INK)
		label(prompt+"    똑똑.     똑.      ·      세 번 두드리기",640,630,21,PAPER,BOLD,true)
		return
	var page = game.talk[game.line]
	jewel(114,521,5)
	line([120,521],[156,521],GOLD)
	label(page[0],170,529,21,GOLD)
	label(page[1],109,598,27,PAPER,FONT)
	label("%02d     /     %02d" % [game.line+1,game.talk.size()],111,659,15,SOFT)
	label(("Y" if game.pad else "TAB")+"   장면 건너뛰기",861,658,16,SOFT,FONT)
	label(prompt+"   다음",1082,658,16,PAPER)
	jewel(1200,652,5+sin(t*4)*1.35)

func echoes():
	var u = game.elapsed
	var z = 1.0+pow(1.0-minf(u/4.5,1.0),2)*.54
	draw_texture_rect(PROCESSION,Rect2(490*(1-z),520*(1-z),1280*z,720*z),false)
	var centers = [Vector2(260,628),Vector2(439,578),Vector2(642,565),Vector2(570,419),
		Vector2(465,364),Vector2(726,319),Vector2(527,254),Vector2(364,168),Vector2(222,114)]
	for i in centers.size():
		var age = u-.6-i*.41
		if age>0 and age<1.35:
			var pos = centers[i]*z+Vector2(490,520)*(1-z)
			for ring in 3:
				if age>ring*.11:
					draw_arc(pos,(age-ring*.11)*(115-i*9),0,TAU,54,Color(PAPER,.85-age*.6),1.7,true)
	weather(false)
	if u<4.48:
		banner("한 번.      또 한 번.      그리고……",136,PAPER,23)
	else:
		shade(.66)
		label("百棺夜行",640,365,122,PAPER,BRUSH,true)
		label("백    개    의    관    이    대    답    했    다",640,440,23,GOLD,BOLD,true)

func bar(x,y,width,h,fraction,color):
	box(x-2,y-2,width+4,h+4,Color(INK,.92))
	box(x,y,width,h,Color("38434c"))
	box(x,y,width*clampf(fraction,0,1),h,color)

func hud():
	draw_texture_rect(shadow_top,Rect2(0,0,1280,141),false,Color(1,1,1,.85))
	label("연무진",44,44,21)
	label("%d   /   100"%w.hp,213,43,14,SOFT)
	bar(44,57,242,7,w.hp/100.0,GOLD)
	bar(44,72,242,4,w.qi/100.0,JADE)
	jewel(165,74,3,PAPER)
	var dash_text = "섬보" if w.dash_cd<=0 else "회복"
	label(dash_text,45,99,14,JADE if w.dash_cd<=0 else SOFT)
	if w.qi>=50:
		label("비기  ·  "+("LB" if game.pad else "I"),106,99,14,GOLD)
	if w.stage==Routes.BOSS and not w.enemies.is_empty():
		var e = w.enemies[0]
		label("혈수  철산" if not e.rage else "혈수  철산    ·    광폭",640,43,23,GOLD,BOLD,true)
		bar(448,58,384,9,float(e.hp)/e.max,Color("d77650"))
		bar(448,73,384,4,e.guard/255.0,JADE)
		if e.phase=="tell" and e.move in ["rush","quake"]:
			label("지반 붕괴    ·    점프" if e.move=="quake" else "돌진    ·    회피",640,115,20,PAPER,BOLD,true)
	elif w.stage==Routes.PRACTICE:
		label("%02d 초     ·     최고 %d 연속"%[ceili(game.practice_time),w.best],640,54,22,GOLD,BOLD,true)
	else:
		label(w.name,640,41,20,PAPER,BOLD,true)
		bar(509,56,262,2,w.pos.x/w.length,GOLD)
		jewel(509+262*w.pos.x/w.length,57,4)
		label("명부  %02d  /  13"%game.records.size(),1100,42,17,GOLD)
	if w.required_steps>0:
		label("답보   %d / %d"%[mini(w.steps,w.required_steps),w.required_steps],1110,76,17,JADE if w.steps>=w.required_steps else PAPER)
	if w.locked and w.stage!=Routes.BOSS:
		var dx = w.enemies[0].pos.x-w.pos.x
		label(("◀  " if dx<0 else "")+"호위  %d명"%w.enemies.size()+("  ▶" if dx>0 else ""),1112,72,16,PAPER)
	if w.chain>0:
		label("답보   ×  %d"%w.chain,1135,133,22,JADE)
	if w.notice_time>0:
		banner(w.notice,150,GOLD)
	elif w.bark!="" and w.clock>4.7 and w.clock<8.4:
		banner(w.bark,150,PAPER)
	elif w.clock<3.8 and w.stage!=Routes.BOSS:
		banner(w.mission,145,PAPER)
	if w.clock<7 or w.stage==Routes.PRACTICE or (w.stage==Routes.BOSS and w.clock<12):
		var options_list = TIPS[w.stage]
		banner(options_list[1 if game.pad and options_list.size()>1 else 0],679,PAPER,17)
	elif not w.locked and w.pos.x>w.length-478 and w.stage!=Routes.BOSS:
		banner("금빛 표식에 닿아 다음 길로",679,GOLD,17)

func banner(s,y,col,size=19):
	var width = BOLD.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x+56
	box(640-width/2,y-27,width,41,Color(INK,.83))
	jewel(652-width/2,y-7,3,GOLD)
	jewel(628+width/2,y-7,3,GOLD)
	label(s,640,y,size,col,BOLD,true)

func overlay():
	var title_text = {"paused":"잠시 멈춤","dead":"빗속에 쓰러지다","result":"경공 수련"}[game.mode]
	label(title_text,640,214,48,PAPER,BOLD,true)
	var subtitle = w.name
	if game.mode=="result":
		subtitle = "총 %d회     ·     연속 %d회     ·     최고 기록 %d회"%[w.steps,w.best,game.practice_best]
	elif game.mode=="dead":
		subtitle = "쓰러진 구간에서 다시 시작할 수 있습니다"
	label(subtitle,640,271,19,GOLD,FONT,true)
	options()
	label(prompt+"   결정",640,625,17,SOFT,FONT,true)
	if game.mode=="paused":
		label("F10   저사양 모드    "+("켜짐" if game.low_power else "꺼짐"),640,672,16,GOLD,FONT,true)

func help_page():
	label("경공과 초식",640,108,38,PAPER,BOLD,true)
	line([209,145],[1071,145],Color(GOLD,.5))
	var rows = [
		["이동","A D   /   방향키","왼쪽 스틱","처마 끝에서 다시 점프하면 벽차기"],
		["점프 · 답보","SPACE","A","비취색 표식 가까이에서 다시 점프"],
		["섬보","SHIFT  /  L","B","방향과 함께 사용. 답보 시 즉시 회복"],
		["쾌검","J","X","세 번 연속 공격, 강공격으로 파생"],
		["중검","K","Y","공중 낙하 공격, 자세 붕괴 시 피해 증가"],
		["흑도 비기","I","LB","내공 50 소모. 적중과 답보로 회복"],
		["일섬","방향 + 섬보","방향 + B","적의 공격 직전 섬보로 상대를 관통"],
		["일시 정지","ESC  /  P","START","구간 재시작 또는 제목으로 이동"],
	]
	for i in rows.size():
		var y = 192+49*i
		label(rows[i][0],213,y,20,GOLD)
		label(rows[i][1],392,y,18)
		label(rows[i][2],594,y,18,JADE)
		label(rows[i][3],730,y,17,PAPER,FONT)
	line([209,576],[1071,576],Color(GOLD,.5))
	label("↓ + 점프로 지붕에서 내려갑니다.   구간마다 답보 목표 또는 호위를 확인하세요.",640,610,18,SOFT,FONT,true)
	label(prompt+"   돌아가기",640,675,17,GOLD,BOLD,true)
