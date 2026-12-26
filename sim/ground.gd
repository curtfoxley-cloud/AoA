class_name Ground
extends RefCounted
## The ground at each town on the campaign map, and the battlefield it makes.
##
## A town has a kind of ground. A road that crosses a river just before the town has its own entry: whoever holds
## the town then fights behind that river. The map shows the ground, odds() counts it, and field() builds it.
##
## A battlefield is named by a short text: "ground:KIND:REGION:HOLDER:SEED:TOWN". The same text always builds the same field,
## so a save needs only the text. HOLDER is the side that defends. TOWN only sets which town shows behind that side. The French always start in the south.

const KINDS := {
	"open": {"name": "Open fields", "note": "No help to a defender", "worth": 1.00},
	"hill": {"name": "Heights", "note": "Strong to defend", "worth": 1.20},
	"river": {"name": "River line", "note": "Strong to defend", "worth": 1.20},
	"pass": {"name": "Mountain valley", "note": "Strong to defend", "worth": 1.20},
}

const LINE := {"hill": 300.0, "river": 375.0, "pass": 285.0}     # how far from its own edge the holder's line stands

## kind and place: the ground around the town. roads: a town on the other side, and the ground met on the way from it.
const AT := {
	"ulm": {"kind": "hill", "place": "the Michelsberg", "roads": {"augsburg": ["river", "the Danube"]}},
	"augsburg": {"kind": "open", "place": "the Lech plain", "roads": {"munich": ["river", "the Lech"], "ingolstadt": ["river", "the Lech"]}},
	"ingolstadt": {"kind": "open", "place": "the fields by the Danube", "roads": {"augsburg": ["river", "the Danube"], "landshut": ["river", "the Danube"]}},
	"regensburg": {"kind": "hill", "place": "the heights above the Laber", "roads": {"budweis": ["river", "the Danube"]}},
	"landshut": {"kind": "hill", "place": "the heights over the town", "roads": {"ingolstadt": ["river", "the Isar"], "regensburg": ["river", "the Isar"]}},
	"munich": {"kind": "open", "place": "the Munich plain", "roads": {"salzburg": ["river", "the Isar"]}},
	"passau": {"kind": "hill", "place": "the hills west of the town", "roads": {"linz": ["river", "the Inn"]}},
	"innsbruck": {"kind": "pass", "place": "the Inn valley", "roads": {"trent": ["hill", "the Bergisel"]}},
	"trent": {"kind": "pass", "place": "the Adige valley", "roads": {}},
	"milan": {"kind": "open", "place": "the Lombard plain", "roads": {"verona": ["river", "the Adda"]}},
	"verona": {"kind": "hill", "place": "the heights of Rivoli", "roads": {"milan": ["river", "the Mincio"], "treviso": ["hill", "the heights of Caldiero"]}},
	"treviso": {"kind": "open", "place": "the Venetian plain", "roads": {"udine": ["river", "the Piave"]}},
	"udine": {"kind": "open", "place": "the plain of Friuli", "roads": {"treviso": ["river", "the Tagliamento"], "laibach": ["river", "the Isonzo"], "trieste": ["river", "the Isonzo"], "villach": ["pass", "the valley below Tarvis"]}},
	"trieste": {"kind": "hill", "place": "the Karst", "roads": {}},
	"laibach": {"kind": "hill", "place": "the heights of Prewald", "roads": {"graz": ["river", "the Sava"], "villach": ["pass", "the upper Sava valley"]}},
	"villach": {"kind": "pass", "place": "the Drava valley", "roads": {"udine": ["pass", "the pass of Tarvis"]}},
	"graz": {"kind": "hill", "place": "the Schlossberg", "roads": {"villach": ["river", "the Mur"]}},
	"salzburg": {"kind": "hill", "place": "the hills by the Salzach", "roads": {"munich": ["river", "the Salzach"], "innsbruck": ["pass", "the Strub Pass"], "villach": ["pass", "the Lueg Pass"]}},
	"linz": {"kind": "hill", "place": "the hills west of the town", "roads": {"salzburg": ["river", "the Traun"], "krems": ["river", "the Traun"], "budweis": ["river", "the Danube"]}},
	"budweis": {"kind": "open", "place": "the Budweis basin", "roads": {"linz": ["hill", "the edge of the Bohemian Forest"], "regensburg": ["hill", "the edge of the Bohemian Forest"]}},
	"krems": {"kind": "hill", "place": "the vineyard hills", "roads": {"linz": ["river", "the Danube"], "vienna": ["river", "the Danube"]}},
	"vienna": {"kind": "open", "place": "the plain south of the city", "roads": {"krems": ["hill", "the Vienna Woods"], "brunn": ["river", "the Danube"], "pressburg": ["river", "the Danube"]}},
	"brunn": {"kind": "hill", "place": "the Moravian hills", "roads": {}},
	"pressburg": {"kind": "hill", "place": "the castle hill", "roads": {"vienna": ["river", "the Danube"], "raab": ["river", "the Danube"]}},
	"raab": {"kind": "hill", "place": "the heights of Szabadhegy", "roads": {"pressburg": ["river", "the Danube"]}},

	# The Low Countries, 1747. There are few hills here and much water.
	"lille": {"kind": "open", "place": "the fields of French Flanders", "roads": {}},
	"ostend": {"kind": "open", "place": "the polders behind the dunes", "roads": {"bruges": ["river", "the Ostend canal"]}},
	"bruges": {"kind": "open", "place": "the flat fields of Flanders", "roads": {"ghent": ["river", "the Ghent canal"], "sluis": ["river", "the Sluis canal"]}},
	"ghent": {"kind": "open", "place": "the meadows by the Lys", "roads": {"antwerp": ["river", "the Scheldt"], "brussels": ["river", "the Scheldt"]}},
	"antwerp": {"kind": "open", "place": "the heath north of the town", "roads": {"ghent": ["river", "the Scheldt"], "hulst": ["river", "the Scheldt"], "brussels": ["river", "the Rupel"], "leuven": ["river", "the Nete"]}},
	"brussels": {"kind": "hill", "place": "the heights above the Senne", "roads": {}},
	"mons": {"kind": "hill", "place": "the ridge of Jemappes", "roads": {"namur": ["river", "the Trouille"]}},
	"leuven": {"kind": "hill", "place": "the Iron Hill", "roads": {"antwerp": ["river", "the Dyle"], "eindhoven": ["river", "the Demer"]}},
	"namur": {"kind": "hill", "place": "the hills between the Sambre and the Meuse", "roads": {"mons": ["river", "the Sambre"], "liege": ["river", "the Meuse"]}},
	"liege": {"kind": "hill", "place": "the ridge of Rocoux", "roads": {"aachen": ["river", "the Meuse"], "maastricht": ["river", "the Meuse"]}},
	"tongeren": {"kind": "hill", "place": "the heights of Herderen", "roads": {"liege": ["river", "the Jeker"]}},
	"sluis": {"kind": "open", "place": "the polders", "roads": {"bruges": ["river", "the Sluis canal"], "ghent": ["river", "the flooded land"], "middelburg": ["river", "the mouth of the Scheldt"]}},
	"hulst": {"kind": "open", "place": "the polders", "roads": {"ghent": ["river", "the flooded land"], "antwerp": ["river", "the flooded land"]}},
	"middelburg": {"kind": "open", "place": "the fields of Walcheren", "roads": {"sluis": ["river", "the mouth of the Scheldt"], "bergen": ["river", "the Sloe"]}},
	"bergen": {"kind": "hill", "place": "the sand hills by the fortress", "roads": {"antwerp": ["river", "the flooded land"], "middelburg": ["river", "the Eendracht"]}},
	"breda": {"kind": "open", "place": "the heath of Breda", "roads": {"antwerp": ["river", "the Mark"], "bergen": ["river", "the Mark"]}},
	"rotterdam": {"kind": "open", "place": "the meadows of Holland", "roads": {"breda": ["river", "the Hollands Diep"], "nijmegen": ["river", "the Lek"]}},
	"denbosch": {"kind": "open", "place": "the wet meadows", "roads": {"eindhoven": ["river", "the Dommel"], "breda": ["river", "the Dieze"], "nijmegen": ["river", "the Meuse"]}},
	"eindhoven": {"kind": "open", "place": "the heath of Kempen", "roads": {"leuven": ["river", "the Dommel"]}},
	"nijmegen": {"kind": "hill", "place": "the heights of Mook", "roads": {"denbosch": ["river", "the Meuse"], "rotterdam": ["river", "the Waal"]}},
	"venlo": {"kind": "open", "place": "the Meuse valley", "roads": {"eindhoven": ["river", "the Meuse"]}},
	"roermond": {"kind": "open", "place": "the Meuse valley", "roads": {"maastricht": ["river", "the Roer"]}},
	"maastricht": {"kind": "hill", "place": "the ridge of Lauffeld", "roads": {"aachen": ["hill", "the hills east of the Meuse"], "eindhoven": ["open", "the plain north of the town"]}},
	"aachen": {"kind": "hill", "place": "the hills around the town", "roads": {}},

	# Saxony, Bohemia, Silesia and Brandenburg, 1757. Mountains ring Bohemia, and the plain lies to the north.
	"berlin": {"kind": "open", "place": "the sandy fields of the Mark", "roads": {"oder": ["river", "the Spree"], "torgau": ["river", "the Havel lakes"]}},
	"magdeburg": {"kind": "open", "place": "the rich plain by the Elbe", "roads": {"berlin": ["river", "the Elbe"], "wittenberg": ["river", "the Elbe"]}},
	"wittenberg": {"kind": "open", "place": "the Elbe meadows", "roads": {"halle": ["river", "the Elbe"], "torgau": ["river", "the Elbe"]}},
	"oder": {"kind": "hill", "place": "the heights of Kunersdorf", "roads": {"berlin": ["hill", "the hills west of the Oder"]}},
	"torgau": {"kind": "hill", "place": "the heights of Süptitz", "roads": {"berlin": ["river", "the Elbe"], "wittenberg": ["river", "the Elbe"]}},
	"halle": {"kind": "open", "place": "the plain by the Saale", "roads": {"naumburg": ["river", "the Saale"], "erfurt": ["river", "the Saale"]}},
	"leipzig": {"kind": "open", "place": "the plain of Breitenfeld", "roads": {"halle": ["river", "the Elster"], "naumburg": ["river", "the Elster"]}},
	"naumburg": {"kind": "hill", "place": "the low hills of Rossbach", "roads": {"erfurt": ["river", "the Saale"], "hof": ["river", "the Saale"]}},
	"dresden": {"kind": "hill", "place": "the heights of Plauen", "roads": {"bautzen": ["river", "the Elbe"], "leitmeritz": ["pass", "the Elbe valley below Pirna"]}},
	"chemnitz": {"kind": "hill", "place": "the foot of the Ore Mountains", "roads": {"eger": ["pass", "the Ore Mountains"], "hof": ["hill", "the Vogtland hills"]}},
	"bautzen": {"kind": "hill", "place": "the heights of Hochkirch", "roads": {"dresden": ["river", "the Spree"]}},
	"gorlitz": {"kind": "hill", "place": "the Landeskrone", "roads": {"liegnitz": ["river", "the Neisse of Lusatia"], "reichenberg": ["pass", "the Zittau hills"]}},
	"sagan": {"kind": "open", "place": "the heath by the Bober", "roads": {"glogau": ["river", "the Bober"]}},
	"glogau": {"kind": "open", "place": "the Oder plain", "roads": {"oder": ["river", "the Oder"]}},
	"liegnitz": {"kind": "open", "place": "the fields by the Katzbach", "roads": {"gorlitz": ["river", "the Katzbach"], "breslau": ["river", "the Katzbach"]}},
	"schweidnitz": {"kind": "hill", "place": "the hills of Burkersdorf", "roads": {"koniggratz": ["pass", "the pass of Landeshut"], "glatz": ["pass", "the Eulengebirge"]}},
	"breslau": {"kind": "open", "place": "the plain of Leuthen", "roads": {"liegnitz": ["river", "the Lohe"], "schweidnitz": ["river", "the Lohe"], "glogau": ["river", "the Schweidnitz water"]}},
	"neisse": {"kind": "open", "place": "the plain of Mollwitz", "roads": {"olmutz": ["pass", "the Jeseník mountains"], "glatz": ["river", "the Neisse of Silesia"]}},
	"glatz": {"kind": "pass", "place": "the Glatz basin", "roads": {}},
	"eisenach": {"kind": "hill", "place": "the hills below the Wartburg", "roads": {"bamberg": ["hill", "the edge of the Thuringian Forest"]}},
	"erfurt": {"kind": "hill", "place": "the Petersberg", "roads": {"hof": ["hill", "the edge of the Thuringian Forest"]}},
	"bamberg": {"kind": "hill", "place": "the seven hills", "roads": {"hof": ["river", "the Main"]}},
	"hof": {"kind": "hill", "place": "the hills of the upper Saale", "roads": {"bamberg": ["hill", "the Fichtel hills"]}},
	"eger": {"kind": "open", "place": "the Eger basin", "roads": {"chemnitz": ["pass", "the Ore Mountains"], "bamberg": ["hill", "the Fichtel hills"]}},
	"pilsen": {"kind": "open", "place": "the Pilsen basin", "roads": {"prague": ["hill", "the Brdy hills"]}},
	"prague": {"kind": "hill", "place": "the heights of Štěrboholy", "roads": {"leitmeritz": ["hill", "the White Mountain"], "pilsen": ["hill", "the White Mountain"], "jungbunzlau": ["river", "the Elbe at Brandeis"]}},
	"leitmeritz": {"kind": "hill", "place": "the vineyards of Lobositz", "roads": {"dresden": ["pass", "the Elbe valley"], "prague": ["river", "the Elbe"], "eger": ["river", "the Eger"]}},
	"reichenberg": {"kind": "pass", "place": "the valley of the Neisse", "roads": {}},
	"jungbunzlau": {"kind": "hill", "place": "the bluffs over the Iser", "roads": {"prague": ["river", "the Iser"], "leitmeritz": ["river", "the Iser"]}},
	"kolin": {"kind": "hill", "place": "the ridge of Krzeczhorz", "roads": {"jungbunzlau": ["river", "the Elbe"]}},
	"koniggratz": {"kind": "hill", "place": "the heights west of the town", "roads": {"schweidnitz": ["river", "the upper Elbe"], "glatz": ["river", "the Adler"], "olmutz": ["river", "the Adler"]}},
	"olmutz": {"kind": "hill", "place": "the holy hill", "roads": {"glatz": ["hill", "the edge of the Sudetes"], "neisse": ["hill", "the edge of the Sudetes"], "kolin": ["river", "the March"]}},
}


## The ground an army at "town" holds against an attack from "from": {kind, place}. Without "from", the ground around the town.
static func at(town: String, from := "") -> Dictionary:
	var g: Dictionary = AT.get(town, {"kind": "open", "place": "open fields", "roads": {}})
	if g.roads.has(from):
		return {"kind": g.roads[from][0], "place": g.roads[from][1]}
	return {"kind": g.kind, "place": g.place}


## How much stronger the ground makes the army that holds it. Measured with tools/campaign_odds.gd.
static func worth(kind: String) -> float:
	return KINDS[kind].worth


## One line on what the ground means for one army.
static func meaning(kind: String, holds: bool) -> String:
	match kind:
		"hill":
			return "You hold the high ground. They must climb." if holds else "They hold the high ground. You must climb."
		"river":
			return "They must cross by a bridge or a ford." if holds else "You must cross by a bridge or a ford."
		"pass":
			return "You block a narrow valley that rises toward you." if holds else "They block a narrow valley that rises toward them."
	return "It favors no one."


static func is_id(id: String) -> bool:
	return id.begins_with("ground:")


static func id_of(kind: String, region: String, holder: int, town: String) -> String:
	return "ground:%s:%s:%d:%d" % [kind, region, holder, absi(hash(town)) % 1000]


## The town that stands behind the holder's line, or nothing. Saves from before the landmarks do not name it.
static func town_of(id: String) -> String:
	var p := id.split(":")
	return p[5] if is_id(id) and p.size() > 5 else ""


## The middle of that town, outside the field and behind the holder.
static func town_at(id: String, size: Vector2) -> Vector2:
	var x := size.x * (0.5 + (float(read(id).seed % 7) - 3.0) * 0.05)
	return Vector2(x, -Landmarks.FAR if read(id).holder == 1 else size.y + Landmarks.FAR)


static func read(id: String) -> Dictionary:
	var p := id.split(":")
	return {"kind": p[1], "region": p[2], "holder": int(p[3]), "seed": int(p[4])}


# --- The battlefield --------------------------------------------------------

## The holder starts with two of the three pieces of key ground, so the attacker has to come.
## Drawn with the holder in the north, then turned round if the French hold it.
static func field(id: String) -> BattleTerrain:
	var g := read(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = g.seed + 77
	var t := BattleTerrain.new()
	var j := func(x: float, y: float, by := 30.0) -> Vector2: return Vector2(x + rng.randf_range(-by, by), y + rng.randf_range(-by, by) * 0.6)
	var south := rng.randf_range(-60.0, 60.0)
	match g.kind:
		"hill":
			# One long ridge across the holder's front, with a gentle foreground and a village at its foot.
			for x in [430.0, 640.0, 850.0, 1060.0, 1230.0]:
				t.hills.append({"pos": j.call(x, 300.0, 18.0), "r": 140.0, "h": rng.randf_range(18.0, 21.0)})
			t.hills.append({"pos": j.call(1130, 930), "r": 190.0, "h": 9.0})
			t.woods = [
				{"pos": j.call(190, 420), "rx": 120.0, "ry": 95.0, "rot": 0.3},
				{"pos": j.call(1440, 400), "rx": 105.0, "ry": 100.0, "rot": -0.4},
				{"pos": j.call(330, 760), "rx": 85.0, "ry": 60.0, "rot": 0.2},
			]
			var v: Vector2 = j.call(800, 560)
			var f: Vector2 = j.call(1180, 780)
			t.villages = [{"pos": v, "r": 58.0}, {"pos": f, "r": 34.0}]
			t.keys = [{"pos": Vector2(600, 300), "name": "the near crest"}, {"pos": Vector2(1080, 300), "name": "the far crest"}, {"pos": f, "name": "the farm"}]
			t.roads = [PackedVector2Array([Vector2(760, 0), Vector2(745, 300), v, Vector2(800 + south, 830), Vector2(800 + south, 1100)]),
				PackedVector2Array([Vector2(0, 640), Vector2(420, 600), v, f, Vector2(1600, 850)])]
		"river":
			# A deep river across the middle. One bridge by a village, one ford, and low rises behind the bank.
			var y := rng.randf_range(485.0, 515.0)
			var line := PackedVector2Array([Vector2(-700, y + 40), Vector2(0, y + 20), Vector2(330, y - 12), Vector2(700, y + 14), Vector2(1050, y - 10), Vector2(1330, y + 16), Vector2(1600, y - 5), Vector2(2300, y - 40)])
			t.rivers = [{"w": 17.0, "deep": true, "line": line}]
			var bridge := line[3]
			var ford := line[4].lerp(line[5], 0.45)
			var other := line[1].lerp(line[2], 0.72)
			t.crossings = [{"pos": bridge, "r": 12.0, "bridge": true}, {"pos": ford, "r": 34.0, "bridge": false}]
			t.hills = [
				{"pos": j.call(540, 340), "r": 180.0, "h": 12.0}, {"pos": j.call(1030, 340), "r": 180.0, "h": 12.0},
				{"pos": j.call(420, 880), "r": 180.0, "h": 10.0}, {"pos": j.call(1120, 860), "r": 190.0, "h": 11.0},
			]
			t.woods = [
				{"pos": j.call(160, 300), "rx": 100.0, "ry": 90.0, "rot": 0.2}, {"pos": j.call(1450, 300), "rx": 100.0, "ry": 80.0, "rot": 0.4},
				{"pos": j.call(1420, 700), "rx": 100.0, "ry": 70.0, "rot": -0.3},
			]
			var v := bridge + Vector2(0, -95)
			var f: Vector2 = j.call(760, 760)
			t.villages = [{"pos": v, "r": 50.0}, {"pos": f, "r": 36.0}]
			t.keys = [{"pos": v, "name": "the bridge village"}, {"pos": Vector2(1030, 340), "name": "the far rise"}, {"pos": f, "name": "the hamlet"}]
			t.roads = [PackedVector2Array([Vector2(690, 0), Vector2(690, 220), v, bridge, bridge + Vector2(0, 60), f, Vector2(770 + south, 1100)]),
				PackedVector2Array([Vector2(1190 + south, 1100), Vector2(1180, 800), ford + Vector2(0, 40), ford, ford + Vector2(0, -40), Vector2(1150, 200), Vector2(1160, 0)])]
		"pass":
			# Steep walls on both sides. The valley floor rises to a saddle that the holder stands on.
			for y in [60.0, 330.0, 600.0, 870.0, 1090.0]:
				t.hills.append({"pos": j.call(60.0, y), "r": 250.0, "h": rng.randf_range(38.0, 50.0)})
			for y in [200.0, 560.0]:
				t.hills.append({"pos": j.call(1550.0, y), "r": 290.0, "h": rng.randf_range(44.0, 54.0)})
			for x in [600.0, 800.0, 1000.0]:
				t.hills.append({"pos": Vector2(x, 270), "r": 150.0, "h": 20.0})
			t.hills.append({"pos": j.call(1560.0, 930), "r": 270.0, "h": 44.0})
			t.woods = [
				{"pos": j.call(190, 300), "rx": 130.0, "ry": 170.0, "rot": 0.1}, {"pos": j.call(180, 780), "rx": 120.0, "ry": 180.0, "rot": -0.1},
				{"pos": j.call(1420, 330), "rx": 125.0, "ry": 170.0, "rot": -0.1}, {"pos": j.call(1430, 800), "rx": 120.0, "ry": 170.0, "rot": 0.1},
				{"pos": j.call(560, 470), "rx": 60.0, "ry": 42.0, "rot": 0.3},
			]
			var v: Vector2 = j.call(860, 520)
			var f: Vector2 = j.call(720, 790)
			t.villages = [{"pos": v, "r": 48.0}, {"pos": f, "r": 34.0}]
			t.keys = [{"pos": Vector2(660, 265), "name": "the saddle"}, {"pos": Vector2(950, 265), "name": "the chapel"}, {"pos": f, "name": "the mill"}]
			t.rivers = [{"w": 6.0, "deep": false, "line": PackedVector2Array([Vector2(1000, -700), Vector2(1010, 0), Vector2(1030, 260), Vector2(1000, 520), Vector2(1040, 800), Vector2(1010, 1100), Vector2(1030, 1800)])}]
			t.crossings = [{"pos": Vector2(1000, 520), "r": 12.0, "bridge": true}, {"pos": Vector2(1040, 800), "r": 26.0, "bridge": false}]
			t.roads = [PackedVector2Array([Vector2(780, 0), Vector2(800, 260), v, f, Vector2(740, 1100)])]
		_:
			var v: Vector2 = j.call(780, 545)
			var a: Vector2 = j.call(330, 420)
			var b: Vector2 = j.call(1240, 680)
			t.hills = [{"pos": j.call(450, 780), "r": 190.0, "h": 6.0}, {"pos": j.call(1130, 310), "r": 190.0, "h": 6.0}]
			t.woods = [{"pos": j.call(150, 640), "rx": 95.0, "ry": 80.0, "rot": 0.4}, {"pos": j.call(1450, 460), "rx": 95.0, "ry": 80.0, "rot": 0.4}]
			t.villages = [{"pos": v, "r": 60.0}, {"pos": a, "r": 34.0}, {"pos": b, "r": 34.0}]
			t.keys = [{"pos": v, "name": "the village"}, {"pos": a, "name": "the north farm"}, {"pos": b, "name": "the south farm"}]
			t.roads = [PackedVector2Array([Vector2(740, 0), Vector2(760, 300), v, Vector2(800, 800), Vector2(820, 1100)]),
				PackedVector2Array([Vector2(0, 380), a, v, b, Vector2(1600, 720)])]
	if g.region == "veneto" and g.kind != "pass":
		for at in [Vector2(480, 640), Vector2(1120, 640)] + ([Vector2(470, 440), Vector2(1080, 430)] if g.kind != "river" else []):
			var half := Vector2(rng.randf_range(70, 95), rng.randf_range(42, 58))
			var p: Vector2 = at + Vector2(rng.randf_range(-25, 25), rng.randf_range(-15, 15))
			if t.villages.all(func(x): return x.pos.distance_to(p) > x.r + 95.0) and t.river_at(p).gap > 80.0:
				t.vines.append({"pos": p, "half": half, "rot": rng.randf_range(-0.15, 0.15)})
	if g.seed % 2 == 1:
		_flip(t, func(p: Vector2) -> Vector2: return Vector2(t.size.x - p.x, p.y), true)
	if g.holder == 0:
		_flip(t, func(p: Vector2) -> Vector2: return t.size - p, false)
	t.bake()
	return t


## The middle of the holder's line.
static func stand(id: String) -> Vector2:
	var g := read(id)
	var y: float = LINE.get(g.kind, 190.0)
	return Vector2(800, y if g.holder == 1 else 1100.0 - y)


## Moves every feature. A mirror also turns the slant of woods and vines round.
static func _flip(t: BattleTerrain, to: Callable, mirror: bool) -> void:
	for list in [t.hills, t.woods, t.vines, t.villages, t.keys, t.crossings]:
		for x in list:
			x.pos = to.call(x.pos)
			if mirror and x.has("rot"):
				x.rot = -x.rot
	for r in t.rivers:
		r.line = PackedVector2Array(Array(r.line).map(to))
	t.roads = t.roads.map(func(r): return PackedVector2Array(Array(r).map(to)))


## Puts the regiments in their opening places. The holder stands on the ground. The attacker starts at the far edge.
static func deploy(id: String, list: Array[Regiment]) -> void:
	var g := read(id)
	var A := Formations.Arm
	var foot_y: float = LINE.get(g.kind, 190.0)
	var near := 0.72 if g.kind == "pass" else 1.0          # the valley leaves less room
	for side in 2:
		var mine := list.filter(func(r): return r.side == side)
		var count := {}
		var foot := mine.filter(func(r): return r.arm == A.LINE_INFANTRY).size()
		for r: Regiment in mine:
			var k: int = count.get(r.arm, 0)
			count[r.arm] = k + 1
			var holds: bool = side == g.holder
			var y := foot_y if holds else 170.0
			var at := Vector2.ZERO        # x from the middle, y from the army's own edge
			match r.arm:
				A.LINE_INFANTRY:
					# Leave a lane in the middle for the guns.
					at = Vector2((k - (foot - 1) * 0.5) * 138.0 * near, y)
				A.LIGHT_INFANTRY:
					at = Vector2(-430.0 * near, y + 45.0) if not holds else Vector2(-190.0 * near, y + (55.0 if g.kind == "river" else 95.0))
					at.x += k * 860.0 * near if not holds else k * 380.0 * near
				A.HEAVY_CAVALRY:
					at = Vector2((330.0 - k * 170.0) * near, y - 125.0)
				A.LIGHT_CAVALRY:
					at = Vector2((-330.0 + k * 170.0) * near, y - 125.0)
				A.ARTILLERY:
					# The holder's guns stand in the line, at both ends. The attacker's go before it.
					at = Vector2([-205.0, 205.0][k % 2] * near, y + 62.0)
					if holds:
						at = Vector2([-1.0, 1.0][k % 2] * ((foot - 1) * 69.0 * near + 105.0), y)
			r.pos = Vector2(800.0 + at.x, at.y if side == 1 else 1100.0 - at.y)
