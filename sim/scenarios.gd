class_name Scenarios
extends RefCounted
## Battle setups. The engagements are invented. The regiments are period units that served near these places.

const DANUBE := "danube_1809"
const NORTH := -PI / 2
const SOUTH := PI / 2


## Every battlefield, in menu order. "region" names the look in view/region.gd.
const LIST := {
	"danube_1809": {"name": "The Danube", "region": "danube", "when": "Austria, July 1809",
		"text": "Ripe wheat, low hills and a village at the crossroads. An Austrian force is coming down from the hills."},
	"piave_1809": {"name": "The Piave", "region": "veneto", "when": "Northern Italy, May 1809",
		"text": "A flat plain cut up by vineyards. Vines slow every regiment. The river can only be crossed at one bridge and one ford."},
	"laber_1809": {"name": "The Laber", "region": "bavaria", "when": "Bavaria, April 1809",
		"text": "Steep ridges and dark spruce woods. A stream runs between the armies. Foot and horse can wade it, but guns need the bridge or the ford."},
}


## The region a battlefield lies in. An unknown name gets the first one.
static func region(id: String) -> String:
	return Ground.read(id).region if Ground.is_id(id) else LIST.get(id, LIST[DANUBE]).region


static func terrain(id: String) -> BattleTerrain:
	if Ground.is_id(id):
		return Ground.field(id)
	var t := BattleTerrain.new()
	match id:
		"piave_1809":
			t.hills = [
				{"pos": Vector2(260, 180), "r": 210.0, "h": 6.0},
				{"pos": Vector2(1090, 890), "r": 200.0, "h": 9.0},
				{"pos": Vector2(800, 560), "r": 200.0, "h": 5.0},
			]
			t.woods = [
				{"pos": Vector2(1450, 420), "rx": 90.0, "ry": 130.0, "rot": 0.2},
				{"pos": Vector2(130, 720), "rx": 95.0, "ry": 120.0, "rot": -0.3},
			]
			t.vines = [
				{"pos": Vector2(480, 520), "half": Vector2(105, 70), "rot": 0.12},
				{"pos": Vector2(1130, 560), "half": Vector2(115, 65), "rot": -0.1},
				{"pos": Vector2(790, 330), "half": Vector2(75, 50), "rot": 0.12},
				{"pos": Vector2(830, 790), "half": Vector2(75, 50), "rot": -0.1},
			]
			t.villages = [{"pos": Vector2(800, 550), "r": 62.0}, {"pos": Vector2(310, 590), "r": 38.0}]
			t.rivers = [{"w": 17.0, "deep": true, "line": PackedVector2Array([Vector2(1250, -700), Vector2(1285, 0), Vector2(1325, 240), Vector2(1305, 455), Vector2(1375, 700), Vector2(1345, 900), Vector2(1370, 1100), Vector2(1330, 1800)])}]
			t.crossings = [{"pos": Vector2(1305, 455), "r": 12.0, "bridge": true}, {"pos": Vector2(1360, 800), "r": 30.0, "bridge": false}]
			t.keys = [{"pos": Vector2(800, 550), "name": "the village"}, {"pos": Vector2(1305, 455), "name": "the bridge"}, {"pos": Vector2(310, 590), "name": "the hamlet"}]
			t.roads = [
				PackedVector2Array([Vector2(0, 640), Vector2(330, 630), Vector2(800, 550), Vector2(1280, 460), Vector2(1600, 430)]),
				PackedVector2Array([Vector2(640, 0), Vector2(680, 300), Vector2(800, 550), Vector2(960, 800), Vector2(990, 1100)]),
			]
		"laber_1809":
			t.hills = [
				{"pos": Vector2(560, 300), "r": 180.0, "h": 24.0},
				{"pos": Vector2(980, 270), "r": 190.0, "h": 21.0},
				{"pos": Vector2(330, 800), "r": 180.0, "h": 19.0},
				{"pos": Vector2(1060, 850), "r": 210.0, "h": 20.0},
				{"pos": Vector2(1420, 500), "r": 160.0, "h": 15.0},
			]
			t.woods = [
				{"pos": Vector2(170, 470), "rx": 160.0, "ry": 125.0, "rot": 0.3},
				{"pos": Vector2(1420, 520), "rx": 150.0, "ry": 105.0, "rot": 0.5},
				{"pos": Vector2(770, 350), "rx": 70.0, "ry": 50.0, "rot": -0.3},
				{"pos": Vector2(660, 740), "rx": 75.0, "ry": 48.0, "rot": 0.4},
				{"pos": Vector2(1230, 200), "rx": 70.0, "ry": 55.0, "rot": 0.0},
			]
			t.villages = [{"pos": Vector2(480, 560), "r": 52.0}, {"pos": Vector2(1040, 560), "r": 56.0}]
			t.rivers = [{"w": 7.0, "deep": false, "line": PackedVector2Array([Vector2(-700, 690), Vector2(0, 725), Vector2(300, 695), Vector2(560, 650), Vector2(800, 615), Vector2(984, 655), Vector2(1250, 740), Vector2(1600, 800), Vector2(2300, 850)])}]
			t.crossings = [{"pos": Vector2(984, 655), "r": 11.0, "bridge": true}, {"pos": Vector2(430, 672.5), "r": 26.0, "bridge": false}]
			t.keys = [{"pos": Vector2(480, 560), "name": "the west village"}, {"pos": Vector2(1040, 560), "name": "the east village"}, {"pos": Vector2(560, 300), "name": "the north ridge"}]
			t.roads = [
				PackedVector2Array([Vector2(0, 640), Vector2(260, 610), Vector2(480, 560), Vector2(760, 540), Vector2(1040, 560), Vector2(1300, 660), Vector2(1600, 700)]),
				PackedVector2Array([Vector2(860, 0), Vector2(860, 330), Vector2(1040, 560), Vector2(880, 830), Vector2(870, 1100)]),
			]
		_:
			t.hills = [
				{"pos": Vector2(480, 330), "r": 190.0, "h": 19.0},
				{"pos": Vector2(1130, 300), "r": 170.0, "h": 13.0},
				{"pos": Vector2(1120, 800), "r": 200.0, "h": 18.0},
				{"pos": Vector2(420, 830), "r": 170.0, "h": 13.0},
			]
			t.woods = [
				{"pos": Vector2(210, 560), "rx": 130.0, "ry": 95.0, "rot": 0.4},
				{"pos": Vector2(1400, 545), "rx": 120.0, "ry": 105.0, "rot": -0.5},
				{"pos": Vector2(1010, 545), "rx": 62.0, "ry": 48.0, "rot": 0.2},
			]
			t.villages = [{"pos": Vector2(735, 545), "r": 68.0}]
			t.keys = [{"pos": Vector2(735, 545), "name": "the village"}, {"pos": Vector2(480, 330), "name": "the north hill"}, {"pos": Vector2(1120, 800), "name": "the south hill"}]
			t.roads = [
				PackedVector2Array([Vector2(700, 0), Vector2(720, 300), Vector2(735, 545), Vector2(780, 800), Vector2(790, 1100)]),
				PackedVector2Array([Vector2(0, 700), Vector2(400, 600), Vector2(735, 545), Vector2(1200, 480), Vector2(1600, 420)]),
			]
	t.bake()
	return t


## How full the Austrian ranks are in a single battle. The Austrians bring one battalion more, so full ranks would make them win.
## Measured with tools/helper_balance.gd: with the computer on both sides, each army wins about half.
const FAIR := {"danube_1809": 0.92, "piave_1809": 0.95, "laber_1809": 0.88}


## Sets up a battle on any field in LIST.
static func start(id: String, rng_seed := 1, both_ai := false, player := 0) -> Battle:
	var list := armies(id)
	for r in list:
		if r.side == 1 and FAIR.has(id):
			r.men = roundi(r.men * float(OS.get_environment("FAIR") if OS.has_environment("FAIR") else FAIR[id]))
			r.max_men = r.men
	return start_with(id, list, rng_seed, both_ai, player)


## The same field with other regiments. The computer leads the side the player does not, or both.
static func start_with(id: String, list: Array[Regiment], rng_seed := 1, both_ai := false, player := 0) -> Battle:
	var b := Battle.new()
	b.player = player
	b.scenario = id if LIST.has(id) or Ground.is_id(id) else DANUBE
	b.setup(terrain(b.scenario), list, rng_seed)
	b.ai.append(AICommander.new().setup(b, 1 - player))
	if both_ai:
		b.ai.append(AICommander.new().setup(b, player))
	return b


## The regiments of both sides in their opening places. The French come first: four of line foot, light foot, heavy horse, light horse, two batteries.
static func armies(id: String) -> Array[Regiment]:
	if Ground.is_id(id):
		var list := armies({"veneto": "piave_1809", "bavaria": "laber_1809"}.get(region(id), DANUBE))
		Ground.deploy(id, list)
		return list
	var A := Formations.Arm
	var F := Formations.Form
	match id:
		"piave_1809":
			return [
				_make(0, "84e Ligne", A.LINE_INFANTRY, "fr_line", 0.85, Vector2(560, 940), F.LINE),
				_make(0, "92e Ligne", A.LINE_INFANTRY, "fr_line", 0.75, Vector2(690, 940), F.LINE),
				_make(0, "9e Ligne", A.LINE_INFANTRY, "fr_line", 0.7, Vector2(880, 940), F.LINE),
				_make(0, "106e Ligne", A.LINE_INFANTRY, "fr_line", 0.65, Vector2(1020, 940), F.LINE),
				_make(0, "8e Légère", A.LIGHT_INFANTRY, "fr_light", 0.7, Vector2(400, 890), F.SKIRMISH),
				_make(0, "28e Dragons", A.HEAVY_CAVALRY, "fr_dragoon", 0.75, Vector2(1190, 970), F.LINE),
				_make(0, "6e Hussards", A.LIGHT_CAVALRY, "fr_hussar", 0.7, Vector2(250, 970), F.LINE),
				_make(0, "1re Batterie", A.ARTILLERY, "fr_gun", 0.65, Vector2(1140, 850), F.DEPLOYED),
				_make(0, "2e Batterie", A.ARTILLERY, "fr_gun", 0.6, Vector2(620, 850), F.DEPLOYED),
				_make(1, "IR 52 Franz Karl", A.LINE_INFANTRY, "au_line", 0.6, Vector2(1060, 170), F.LINE),
				_make(1, "IR 27 Strassoldo", A.LINE_INFANTRY, "au_line", 0.55, Vector2(920, 170), F.LINE),
				_make(1, "IR 61 Saint-Julien", A.LINE_INFANTRY, "au_line", 0.5, Vector2(780, 170), F.LINE),
				_make(1, "IR 13 Reisky", A.LINE_INFANTRY, "au_line", 0.45, Vector2(560, 170), F.LINE),
				_make(1, "IR 62 F. Jellacic", A.LINE_INFANTRY, "au_line", 0.45, Vector2(420, 170), F.LINE),
				_make(1, "GR 10 Banal", A.LIGHT_INFANTRY, "au_grenz", 0.6, Vector2(1180, 235), F.SKIRMISH),
				_make(1, "DR 2 Hohenlohe", A.HEAVY_CAVALRY, "au_dragoon", 0.6, Vector2(290, 130), F.LINE),
				_make(1, "CR 2 Hohenzollern", A.LIGHT_CAVALRY, "au_light_horse", 0.6, Vector2(1200, 120), F.LINE),
				_make(1, "1. Batterie", A.ARTILLERY, "au_gun", 0.55, Vector2(330, 260), F.DEPLOYED),
				_make(1, "2. Batterie", A.ARTILLERY, "au_gun", 0.5, Vector2(1000, 260), F.DEPLOYED),
			]
		"laber_1809":
			return [
				_make(0, "57e Ligne", A.LINE_INFANTRY, "fr_line", 0.85, Vector2(560, 950), F.LINE),
				_make(0, "72e Ligne", A.LINE_INFANTRY, "fr_line", 0.7, Vector2(700, 950), F.LINE),
				_make(0, "105e Ligne", A.LINE_INFANTRY, "fr_line", 0.7, Vector2(860, 950), F.LINE),
				_make(0, "33e Ligne", A.LINE_INFANTRY, "fr_line", 0.7, Vector2(1000, 960), F.LINE),
				_make(0, "10e Légère", A.LIGHT_INFANTRY, "fr_light", 0.8, Vector2(420, 890), F.SKIRMISH),
				_make(0, "2e Cuirassiers", A.HEAVY_CAVALRY, "fr_heavy", 0.75, Vector2(1240, 980), F.LINE),
				_make(0, "5e Hussards", A.LIGHT_CAVALRY, "fr_hussar", 0.7, Vector2(220, 980), F.LINE),
				_make(0, "1re Batterie", A.ARTILLERY, "fr_gun", 0.7, Vector2(1060, 850), F.DEPLOYED),
				_make(0, "2e Batterie", A.ARTILLERY, "fr_gun", 0.65, Vector2(360, 800), F.DEPLOYED),
				_make(1, "IR 1 Kaiser", A.LINE_INFANTRY, "au_line", 0.55, Vector2(1060, 150), F.LINE),
				_make(1, "IR 23 Würzburg", A.LINE_INFANTRY, "au_line", 0.55, Vector2(930, 150), F.LINE),
				_make(1, "IR 7 Schröder", A.LINE_INFANTRY, "au_line", 0.55, Vector2(760, 150), F.LINE),
				_make(1, "IR 12 Manfredini", A.LINE_INFANTRY, "au_line", 0.55, Vector2(620, 150), F.LINE),
				_make(1, "IR 38 Württemberg", A.LINE_INFANTRY, "au_line", 0.45, Vector2(480, 150), F.LINE),
				_make(1, "GR 9 Peterwardein", A.LIGHT_INFANTRY, "au_grenz", 0.65, Vector2(350, 240), F.SKIRMISH),
				_make(1, "KR 1 Kaiser", A.HEAVY_CAVALRY, "au_heavy", 0.65, Vector2(1350, 120), F.LINE),
				_make(1, "CR 4 Vincent", A.LIGHT_CAVALRY, "au_light_horse", 0.65, Vector2(260, 130), F.LINE),
				_make(1, "1. Batterie", A.ARTILLERY, "au_gun", 0.6, Vector2(560, 280), F.DEPLOYED),
				_make(1, "2. Batterie", A.ARTILLERY, "au_gun", 0.55, Vector2(980, 260), F.DEPLOYED),
			]
	return [
		_make(0, "57e Ligne", A.LINE_INFANTRY, "fr_line", 0.85, Vector2(560, 930), F.LINE),
		_make(0, "24e Ligne", A.LINE_INFANTRY, "fr_line", 0.70, Vector2(700, 930), F.LINE),
		_make(0, "4e Ligne", A.LINE_INFANTRY, "fr_line", 0.70, Vector2(900, 930), F.LINE),
		_make(0, "46e Ligne", A.LINE_INFANTRY, "fr_line", 0.65, Vector2(1040, 930), F.LINE),
		_make(0, "10e Légère", A.LIGHT_INFANTRY, "fr_light", 0.75, Vector2(400, 890), F.SKIRMISH),
		_make(0, "3e Cuirassiers", A.HEAVY_CAVALRY, "fr_heavy", 0.75, Vector2(1230, 960), F.LINE),
		_make(0, "7e Hussards", A.LIGHT_CAVALRY, "fr_hussar", 0.70, Vector2(260, 970), F.LINE),
		_make(0, "1re Batterie", A.ARTILLERY, "fr_gun", 0.70, Vector2(1100, 830), F.DEPLOYED),
		_make(0, "2e Batterie", A.ARTILLERY, "fr_gun", 0.60, Vector2(800, 870), F.DEPLOYED),
		_make(1, "IR 4 Deutschmeister", A.LINE_INFANTRY, "au_line", 0.65, Vector2(1080, 170), F.LINE),
		_make(1, "IR 1 Kaiser Franz", A.LINE_INFANTRY, "au_line", 0.50, Vector2(940, 170), F.LINE),
		_make(1, "IR 42 Erbach", A.LINE_INFANTRY, "au_line", 0.50, Vector2(800, 170), F.LINE),
		_make(1, "IR 15 Zach", A.LINE_INFANTRY, "au_line", 0.45, Vector2(620, 170), F.LINE),
		_make(1, "IR 57 J. Colloredo", A.LINE_INFANTRY, "au_line", 0.40, Vector2(480, 170), F.LINE),
		_make(1, "4. Jäger", A.LIGHT_INFANTRY, "au_light", 0.65, Vector2(1220, 210), F.SKIRMISH),
		_make(1, "KR 3 Herzog Albert", A.HEAVY_CAVALRY, "au_heavy", 0.60, Vector2(340, 130), F.LINE),
		_make(1, "CR 3 O'Reilly", A.LIGHT_CAVALRY, "au_light_horse", 0.60, Vector2(1340, 130), F.LINE),
		_make(1, "1. Batterie", A.ARTILLERY, "au_gun", 0.55, Vector2(500, 280), F.DEPLOYED),
		_make(1, "2. Batterie", A.ARTILLERY, "au_gun", 0.50, Vector2(1000, 250), F.DEPLOYED),
	]


static func _make(side: int, n: String, arm: int, uniform: String, xp: float, pos: Vector2, form: int) -> Regiment:
	var r := Regiment.new()
	r.side = side
	r.name = n
	r.arm = arm
	r.uniform = uniform
	r.experience = xp
	r.men = Formations.ARM[arm].men if arm != Formations.Arm.ARTILLERY else Nations.crew(uniform)
	r.max_men = r.men
	r.pos = pos
	r.facing = NORTH if side == 0 else SOUTH
	r.form = form
	r.morale = 76.0 + 24.0 * xp
	return r


## One regiment for tests and custom setups.
static func _make_at(side: int, arm: int, pos: Vector2, facing: float, form: int, xp: float) -> Regiment:
	var r := _make(side, "Test %d" % arm, arm, "fr_line" if side == 0 else "au_line", xp, pos, form)
	r.facing = facing
	return r
