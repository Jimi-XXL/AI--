extends RefCounted

const COFFIN = 4
const BOSS = 13
const PRACTICE = 14
const ROAD = 470.0
# Place names, direction, overheard line, skyline contour and guard formations.
# A contour is read left to right. Gaps are playable streets below the roofs.
const MAPS = [
	["장마당", "처마 위의 금빛 표식으로", "꼬마   “아저씨! 부좃돈은 저쪽에서 받아요!”", "mrmlmlrm", ""],
	["지전 골목", "허공의 지전을 밟아라", "연무진   “내 돈이 저렇게 날아다니는구나.”", "ml-hml-mhm", ""],
	["등불 거리", "등롱을 밟고 누각 너머로", "행인   “귀문방주가 갔다! 오늘 술은 내가 사마!”", "mhl--lhhm-m", ""],
	["비단 시장", "상여를 타고 높은 길로", "연무진   “유하 녀석, 초상 한 번 요란하게도 치렀군.”", "mlrm--h-lrhm", ""],
	["상여의 머리", "내 이름이 적힌 관에 접근", "상여꾼   “귀문방주 연무진, 저승 가는 길이오!”", "m-hl-rml", ""],
	["백의 골목", "길을 막은 호위대를 돌파", "호위   “복면을 쓴 자는 누구든 통과시키지 마라!”", "mlmrmhlmlm", "2s 5s 7s"],
	["서쪽 회랑", "화살을 밟아 궁수에게 접근", "연무진   “저놈들 월봉을 누가 줬는데!”", "mr-hm-lh-hlm", "2a 4s 7a 8s 9a"],
	["도깨비 장터", "무너지는 기와 위로", "호위   “지붕을 내려앉혀! 얼굴을 봐선 안 돼!”", "mlb-bm-bhrbm", "2s 4a 6s 8a 10s"],
	["귀문 옛터", "귀문방의 봉쇄를 풀어라", "연무진   “여기가 우리 첫 가게였지. 관이 딱 두 벌이었는데.”", "mlmmrllmmhm", "1s 2s 4a 5s 7s 8a 9s"],
	["흰 깃발 수로", "움직이는 상여를 디디고 전진", "상여꾼   “성문이 닫히기 전에 하나도 남김없이!”", "mr--h-lr--hmm", "1a 3s 4a 7s 9s 10a"],
	["기와 무덤", "그림자를 피해 낙석을 밟아라", "연무진   “관 안쪽에 빗장이라니. 누굴 가둔 거냐?”", "mlbhb--mblbhm", "2a 3s 5a 7s 9a 11s"],
	["삼경루", "마지막 호위를 물리쳐라", "호위   “방주가 살아 돌아오면 백 명 모두 끝장이야!”", "mllmmrmlmlmm", "1s 2a 3s 5s 6a 7s 8s 9a 10s"],
	["성문으로 가는 길", "행렬의 선두를 따라잡아라", "연무진   “철산아. 내 앞을 막을 셈이냐.”", "mr-hb-l-bh-lm", "2a 4s 6a 9a 10s"],
	["북문", "철산을 무릎 꿇려라", "", "", ""],
	["경공 수련", "60초 동안 답보를 이어 가라", "", "ml-hmr-hl-mrbhm", ""],
]
const NOTES = [
	"방주 장례에 관을 백 벌이나 쓰라 하셨다.",
	"백유하 부방주는 장례 전날까지 관마다 숨구멍을 냈다.",
	"세 번째 관의 손님은 강남에서 온 장부장이었다.",
	"관 속에선 제 이름을 부르더라도 대답하지 말 것.",
	"방주님의 관에는 두드리면 답을 하는 자가 있다.",
	"장례를 치른 사람의 빚은 누구도 다시 물을 수 없다.",
	"명부가 두 권이다. 하나는 손님에게, 다른 하나는 광산에.",
	"일한 지 삼 년이 지났지만 품삯을 받은 자는 없다.",
	"귀문방의 수입이 다섯 배로 뛰던 해부터였다.",
	"호위들에게 지급한 은자는 모두 부방주의 사재다.",
	"왜 우릴 살리느냐 물으니, 형님께 받은 돈이라 하셨다.",
	"방주가 살아 있다면 성문에서 관을 모조리 열겠다고 한다.",
	"맨 앞의 관은 비어 있다. 유하 님의 행방은 철산만 안다.",
]

static func make(w, index: int):
	var data = MAPS[index]
	w.name = data[0]
	w.mission = data[1]
	w.bark = data[2]
	w.locked = index in [5,8,11,BOSS]
	if index == BOSS:
		w.length = 960
		w.floor_y = 408
		w.platform(0,408,960,"arena")
		w.spawn("boss",670,408,0,960)
		w.platform(0,288,175,"eave")
		w.platform(785,288,175,"eave")
		w.pad("lamp",212,238)
		w.pad("lamp",750,238)
		return
	var path: String = data[3]
	var stride = 320
	w.length = stride * path.length()
	w.platform(0,ROAD,w.length,"road")
	var note_index = int(path.length() * 0.60)
	for i in path.length():
		var x = stride * i
		var c = path[i]
		var y = {"h":207,"m":310,"r":261,"l":368,"b":297,"-":ROAD}[c]
		if c != "-":
			w.platform(x+12,y,258,"brittle" if c=="b" else "roof")
		if c == "-" or i % 4 == 2:
			w.pad("bier",x+150,392)
		if c in ["l","-","b"] or i % 3 == 0:
			w.pad("lamp",x+265, minf(354,y+22))
		if i < path.length()-1:
			w.pad("paper",x+283,201+((i*47+index*31)%78))
			if c in ["-","h","r"] or i%3 == 0:
				w.pad("paper",x+110,143+(i*29)%64)
		if i == note_index and index != PRACTICE:
			w.note = Vector2(x+150,113)
	for code in data[4].split(" ",false):
		var col = code.to_int()
		var ground = w.ground_at(col*stride+142)
		w.spawn("guard" if code.ends_with("s") else "archer",col*stride+142,ground,col*stride+12,col*stride+270)
