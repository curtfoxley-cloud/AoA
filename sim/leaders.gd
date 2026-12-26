class_name Leaders
extends RefCounted
## Generals and colonels, and the small effects of their character.
##
## A boon is a multiplier near 1.0 on one number of the simulation. Regiment.boon() reads it.
##   march   speed on the march             nerve   morale lost to casualties (lower is better)
##   form    time to change formation       rally   how fast routed men recover
##   wind    fatigue gained (lower: better)  order   how fast broken order returns
##   aim     casualties caused by fire      steel   power in melee
##   risk    chance that the colonel falls
## Two work between battles, in War:
##   learn   experience gained in battle    care    lost men who come back

const TRAITS := {
	"pace": {"name": "Drives the pace", "text": "The regiment marches a little faster.", "boons": {"march": 1.06}},
	"drill": {"name": "Loves the drill book", "text": "It changes formation a little faster.", "boons": {"form": 0.90}},
	"cool": {"name": "Cool under fire", "text": "Losses shake it a little less.", "boons": {"nerve": 0.93}},
	"loved": {"name": "Loved by the ranks", "text": "If it breaks, it rallies sooner.", "boons": {"rally": 1.3}},
	"aim": {"name": "Insists on aimed fire", "text": "Its fire hits a little harder.", "boons": {"aim": 1.05}, "not": [2, 3]},
	"front": {"name": "Leads from the front", "text": "It fights harder hand to hand. The colonel is in more danger.", "boons": {"steel": 1.08, "risk": 1.8}, "not": [4]},
	"spares": {"name": "Spares the men's legs", "text": "It tires more slowly.", "boons": {"wind": 0.86}},
	"strict": {"name": "Strict about the ranks", "text": "Broken order returns sooner.", "boons": {"order": 1.3}},
	"teacher": {"name": "Teaches the recruits", "text": "It learns more from each battle.", "boons": {"learn": 1.4}},
	"careful": {"name": "Looks after the wounded", "text": "More of its lost men come back.", "boons": {"care": 1.2}},
}

## The generals a player can serve as. The traits rest on the record that "text" names. See docs/leaders.md for sources.
const GENERALS := {
	"saint_hilaire": {"name": "Saint-Hilaire", "text": "He led the assault on the Pratzen heights at Austerlitz. Many of his men in 1809 were raw recruits, and they fought well.",
		"traits": [["Fearless", "Losses shake the division a little less.", {"nerve": 0.95}], ["Makes soldiers of recruits", "Regiments learn more from each battle.", {"learn": 1.3}]],
		"line": ["57e Ligne", "72e Ligne", "105e Ligne", "3e Ligne"], "light": "10e Légère", "heavy": ["2e Cuirassiers", "fr_heavy"], "horse": "5e Hussards", "xp": 0.58, "recruits": 350},
	"friant": {"name": "Friant", "text": "In 1805 he marched his division 70 miles in 46 hours and reached Austerlitz in time to fight.",
		"traits": [["Hard marcher", "The division marches a little faster.", {"march": 1.05}], ["Tireless", "It tires more slowly.", {"wind": 0.90}]],
		"line": ["33e Ligne", "48e Ligne", "108e Ligne", "111e Ligne"], "light": "15e Légère", "heavy": ["3e Cuirassiers", "fr_heavy"], "horse": "7e Hussards", "xp": 0.68, "recruits": 200},
	"broussier": {"name": "Broussier", "text": "He covered the retreat after the defeat at Sacile in April 1809. By June he had taken Graz.",
		"traits": [["Steady in bad hours", "Broken regiments rally sooner.", {"rally": 1.25}], ["Leaves few behind", "More lost men come back.", {"care": 1.12}]],
		"line": ["84e Ligne", "92e Ligne", "9e Ligne", "106e Ligne"], "light": "8e Légère", "heavy": ["28e Dragons", "fr_dragoon"], "horse": "6e Hussards", "xp": 0.65, "recruits": 250},
	"new_man": {"name": "", "text": "An invented general who rose from the ranks. Chance gives him two traits. His division is green, but his depot is full.",
		"traits": [], "line": ["18e Ligne", "4e Ligne", "46e Ligne", "24e Ligne"], "light": "26e Légère", "heavy": ["3e Cuirassiers", "fr_heavy"], "horse": "7e Hussards", "xp": 0.52, "recruits": 550},
}

## The commanders of the German divisions. names and xp follow the order of arms: four of line, light, heavy horse, light horse, two batteries.
## coats: the uniform for each arm, in the order of Formations.Arm.
const ALLIES := {
	"wrede": {"name": "Wrede", "text": "He fought with the French and distrusted them. In 1813 he led the Bavarians against Napoleon at Hanau.", "trait": ["Hot temper", "His men march a little faster."], "boons": {"march": 1.05},
		"names": ["3. Prinz Karl", "13. Linien", "6. Herzog Wilhelm", "7. Löwenstein", "6. Laroche", "Minuzzi Dragoner", "König Chevaulegers", "Linien-Batterie", "Leichte Batterie"], "xp": [0.62, 0.55, 0.58, 0.52, 0.6, 0.55, 0.62, 0.6, 0.6],
		"coats": ["ba_line", "ba_light", "ba_heavy", "ba_light_horse", "ba_gun"]},
	"neubronn": {"name": "Neubronn", "text": "He led the foot of Württemberg under Vandamme in 1809.", "trait": ["Strict drill", "Broken order returns sooner."], "boons": {"order": 1.12},
		"names": ["Kronprinz", "Herzog Wilhelm", "Phull", "Camrer", "König-Jäger", "Leib-Chevaulegers", "Herzog Louis Jäger", "1. Fußbatterie", "Reitende Batterie"], "xp": [0.66, 0.6, 0.6, 0.55, 0.72, 0.66, 0.66, 0.62, 0.66],
		"coats": ["wu_line", "wu_light", "wu_heavy", "wu_light_horse", "wu_gun"]},
	"zezschwitz": {"name": "Zezschwitz", "text": "He led the first Saxon division at Wagram.", "trait": ["Old school", "Losses shake his men a little less."], "boons": {"nerve": 0.97},
		"names": ["König", "Prinz Maximilian", "Prinz Friedrich", "Prinz Anton", "Schützen Metzsch", "Garde du Corps", "Prinz Clemens Chevaulegers", "1. Fußbatterie", "2. Fußbatterie"], "xp": [0.5, 0.42, 0.42, 0.4, 0.45, 0.8, 0.66, 0.5, 0.48],
		"coats": ["sa_line", "sa_light", "sa_heavy", "sa_light_horse", "sa_gun"]},
}
const AUSTRIANS := {
	"kolowrat": {"name": "Kolowrat", "text": "He led a corps from Bohemia in 1809. It attacked at Linz in May and held the right wing at Wagram.", "names": ["IR 20 Kaunitz", "IR 56 W. Colloredo", "IR 28 Frelich", "IR 21 Rohan", "IR 18 Stuart", "2. Jäger", "KR 6 Liechtenstein", "HR 7 Liechtenstein", "3. Batterie", "4. Batterie"],
		"trait": ["Steady hand", "Broken order returns a little sooner."], "boons": {"order": 1.05}},
	"bellegarde": {"name": "Bellegarde", "text": "He led the first corps in 1809, from Bohemia to Aspern and Wagram. He was careful of his men.", "names": ["IR 17 Reuss-Plauen", "IR 36 Kolowrat", "IR 11 Erzherzog Rainer", "IR 47 Vogelsang", "IR 35 Argenteau", "3. Jäger", "KR 8 Hohenzollern", "HR 6 Blankenstein", "5. Batterie", "6. Batterie"],
		"trait": ["Careful", "Losses shake his men a little less."], "boons": {"nerve": 0.96}},
	"hohenzollern": {"name": "Prince Hohenzollern", "text": "He won the Order of Maria Theresa for bravery, and fought in the front line at Aspern.", "trait": ["In the front line", "Losses shake his men a little less."], "boons": {"nerve": 0.96}},
	"frimont": {"name": "Frimont", "text": "A cavalry leader who made his name at Marengo. He led the rearguard at the Piave.", "trait": ["Born to the saddle", "His horse hit harder, and broken regiments rally sooner."], "horse": {"steel": 1.08}, "boons": {"rally": 1.1}},
	"hiller": {"name": "Hiller", "text": "He turned on the French at Neumarkt in April 1809 and beat them. Nine days later his corps fought hard for the bridge at Ebersberg.", "trait": ["Stubborn in retreat", "Broken order returns sooner."], "boons": {"order": 1.15}},
}

const FAMILY := ["Morel", "Garnier", "Lefort", "Chauvin", "Marchais", "Delorme", "Fabvier", "Rousselot", "Tessier", "Boyeldieu", "Carlier", "Vasseur", "Duhamel", "Picard", "Lacombe", "Barrois", "Gauthrin", "Hulot", "Perrin", "Sicard", "Tavernier", "Collin", "Royer", "Maillard", "Desnoyers", "Courtois", "Bessard", "Aubry", "Lemoine", "Pascal"]

const FAMILY_DUTCH := ["Van Dijk", "De Vries", "Bakker", "Van Loon", "Brouwer", "Mulder", "De Graaf", "Hoekstra", "Van den Berg", "Kuiper", "Verhoeven", "Van Leeuwen", "Dekker", "Postma", "Van Beek", "De Wit", "Schouten", "Van Houten", "Terpstra", "Van Rijn", "Smit", "Hendriks", "Van Dam", "Blom"]
const FAMILY_PRUSSIA := ["Arnim", "Bredow", "Rohr", "Quast", "Lettow", "Borcke", "Knobelsdorff", "Wedel", "Below", "Zastrow", "Massow", "Stutterheim"]
const FAMILY_HESSE := ["Riedel", "Vogt", "Schaefer", "Hahn", "Kessler", "Wagener", "Lotz", "Schreiber", "Bickel", "Heppe", "Kraushaar", "Dippel"]
const FAMILY_BRITAIN := ["Harding", "Ashby", "Fletcher", "Cole", "Bennett", "Marsh", "Forbes", "Reid", "Whitlock", "Tanner", "Hale", "Pryce", "Barlow", "Sutton", "Webb", "Crewe"]

const FAMILY_AUSTRIA := ["Hartmann", "Weber", "Kinsky", "Novak", "Szabo", "Lehmann", "Radic", "Wagner", "Horvath", "Steiner", "Kolar", "Berger", "Molnar", "Pichler", "Dvorak", "Haller", "Petrovic", "Lang", "Farkas", "Auer", "Benda", "Riedl", "Kovacs", "Winkler", "Hruska", "Egger", "Vukovic", "Seidl", "Balogh", "Moser", "Sedlak", "Thurn", "Kern", "Baranyi", "Fuchs", "Marek", "Gruber", "Toth", "Zeller", "Pokorny", "Brandt", "Varga", "Kaiser", "Havel", "Lorenz", "Nemeth", "Ritter", "Simic", "Vogl", "Zich"]

## Who commands all Austrian corps, if the player leads Austria. The effects touch five corps, so they are small.
const CHIEFS := {
	"charles": {"name": "Archduke Charles", "text": "He rebuilt the army after 1805, and he did not want this war. At Aspern he will be the first to beat Napoleon in a great battle.",
		"traits": [["The reformer", "Broken order returns sooner in every corps.", {"order": 1.10}], ["Careful of his men", "Losses shake every corps a little less.", {"nerve": 0.97}]]},
	"john": {"name": "Archduke John", "text": "He is 27 and pressed for war. He won at Sacile in April 1809. He knows the Tyrol better than any general.",
		"traits": [["Presses on", "Every corps marches a little faster.", {"march": 1.03}], ["Friend of the militia", "Every corps tires more slowly.", {"wind": 0.94}]]},
	"new_chief": {"name": "", "text": "An invented general from an old family. Chance gives him two traits.", "traits": []},
}


## An invented colonel for a regiment. "taken" holds the family names in use.
static func colonel(rng: RandomNumberGenerator, arm: int, taken: Array, house := 0) -> Dictionary:
	var all: Array = [FAMILY, FAMILY_AUSTRIA, FAMILY_DUTCH, FAMILY_HESSE, FAMILY_BRITAIN, FAMILY_PRUSSIA][house]
	var names := all.filter(func(n): return not n in taken)
	if names.is_empty():
		names = all.duplicate()
	var fit := TRAITS.keys().filter(func(t): return not arm in TRAITS[t].get("not", []))
	return {"name": names[rng.randi() % names.size()], "trait": fit[rng.randi() % fit.size()], "battles": 0, "out": false}


## A general as the war keeps him: name, text, traits as [name, effect, boons].
static func general(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var g: Dictionary = GENERALS[id].duplicate(true)
	g.id = id
	if g.traits.is_empty():
		g.name = FAMILY[rng.randi() % FAMILY.size()]
		var pool := TRAITS.keys().filter(func(t): return t != "front")
		for i in 2:
			var t: String = pool.pop_at(rng.randi() % pool.size())
			# A general touches the whole division, so his effect is weaker than a colonel's.
			var soft := {}
			for k in TRAITS[t].boons:
				soft[k] = 1.0 + (TRAITS[t].boons[k] - 1.0) * 0.7
			g.traits.append([TRAITS[t].name, TRAITS[t].text.replace("The regiment", "The division"), soft])
	return g


## The commander of all Austrian corps: name, text, traits as [name, effect, boons].
static func chief(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var g: Dictionary = CHIEFS[id].duplicate(true)
	g.id = id
	if g.traits.is_empty():
		g.name = "Count " + FAMILY_AUSTRIA[rng.randi() % FAMILY_AUSTRIA.size()]
		var pool := TRAITS.keys().filter(func(t): return t != "front" and t != "aim")
		for i in 2:
			var t: String = pool.pop_at(rng.randi() % pool.size())
			var soft := {}
			for k in TRAITS[t].boons:
				soft[k] = 1.0 + (TRAITS[t].boons[k] - 1.0) * 0.5
			g.traits.append([TRAITS[t].name, TRAITS[t].text.replace("The regiment", "Every corps").replace("the regiment", "every corps"), soft])
	return g


static func join(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := a.duplicate()
	for k in b:
		out[k] = out.get(k, 1.0) * b[k]
	return out
