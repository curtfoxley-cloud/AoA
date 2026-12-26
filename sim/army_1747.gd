class_name Army1747
extends RefCounted
## The armies of 1747 in the Low Countries. docs/dutch_war.md says what is on record and what is our guess.
##
## line, light, heavy, horse, guns: [name, uniform, experience]

const F := 0
const L := 1
const H := 2
const C := 3
const G := 4
const SIZE := [1.11, 0.95]      # The French came with more men. Set from tools/campaign_balance.gd.

const ALONE := 1.10
const WATCHED := 1.22          # the allies while Frankfurt looks on, with nobody to rent them regiments

const HESSIAN := {"name": "Prince Frederick", "text": "The regent's son. His wife is a daughter of the king of Britain. Last year he took 6,000 Hessians to Scotland.",
	"trait": ["Known to the ranks", "Losses shake his men a little less."], "boons": {"nerve": 0.96}}

const LIST := {
	"saxe": {"side": 0, "title": "Saxe's army", "at": "brussels", "house": 0, "recruits": 250,
		"name": "Saxe", "text": "A marshal who has not lost a battle in this war. At Fontenoy he was so ill that he rode in a wicker cart.",
		"trait": ["Master of the field", "Broken order returns sooner."], "boons": {"order": 1.15, "nerve": 0.97},
		"men": [["Navarre", F, "fo_line", 0.72], ["Royal des Vaisseaux", F, "fo_line", 0.66], ["Monaco", F, "fo_line", 0.6], ["Ségur", F, "fo_line", 0.58], ["Dillon", F, "fo_irish", 0.74],
			["Grassin", L, "fo_light", 0.62], ["Carabiniers", H, "fo_heavy", 0.74], ["Bercheny Hussars", C, "fo_hussar", 0.62], ["1re Brigade", G, "fo_gun", 0.7], ["2e Brigade", G, "fo_gun", 0.66]]},
	"lowendal": {"side": 0, "title": "Löwendal's corps", "at": "ghent", "house": 0, "recruits": 150,
		"name": "Löwendal", "text": "A Dane by blood who has served five crowns. He takes fortresses faster than other men take breakfast.",
		"trait": ["Breaker of walls", "His foot hits a little harder."], "boons": {"steel": 1.05},
		"men": [["Normandie", F, "fo_line", 0.68], ["Limousin", F, "fo_line", 0.58], ["Montboissier", F, "fo_line", 0.55], ["Löwendal", F, "fo_line", 0.6],
			["La Morlière", L, "fo_light", 0.58], ["Royal Dragons", H, "fo_heavy", 0.6], ["1re Brigade", G, "fo_gun", 0.68]]},
	"clermont": {"side": 0, "title": "Clermont's corps", "at": "namur", "house": 0, "recruits": 150,
		"name": "Clermont", "text": "A count, an abbot and a general, in that order of talent.",
		"trait": ["Born to it", "He has no gift that shows in the field."], "boons": {},
		"men": [["Picardie", F, "fo_line", 0.68], ["Auvergne", F, "fo_line", 0.62], ["La Couronne", F, "fo_line", 0.56],
			["Volontaires Bretons", L, "fo_light", 0.52], ["Royal Pologne", H, "fo_heavy", 0.58], ["Beausobre Hussars", C, "fo_hussar", 0.55], ["1re Brigade", G, "fo_gun", 0.62]]},
	"contades": {"side": 0, "title": "Contades's corps", "at": "antwerp", "house": 0, "recruits": 150,
		"name": "Contades", "text": "He took the forts below Antwerp this spring, before the allies had found their boots.",
		"trait": ["Early riser", "His regiments march a little faster."], "boons": {"march": 1.04},
		"men": [["La Marine", F, "fo_line", 0.66], ["Royal", F, "fo_line", 0.6], ["Bettens", F, "fo_line", 0.62],
			["Fischer's Chasseurs", L, "fo_light", 0.6], ["Mestre de Camp Dragons", H, "fo_heavy", 0.6], ["1re Brigade", G, "fo_gun", 0.64]]},
	"waldeck": {"side": 1, "title": "Dutch army", "at": "breda", "house": 2, "recruits": 250, "state": "nl",
		"name": "Waldeck", "text": "A German prince who leads the Dutch in the field. He is brave, and he is not patient.",
		"trait": ["At the front", "His regiments march a little faster."], "boons": {"march": 1.04},
		"men": [["Oranje-Gelderland", F, "nl_line", 0.52], ["Waldeck", F, "nl_line", 0.58], ["Stürler", F, "nl_line", 0.64],
			["Free companies", L, "nl_light", 0.45], ["Carabiniers", H, "nl_heavy", 0.48], ["Hessen-Homburg Dragoons", C, "nl_horse", 0.5], ["1. Batterij", G, "nl_gun", 0.56], ["2. Batterij", G, "nl_gun", 0.52]]},
	"schwartzenberg": {"side": 1, "title": "Zeeland corps", "at": "bergen", "house": 2, "recruits": 200, "state": "nl",
		"name": "Schwartzenberg", "text": "He holds the Scheldt with whatever The Hague can spare. It is never enough.",
		"trait": ["Used to dikes", "His regiments change formation a little faster."], "boons": {"form": 0.94},
		"men": [["Colyear's Scots", F, "gb_line", 0.66], ["Evertsen", F, "nl_line", 0.48], ["Deutz", F, "nl_line", 0.46],
			["Loudon's Highlanders", L, "gb_light", 0.58], ["Schack Dragoons", C, "nl_horse", 0.46], ["1. Batterij", G, "nl_gun", 0.54]]},
	"cumberland": {"side": 1, "title": "British army", "at": "eindhoven", "house": 4, "recruits": 200, "state": "gb",
		"name": "Cumberland", "text": "A duke of 26, and the king's son. His men like his courage more than his plans.",
		"trait": ["Stands his ground", "Losses shake his men a little less."], "boons": {"nerve": 0.96},
		"men": [["Wolfe's 8th", F, "gb_line", 0.66], ["Pulteney's 13th", F, "gb_line", 0.68], ["Crawford's 25th", F, "gb_line", 0.66], ["Dejean's 37th", F, "gb_line", 0.62],
			["Scots Greys", H, "gb_heavy", 0.76], ["Cumberland's Dragoons", C, "gb_horse", 0.62], ["1st Battery", G, "gb_gun", 0.66], ["2nd Battery", G, "gb_gun", 0.62]]},
	"batthyany": {"side": 1, "title": "Austrian army", "at": "maastricht", "house": 1, "recruits": 200, "state": "ao",
		"name": "Batthyány", "text": "A Hungarian who drove the French out of Bavaria in 1745. Vienna tells him to be careful with its army.",
		"trait": ["Careful", "Broken order returns a little sooner."], "boons": {"order": 1.06},
		"men": [["Wurmbrand", F, "ao_line", 0.58], ["Los Rios", F, "ao_line", 0.56], ["Arenberg", F, "ao_line", 0.55], ["Prinz Karl", F, "ao_line", 0.5],
			["Karlstadt Croats", L, "ao_light", 0.62], ["Trips Hussars", C, "ao_hussar", 0.62], ["1. Batterie", G, "ao_gun", 0.55]]},
}


## The last words of the war of 1747.
static func outcome(c: Campaign) -> String:
	if c.will[0] <= 0.0:
		return "Versailles has had enough. King Louis gives back what he took, and asks for a peace without winners."
	if c.will[1] <= 0.0:
		return "The provinces will pay no more. The Hague asks for terms, and France writes them."
	if c.owner.maastricht == 0:
		return "The armies go into winter quarters. Maastricht is French, and the road into the Republic lies open. The Hague asks for terms."
	if c.will[1] < Campaign.TRUCE:
		return "The armies go into winter quarters. Maastricht stands, but the Republic is worn out and asks for terms."
	return "The armies go into winter quarters. Maastricht stands, and so does the Republic. In the real war it did not go so well."
