class_name Wars
extends RefCounted
## The wars that can be fought on a campaign map, and everything that differs between them.
##
## Only one war is on the table at a time. Campaign.begin() and Campaign.from_dict() call Campaign.use(), which puts it there.
## Side 0 is France in 1809 and 1747, and the coalition against Prussia in 1757.
## Side 1 is Austria in 1809, the Dutch Republic with its allies in 1747, and Prussia in 1757.
##
## towns   at: longitude and latitude. side: the owner at the start, or 2 for a neutral place that nobody may enter.
##         worth: how much the town matters to its owner's will to fight. depot: supply starts here.
##         region: the look of a battlefield here. Its ground is in ground.gd. tax: what it adds to the purse each week. See Purse.
## nations National leaders. Each has a boon and a burden for every army of the state. They never take the field here.
## label  where the name goes, if there is no room for it below: up or left
## prize   the town of side 1 that decides the war at its end, and the towns France must not lose
## heart   towns each side must not lose, for the computer
## steady  share of a loss of will that counts, if the player leads side 1
## swap    side 1 wears blue and side 0 gold
## end     what the last day of the war is called

const NEUTRAL := 2

const LIST := {
	"1809": {
		"title": "The campaign of 1809", "year": 1809, "start": [4, 10], "weeks": 16, "end": "the truce",
		"land": ["France", "Austria"], "of": ["French", "Austrian", "Neutral"], "men": ["French", "Austrians"], "capital": ["Paris", "Vienna"],
		"prize": "vienna", "temper": ["france", "austria"], "dear": ["ulm", "milan"], "heart": [["ulm", "milan"], ["vienna"]], "steady": [0.45, 0.75], "first": "augsburg",
		"map": {"art": "campaign", "mid": Vector2(13.55, 47.369), "scale": 158.0, "squeeze": 0.6782},
		"nations": [
			{"name": "Napoleon", "boons": {"march": 1.03}, "draft": 0.90,
				"text": "French regiments march a little faster. The war in Spain takes one recruit in ten."},
			{"name": "Emperor Francis", "boons": {"march": 0.97}, "draft": 1.10,
				"text": "The militia sends more recruits. Long wagon trains slow Austrian regiments a little."},
		],
		"towns": {
			"ulm": {"name": "Ulm", "at": Vector2(9.99, 48.40), "side": 0, "worth": 10, "depot": true, "region": "bavaria"},
			"augsburg": {"name": "Augsburg", "at": Vector2(10.90, 48.37), "side": 0, "worth": 8, "region": "bavaria"},
			"ingolstadt": {"name": "Ingolstadt", "at": Vector2(11.43, 48.77), "side": 0, "worth": 3, "region": "bavaria"},
			"regensburg": {"name": "Regensburg", "at": Vector2(12.10, 49.02), "side": 0, "worth": 4, "region": "bavaria"},
			"landshut": {"name": "Landshut", "at": Vector2(12.15, 48.54), "side": 0, "worth": 3, "region": "bavaria"},
			"munich": {"name": "Munich", "at": Vector2(11.58, 48.14), "side": 0, "worth": 10, "region": "bavaria"},
			"passau": {"name": "Passau", "at": Vector2(13.46, 48.57), "side": 0, "worth": 4, "region": "bavaria"},
			"innsbruck": {"name": "Innsbruck", "at": Vector2(11.40, 47.27), "side": 0, "worth": 6, "region": "bavaria"},
			"trent": {"name": "Trent", "at": Vector2(11.12, 46.07), "side": 0, "worth": 3, "region": "veneto"},
			"milan": {"name": "Milan", "at": Vector2(9.19, 45.46), "side": 0, "worth": 14, "depot": true, "region": "veneto"},
			"verona": {"name": "Verona", "at": Vector2(10.99, 45.44), "side": 0, "worth": 6, "region": "veneto"},
			"treviso": {"name": "Treviso", "at": Vector2(12.24, 45.67), "side": 0, "worth": 4, "region": "veneto"},
			"udine": {"name": "Udine", "at": Vector2(13.23, 46.06), "side": 0, "worth": 3, "region": "veneto"},
			"trieste": {"name": "Trieste", "at": Vector2(13.77, 45.65), "side": 1, "worth": 6, "region": "veneto"},
			"laibach": {"name": "Laibach", "at": Vector2(14.51, 46.05), "side": 1, "worth": 4, "region": "veneto"},
			"villach": {"name": "Villach", "at": Vector2(13.85, 46.61), "side": 1, "worth": 3, "region": "bavaria"},
			"graz": {"name": "Graz", "at": Vector2(15.44, 47.07), "side": 1, "worth": 6, "depot": true, "region": "danube"},
			"salzburg": {"name": "Salzburg", "at": Vector2(13.05, 47.80), "side": 1, "worth": 5, "region": "bavaria"},
			"linz": {"name": "Linz", "at": Vector2(14.29, 48.30), "side": 1, "worth": 6, "region": "danube"},
			"budweis": {"name": "Budweis", "at": Vector2(14.47, 48.97), "side": 1, "worth": 3, "region": "danube"},
			"krems": {"name": "Krems", "at": Vector2(15.60, 48.41), "side": 1, "worth": 3, "region": "danube"},
			"vienna": {"name": "Vienna", "at": Vector2(16.37, 48.21), "side": 1, "label": "up", "worth": 26, "depot": true, "region": "danube"},
			"brunn": {"name": "Brünn", "at": Vector2(16.61, 49.20), "side": 1, "worth": 5, "depot": true, "region": "danube"},
			"pressburg": {"name": "Pressburg", "at": Vector2(17.11, 48.15), "side": 1, "worth": 7, "region": "danube"},
			"raab": {"name": "Raab", "at": Vector2(17.64, 47.68), "side": 1, "worth": 4, "region": "danube"},
		},
		"roads": [
			["ulm", "augsburg"], ["ulm", "ingolstadt"], ["augsburg", "ingolstadt"], ["augsburg", "munich"], ["augsburg", "innsbruck"],
			["ingolstadt", "regensburg"], ["ingolstadt", "landshut"], ["munich", "landshut"], ["landshut", "regensburg"], ["landshut", "passau"],
			["regensburg", "passau"], ["regensburg", "budweis"], ["munich", "salzburg"], ["munich", "innsbruck"], ["innsbruck", "salzburg"],
			["innsbruck", "trent"], ["innsbruck", "villach"], ["passau", "linz"], ["salzburg", "linz"], ["salzburg", "villach"],
			["linz", "krems"], ["linz", "budweis"], ["budweis", "brunn"], ["budweis", "krems"], ["krems", "vienna"], ["krems", "brunn"],
			["vienna", "brunn"], ["vienna", "pressburg"], ["pressburg", "raab"], ["vienna", "raab"], ["vienna", "graz"], ["raab", "graz"],
			["graz", "villach"], ["graz", "laibach"], ["villach", "laibach"], ["villach", "udine"], ["laibach", "trieste"], ["laibach", "udine"],
			["trieste", "udine"], ["udine", "treviso"], ["treviso", "verona"], ["treviso", "trent"], ["trent", "verona"], ["verona", "milan"],
		],
	},
	"1747": {
		"title": "The Dutch war of 1747", "year": 1747, "start": [4, 17], "weeks": 22, "end": "winter quarters",
		"land": ["France", "The Republic", "Hesse-Kassel"], "of": ["French", "Allied", "Neutral"], "men": ["French", "allies"], "capital": ["Paris", "The Hague"],
		"prize": "maastricht", "temper": ["", "republic"], "dear": ["antwerp", "brussels"], "heart": [["brussels", "antwerp"], ["maastricht", "bergen"]], "steady": [0.60, 0.80], "first": "breda",
		"map": {"art": "low_countries", "mid": Vector2(4.24, 51.04), "scale": 330.0, "squeeze": 0.6288},
		"nations": [
			{"name": "King Louis XV", "boons": {"march": 1.02}, "draft": 1.0,
				"text": "The king pays for this army and follows it. French regiments march a little faster."},
			{"name": "Prince William of Orange", "boons": {"nerve": 0.98}, "draft": 0.95,
				"text": "The crowd made him stadtholder, and the ranks cheer him. Losses shake regiments a little less. The provinces send recruits late."},
		],
		"towns": {
			"lille": {"name": "Lille", "at": Vector2(3.06, 50.63), "side": 0, "worth": 8, "depot": true, "region": "flanders"},
			"ostend": {"name": "Ostend", "at": Vector2(2.92, 51.23), "side": 0, "worth": 4, "region": "flanders"},
			"bruges": {"name": "Bruges", "at": Vector2(3.22, 51.21), "side": 0, "worth": 5, "region": "flanders"},
			"ghent": {"name": "Ghent", "at": Vector2(3.72, 51.05), "side": 0, "worth": 7, "depot": true, "region": "flanders"},
			"antwerp": {"name": "Antwerp", "at": Vector2(4.40, 51.22), "side": 0, "worth": 11, "region": "flanders"},
			"brussels": {"name": "Brussels", "at": Vector2(4.35, 50.85), "side": 0, "worth": 14, "depot": true, "region": "flanders"},
			"mons": {"name": "Mons", "at": Vector2(3.95, 50.45), "side": 0, "worth": 3, "region": "flanders"},
			"leuven": {"name": "Leuven", "at": Vector2(4.72, 50.88), "side": 0, "worth": 3, "region": "flanders"},
			"namur": {"name": "Namur", "at": Vector2(4.87, 50.46), "side": 0, "worth": 6, "depot": true, "region": "flanders"},
			"liege": {"name": "Liège", "at": Vector2(5.57, 50.64), "side": 0, "worth": 5, "region": "flanders"},
			"tongeren": {"name": "Tongeren", "at": Vector2(5.46, 50.78), "side": 0, "label": "up", "worth": 2, "region": "flanders"},
			"sluis": {"name": "Sluis", "at": Vector2(3.39, 51.31), "side": 1, "worth": 3, "tax": 2, "region": "flanders"},
			"hulst": {"name": "Hulst", "at": Vector2(4.05, 51.28), "side": 1, "worth": 3, "tax": 1, "region": "flanders"},
			"middelburg": {"name": "Middelburg", "at": Vector2(3.61, 51.50), "side": 1, "label": "up", "worth": 7, "tax": 9, "region": "flanders"},
			"bergen": {"name": "Bergen op Zoom", "at": Vector2(4.29, 51.49), "side": 1, "label": "left", "worth": 11, "tax": 3, "region": "flanders"},
			"breda": {"name": "Breda", "at": Vector2(4.78, 51.59), "side": 1, "worth": 8, "tax": 4, "depot": true, "region": "flanders"},
			"rotterdam": {"name": "Rotterdam", "at": Vector2(4.48, 51.92), "side": 1, "worth": 16, "tax": 20, "depot": true, "region": "flanders"},
			"denbosch": {"name": "Den Bosch", "at": Vector2(5.31, 51.69), "side": 1, "worth": 6, "tax": 4, "region": "flanders"},
			"eindhoven": {"name": "Eindhoven", "at": Vector2(5.48, 51.44), "side": 1, "worth": 2, "tax": 1, "region": "flanders"},
			"nijmegen": {"name": "Nijmegen", "at": Vector2(5.86, 51.84), "side": 1, "worth": 7, "tax": 5, "depot": true, "region": "flanders"},
			"venlo": {"name": "Venlo", "at": Vector2(6.17, 51.37), "side": 1, "worth": 4, "tax": 2, "region": "flanders"},
			"roermond": {"name": "Roermond", "at": Vector2(5.99, 51.19), "side": 1, "worth": 3, "tax": 1, "region": "flanders"},
			"maastricht": {"name": "Maastricht", "at": Vector2(5.69, 50.85), "side": 1, "worth": 20, "tax": 6, "depot": true, "region": "flanders"},
			"aachen": {"name": "Aachen", "at": Vector2(6.08, 50.78), "side": 1, "worth": 3, "region": "flanders"},
			"kassel": {"name": "To Kassel", "at": Vector2(6.95, 51.44), "side": 2, "worth": 0, "region": "flanders", "far": "Hesse-Kassel lies five days up this road. It rents out its regiments."},
			"frankfurt": {"name": "To Frankfurt", "at": Vector2(6.95, 50.76), "side": 2, "worth": 0, "region": "flanders", "far": "The free city of Frankfurt lies up this road. It has bankers and hardly any soldiers."},
		},
		"roads": [
			["ostend", "bruges"], ["bruges", "ghent"], ["bruges", "sluis"], ["lille", "bruges"], ["lille", "ghent"], ["lille", "mons"], ["ghent", "sluis"],
			["ghent", "hulst"], ["ghent", "antwerp"], ["ghent", "brussels"], ["hulst", "antwerp"], ["hulst", "sluis"], ["sluis", "middelburg"], ["middelburg", "bergen"],
			["antwerp", "bergen"], ["antwerp", "breda"], ["antwerp", "brussels"], ["antwerp", "leuven"], ["brussels", "leuven"], ["brussels", "mons"], ["brussels", "namur"], ["mons", "namur"],
			["leuven", "namur"], ["leuven", "tongeren"], ["leuven", "eindhoven"], ["namur", "liege"], ["tongeren", "liege"], ["tongeren", "maastricht"], ["liege", "maastricht"], ["liege", "aachen"],
			["maastricht", "aachen"], ["maastricht", "roermond"], ["maastricht", "eindhoven"], ["roermond", "venlo"], ["venlo", "eindhoven"], ["venlo", "nijmegen"], ["eindhoven", "denbosch"], ["denbosch", "nijmegen"],
			["denbosch", "breda"], ["breda", "bergen"], ["breda", "rotterdam"], ["rotterdam", "nijmegen"], ["venlo", "kassel"], ["aachen", "frankfurt"],
		],
	},
	"1757": {
		"title": "The war of 1757", "year": 1757, "start": [4, 18], "weeks": 28, "end": "winter quarters",
		"land": ["The coalition", "Prussia"], "of": ["Allied", "Prussian", "Neutral"], "men": ["allies", "Prussians"], "capital": ["Vienna", "Berlin"],
		"prize": "dresden", "dear": ["prague"], "heart": [["prague"], ["dresden", "breslau", "berlin"]], "steady": [0.60, 0.70], "first": "dresden", "swap": true, "temper": ["concert", "prussia"],
		"map": {"art": "bohemia", "mid": Vector2(14.05, 50.99), "scale": 186.0, "squeeze": 0.6295},
		"nations": [
			{"name": "Empress Maria Theresa", "boons": {"nerve": 0.98}, "draft": 1.12,
				"text": "She wants Silesia back, and her soldiers know it. Losses shake them a little less. Her new cantons send more recruits. Four courts must agree on every plan."},
			{"name": "King Frederick II", "boons": {"march": 1.04}, "draft": 0.88,
				"text": "He answers to nobody and decides at once. Prussian regiments march faster. A state of four million feeds an army made for ten, so recruits are few."},
		],
		"towns": {
			"berlin": {"name": "Berlin", "at": Vector2(13.40, 52.52), "side": 1, "worth": 16, "depot": true, "region": "brandenburg"},
			"magdeburg": {"name": "Magdeburg", "at": Vector2(11.63, 52.12), "side": 1, "worth": 8, "depot": true, "region": "brandenburg"},
			"wittenberg": {"name": "Wittenberg", "at": Vector2(12.65, 51.87), "side": 1, "worth": 3, "region": "brandenburg"},
			"oder": {"name": "Frankfurt an der Oder", "at": Vector2(14.55, 52.34), "side": 1, "worth": 4, "region": "brandenburg"},
			"torgau": {"name": "Torgau", "at": Vector2(13.00, 51.56), "side": 1, "worth": 4, "region": "brandenburg"},
			"halle": {"name": "Halle", "at": Vector2(11.97, 51.48), "side": 1, "worth": 4, "region": "saxony"},
			"leipzig": {"name": "Leipzig", "at": Vector2(12.37, 51.34), "side": 1, "worth": 7, "region": "saxony"},
			"naumburg": {"name": "Naumburg", "at": Vector2(11.81, 51.15), "side": 1, "worth": 2, "region": "saxony"},
			"dresden": {"name": "Dresden", "at": Vector2(13.74, 51.05), "side": 1, "worth": 16, "depot": true, "region": "saxony"},
			"chemnitz": {"name": "Chemnitz", "at": Vector2(12.92, 50.83), "side": 1, "worth": 3, "region": "saxony"},
			"bautzen": {"name": "Bautzen", "at": Vector2(14.42, 51.18), "side": 1, "worth": 3, "region": "saxony"},
			"gorlitz": {"name": "Görlitz", "at": Vector2(14.99, 51.15), "side": 1, "worth": 4, "region": "saxony"},
			"sagan": {"name": "Sagan", "at": Vector2(15.32, 51.61), "side": 1, "worth": 2, "region": "brandenburg"},
			"glogau": {"name": "Glogau", "at": Vector2(16.09, 51.66), "side": 1, "worth": 5, "region": "silesia"},
			"liegnitz": {"name": "Liegnitz", "at": Vector2(16.16, 51.21), "side": 1, "worth": 4, "region": "silesia"},
			"schweidnitz": {"name": "Schweidnitz", "at": Vector2(16.49, 50.84), "side": 1, "worth": 7, "depot": true, "region": "silesia"},
			"breslau": {"name": "Breslau", "at": Vector2(17.03, 51.11), "side": 1, "label": "up", "worth": 13, "depot": true, "region": "silesia"},
			"neisse": {"name": "Neisse", "at": Vector2(17.33, 50.47), "side": 1, "worth": 5, "region": "silesia"},
			"glatz": {"name": "Glatz", "at": Vector2(16.65, 50.44), "side": 1, "worth": 3, "region": "silesia"},
			"eisenach": {"name": "Eisenach", "at": Vector2(10.32, 50.98), "side": 0, "worth": 3, "depot": true, "region": "saxony"},
			"erfurt": {"name": "Erfurt", "at": Vector2(11.03, 50.98), "side": 0, "worth": 5, "region": "saxony"},
			"bamberg": {"name": "Bamberg", "at": Vector2(10.89, 49.89), "side": 0, "worth": 5, "depot": true, "region": "saxony"},
			"hof": {"name": "Hof", "at": Vector2(11.92, 50.32), "side": 0, "worth": 2, "region": "saxony"},
			"eger": {"name": "Eger", "at": Vector2(12.37, 50.08), "side": 0, "worth": 4, "region": "bohemia"},
			"pilsen": {"name": "Pilsen", "at": Vector2(13.38, 49.75), "side": 0, "worth": 4, "region": "bohemia"},
			"prague": {"name": "Prague", "at": Vector2(14.42, 50.08), "side": 0, "worth": 20, "depot": true, "region": "bohemia"},
			"leitmeritz": {"name": "Leitmeritz", "at": Vector2(14.13, 50.53), "side": 0, "worth": 3, "region": "bohemia"},
			"reichenberg": {"name": "Reichenberg", "at": Vector2(15.06, 50.77), "side": 0, "worth": 3, "region": "bohemia"},
			"jungbunzlau": {"name": "Jungbunzlau", "at": Vector2(14.91, 50.42), "side": 0, "worth": 3, "region": "bohemia"},
			"kolin": {"name": "Kolin", "at": Vector2(15.20, 50.03), "side": 0, "worth": 4, "region": "bohemia"},
			"koniggratz": {"name": "Königgrätz", "at": Vector2(15.83, 50.21), "side": 0, "worth": 6, "depot": true, "region": "bohemia"},
			"olmutz": {"name": "Olmütz", "at": Vector2(17.25, 49.59), "side": 0, "worth": 8, "depot": true, "region": "bohemia"},
		},
		"roads": [
			["berlin", "magdeburg"], ["berlin", "wittenberg"], ["berlin", "oder"], ["berlin", "torgau"], ["magdeburg", "halle"], ["magdeburg", "wittenberg"], ["wittenberg", "halle"], ["wittenberg", "torgau"],
			["torgau", "leipzig"], ["torgau", "dresden"], ["halle", "leipzig"], ["halle", "naumburg"], ["halle", "erfurt"], ["leipzig", "naumburg"], ["leipzig", "chemnitz"], ["leipzig", "dresden"],
			["naumburg", "erfurt"], ["naumburg", "hof"], ["dresden", "chemnitz"], ["dresden", "bautzen"], ["dresden", "leitmeritz"], ["chemnitz", "hof"], ["chemnitz", "eger"], ["bautzen", "gorlitz"],
			["gorlitz", "sagan"], ["gorlitz", "liegnitz"], ["gorlitz", "reichenberg"], ["bautzen", "sagan"], ["sagan", "oder"], ["sagan", "glogau"], ["oder", "glogau"], ["glogau", "liegnitz"],
			["glogau", "breslau"], ["liegnitz", "breslau"], ["liegnitz", "schweidnitz"], ["schweidnitz", "breslau"], ["schweidnitz", "glatz"], ["schweidnitz", "koniggratz"], ["breslau", "neisse"], ["neisse", "glatz"],
			["neisse", "olmutz"], ["glatz", "koniggratz"], ["glatz", "olmutz"], ["eisenach", "erfurt"], ["eisenach", "bamberg"], ["bamberg", "hof"], ["erfurt", "hof"], ["bamberg", "eger"],
			["hof", "eger"], ["eger", "pilsen"], ["eger", "leitmeritz"], ["pilsen", "prague"], ["prague", "leitmeritz"], ["prague", "jungbunzlau"], ["prague", "kolin"],
			["leitmeritz", "jungbunzlau"], ["reichenberg", "jungbunzlau"], ["jungbunzlau", "kolin"], ["jungbunzlau", "koniggratz"], ["kolin", "koniggratz"], ["kolin", "olmutz"], ["koniggratz", "olmutz"],
		],
	},
}

static var id := "1809"
static var now: Dictionary = LIST["1809"]


## Whether a reform, an event or a page belongs to the war on the table. Entries without a "war" belong to 1809. A list names several wars.
static func fits(entry: Dictionary) -> bool:
	var war = entry.get("war", "1809")
	return id in war if war is Array else war == id
