class_name Army1757
extends RefCounted
## The armies of 1757 in Saxony, Bohemia and Silesia. docs/prussia.md says what is on record and what is our guess.
##
## men: [name, arm, uniform, experience, size]. A size of 1 is a full regiment.
## late: the week in which the army reaches the war. Until then it is on the road.

const F := 0
const L := 1
const H := 2
const C := 3
const G := 4
const SIZE := [1.15, 1.0]       # The coalition had far more men. Set from tools/campaign_balance.gd.

const LIST := {
	"karl": {"side": 0, "title": "Prince Charles's army", "at": "prague", "house": 1, "recruits": 250, "state": "ao",
		"name": "Charles of Lorraine", "text": "The Empress's brother-in-law. Frederick has beaten him three times. Vienna is polite about it.",
		"trait": ["Of the family", "He has no gift that shows in the field."], "boons": {},
		"men": [["Kaiser", F, "ao_line", 0.60], ["Karl Lothringen", F, "ao_line", 0.58], ["Harrach", F, "ao_line", 0.54], ["Wallis", F, "ao_line", 0.52], ["Grenadier Corps", F, "ao_line", 0.72],
			["Warasdin Croats", L, "ao_light", 0.62], ["Serbelloni Cuirassiers", H, "ao_heavy", 0.62], ["Nádasdy Hussars", C, "ao_hussar", 0.66], ["1. Batterie", G, "ao_gun", 0.66, 1.2], ["2. Batterie", G, "ao_gun", 0.62, 1.2]]},
	"konigsegg": {"side": 0, "title": "Königsegg's corps", "at": "reichenberg", "house": 1, "recruits": 180, "state": "ao",
		"name": "Königsegg", "text": "He guards the passes to Lusatia, and a great many sacks of flour.",
		"trait": ["Good at camps", "Broken order returns a little sooner."], "boons": {"order": 1.06},
		"men": [["Harsch", F, "ao_line", 0.54], ["Mercy", F, "ao_line", 0.52], ["Sprecher", F, "ao_line", 0.48],
			["Banal Croats", L, "ao_light", 0.58], ["Batthyány Dragoons", H, "ao_heavy", 0.56], ["1. Batterie", G, "ao_gun", 0.58, 1.2]]},
	"daun": {"side": 0, "title": "Daun's army", "at": "koniggratz", "house": 1, "recruits": 250, "state": "ao",
		"name": "Daun", "text": "He wrote the new Austrian drill book. He picks a hill, looks at it for two days, and is right about it.",
		"trait": ["Never in a hurry", "Losses shake his men less, and they march a little slower."], "boons": {"nerve": 0.94, "march": 0.96},
		"men": [["Daun", F, "ao_line", 0.60], ["Botta", F, "ao_line", 0.62], ["Deutschmeister", F, "ao_line", 0.58], ["Neipperg", F, "ao_line", 0.54],
			["Szluin Croats", L, "ao_light", 0.60], ["De Ligne Dragoons", H, "ao_heavy", 0.68], ["Baranyay Hussars", C, "ao_hussar", 0.62], ["1. Batterie", G, "ao_gun", 0.68, 1.2], ["2. Batterie", G, "ao_gun", 0.64, 1.2]]},
	"arenberg": {"side": 0, "title": "Arenberg's corps", "at": "eger", "house": 1, "recruits": 150, "state": "ao",
		"name": "Arenberg", "text": "A duke from the Austrian Netherlands. His regiments speak French, German and three kinds of Czech.",
		"trait": ["Many tongues", "His regiments change formation a little more slowly."], "boons": {"form": 1.04},
		"men": [["Arenberg", F, "ao_line", 0.55], ["Los Rios", F, "ao_line", 0.55], ["Salm", F, "ao_line", 0.50],
			["Karlstadt Croats", L, "ao_light", 0.58], ["Stampach Cuirassiers", H, "ao_heavy", 0.58], ["1. Batterie", G, "ao_gun", 0.58, 1.2]]},
	"soubise": {"side": 0, "title": "Soubise's army", "at": "eisenach", "house": 0, "recruits": 200, "state": "fo", "late": 15,
		"name": "Soubise", "text": "Madame de Pompadour thinks highly of him. The army has not been asked.",
		"trait": ["A friend at court", "Losses shake his men a little sooner."], "boons": {"nerve": 1.04},
		"men": [["Piémont", F, "fo_line", 0.60], ["Mailly", F, "fo_line", 0.54], ["Poitou", F, "fo_line", 0.52], ["Rohan-Montbazon", F, "fo_line", 0.50], ["Provence", F, "fo_line", 0.46],
			["Fischer's Chasseurs", L, "fo_light", 0.58], ["La Reine Cuirassiers", H, "fo_heavy", 0.56], ["1re Brigade", G, "fo_gun", 0.62], ["2e Brigade", G, "fo_gun", 0.58]]},
	"hildburghausen": {"side": 0, "title": "Army of the Empire", "at": "bamberg", "house": 3, "recruits": 200, "state": "re", "late": 17,
		"name": "Hildburghausen", "text": "Some two hundred princes, towns and abbeys have each sent him a few men. One sent the drum, and another the drummer.",
		"trait": ["Two hundred masters", "His regiments tire sooner."], "boons": {"wind": 1.08},
		"men": [["Blau-Würzburg", F, "re_line", 0.55], ["Kurmainz", F, "re_line", 0.42], ["Hesse-Darmstadt", F, "re_line", 0.46], ["Franconian Circle", F, "re_line", 0.28],
			["Hohenzollern Cuirassiers", H, "re_heavy", 0.36], ["Splényi Hussars", C, "ao_hussar", 0.58], ["1. Batterie", G, "re_gun", 0.40]]},
	"king": {"side": 1, "title": "Army of the King", "at": "dresden", "house": 5, "recruits": 220, "state": "pr",
		"name": "Keith", "text": "A Scot who has served Spain and Russia. He runs the King's army when the King is elsewhere, and tells him so when he is wrong.",
		"trait": ["A calm Scot", "Broken order returns a little sooner."], "boons": {"order": 1.06},
		"men": [["Garde", F, "pr_guard", 0.88], ["Itzenplitz", F, "pr_line", 0.82], ["Winterfeldt", F, "pr_line", 0.76], ["Forcade", F, "pr_line", 0.74], ["Retzow Grenadiers", F, "pr_guard", 0.80],
			["Freibataillon Mayr", L, "pr_light", 0.42], ["Garde du Corps", H, "pr_heavy", 0.82], ["Zieten Hussars", C, "pr_hussar", 0.82], ["1. Batterie", G, "pr_gun", 0.66], ["2. Batterie", G, "pr_gun", 0.62]]},
	"moritz": {"side": 1, "title": "Moritz's corps", "at": "chemnitz", "house": 5, "recruits": 160, "state": "pr",
		"name": "Moritz of Anhalt-Dessau", "text": "The Old Dessauer's youngest son. He grew up between two ranks of grenadiers, and reads people better than books.",
		"trait": ["Born in the ranks", "His regiments change formation a little faster."], "boons": {"form": 0.95},
		"men": [["Hülsen", F, "pr_line", 0.74], ["Manteuffel", F, "pr_line", 0.74], ["Kalckstein", F, "pr_line", 0.76],
			["Freibataillon Le Noble", L, "pr_light", 0.40], ["Rochow Cuirassiers", H, "pr_heavy", 0.78], ["Szekely Hussars", C, "pr_hussar", 0.66], ["1. Batterie", G, "pr_gun", 0.62]]},
	"bevern": {"side": 1, "title": "Bevern's corps", "at": "gorlitz", "house": 5, "recruits": 160, "state": "pr",
		"name": "Bevern", "text": "The King's cousin by marriage. At Lobositz his men ran out of powder, so he sent them down the hill with the bayonet.",
		"trait": ["Cold steel", "His foot hits a little harder."], "boons": {"steel": 1.05},
		"men": [["Bevern", F, "pr_line", 0.76], ["Prinz von Preussen", F, "pr_line", 0.74], ["Kleist", F, "pr_line", 0.74],
			["Normann Dragoons", H, "pr_horse", 0.74], ["Puttkamer Hussars", C, "pr_hussar", 0.70], ["1. Batterie", G, "pr_gun", 0.62]]},
	"schwerin": {"side": 1, "title": "Schwerin's army", "at": "schweidnitz", "house": 5, "recruits": 200, "state": "pr",
		"name": "Schwerin", "text": "A field marshal of 72. At Mollwitz he sent the young King away and won the battle for him. The King has not quite forgiven it.",
		"trait": ["This way, my sons", "Losses shake his men less."], "boons": {"nerve": 0.94},
		"men": [["Schwerin", F, "pr_line", 0.82], ["Fouqué", F, "pr_line", 0.74], ["Kreytzen", F, "pr_line", 0.72], ["Tresckow", F, "pr_line", 0.76],
			["Bayreuth Dragoons", H, "pr_horse", 0.84], ["Wartenberg Hussars", C, "pr_hussar", 0.72], ["1. Batterie", G, "pr_gun", 0.64], ["2. Batterie", G, "pr_gun", 0.60]]},
}


## The last words of the war of 1757. The player is Prussia.
static func outcome(c: Campaign) -> String:
	if "peace_1" in c.seen:
		return "Vienna asked for terms, and you accepted. Silesia is Prussian, and four courts blame each other."
	if c.will[0] <= 0.0:
		return "The coalition has fallen apart. Petersburg blames Vienna, Vienna blames Versailles, and Silesia is Prussian."
	if c.will[1] <= 0.0:
		return "Prussia can bear no more. The King signs what is put before him. Silesia goes back to Vienna, and Prussia goes back to being small."
	if c.owner.dresden == 0:
		return "The armies go into winter quarters, and the allies winter in Dresden. Prussia has nothing left to bargain with."
	if c.will[1] < Campaign.TRUCE:
		return "The armies go into winter quarters. Dresden is held, but Prussia is worn out. The King asks for terms."
	return "The armies go into winter quarters. Prussia stands, with half of Europe against it. In the real war the King's two greatest days came next: Rossbach on 5 November and Leuthen on 5 December."
