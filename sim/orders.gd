class_name Orders
extends RefCounted
## Orders from the Emperor, Napoleon or Francis: a tree of goals on three roads, one tree for each side. Each order opens the next one on its road.
##
## The player answers an open order in one of three ways:
##   obey      do it by the Emperor's date. A little will if kept, a little lost if broken.
##   sooner    promise it in about half the time. Much will if kept, much lost if broken.
##   refuse    it costs will at once and earns nothing, but the next order opens.
## The deed itself always earns the named reward, promised or not, early or late. A broken promise costs only will.
##
## road      0 Vienna, 1 Italy, 2 the army
## goal      see met()          weeks    the Emperor's date, counted from the answer
## reward    {name, text, who, arms, boons, state, power, fx}
##   who     index in Campaign.armies of the army that gets the boons, or -1 for all
## side      1 for an Austrian order. Only the player's side gets orders.
##   state   like Reforms: {draft, raw, straggle, drill, glory}
##   fx      effects at once, as in CampaignEvents.apply()
## docs/orders.md says what each one rests on.

const ROADS := {"1809": [["The road to Vienna", "The war in Italy", "The army"], ["The war in Germany", "Italy and the Tyrol", "The army"]],
	"1747": [[], ["The rivers", "The purse", "The House of Orange"]],
	"1757": [[], ["Bohemia", "The ring of enemies", "The army"]]}
## Who gives the orders: {title, by}.
const DESK := {"1809": {"title": "Orders from the Emperor", "by": "the Emperor"}, "1747": {"title": "Instructions from The Hague", "by": "The Hague"}, "1757": {"title": "The King's plans", "by": "the King"}}
const REFUSE := 4.0           # will lost by refusing
const KEPT := [2.0, 7.0]      # will gained by a promise kept: the Emperor's date, or sooner
const BROKEN := [3.0, 8.0]

const LIST := {
	"inn": {"road": 0, "name": "Over the Inn", "weeks": 5, "goal": {"towns": ["salzburg"]}, "ask": "Take Salzburg.",
		"text": "The Austrians think they are the ones attacking. Correct them. I want my dispatches dated from Salzburg.",
		"reward": {"name": "The Tyrol hunters", "text": "Bavarian foresters join your light regiments. They shoot 8% better in both armies.",
			"who": -1, "arms": [1], "boons": {"aim": 1.08}, "power": 1.05}},
	"danube": {"road": 0, "name": "The bridges of the Danube", "weeks": 5, "goal": {"towns": ["linz", "krems"]}, "ask": "Hold Linz and Krems.",
		"text": "They will burn every bridge between you and Vienna. I do not wish to hear about bridges. I wish to hear that you have crossed.",
		"reward": {"name": "The pontoon train", "text": "Boats on wagons follow your armies. Forced marches cost half as many men.",
			"state": {"straggle": 0.5}}},
	"vienna": {"road": 0, "name": "The keys of Vienna", "weeks": 5, "goal": {"towns": ["vienna"]}, "ask": "Take Vienna.",
		"text": "I slept at Schönbrunn in 1805. The beds were good. Have my room made ready.",
		"reward": {"name": "The Vienna arsenal", "text": "The arsenal falls with its guns and powder. Your batteries fire 10% faster.",
			"who": -1, "arms": [4], "boons": {"load": 1.10}, "power": 1.06}},
	"thunder": {"road": 0, "name": "One clap of thunder", "weeks": 4, "goal": {"wins_with": "vienna"}, "ask": "Win a battle while you hold Vienna.",
		"text": "A capital is only a city. An army is a war. Find theirs and finish it.",
		"reward": {"name": "A marshal's baton", "text": "Your general gets his baton on the field. Losses shake both armies 5% less, and Austria loses 6 will.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"nerve": 0.95}, "power": 1.04, "fx": {"foe_will": -6}}},

	"trieste": {"road": 1, "name": "A harbor for the Emperor", "weeks": 5, "goal": {"towns": ["trieste"]}, "ask": "Take Trieste.",
		"text": "The English unload silver at Trieste as if it were London. Close the shop.",
		"reward": {"name": "The warehouses of Trieste", "text": "English cloth and boots for everyone. Both armies tire 8% more slowly.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"wind": 0.92}, "power": 1.02}},
	"passes": {"road": 1, "name": "Through the passes", "weeks": 5, "goal": {"towns": ["villach", "laibach"]}, "ask": "Hold Villach and Laibach.",
		"text": "There are forts in the passes, and men in the forts. I crossed worse mountains with worse shoes.",
		"reward": {"name": "Mountain guides", "text": "Guides lead the Army of Italy by the short paths. Its regiments march 6% faster.",
			"who": 1, "arms": [0, 1, 2, 3, 4], "boons": {"march": 1.06}, "power": 1.03}},
	"join": {"road": 1, "name": "The two armies meet", "weeks": 4, "goal": {"meet": true}, "ask": "Bring both armies within one road of each other, both on Austrian soil.",
		"text": "Two armies apart are two errands. Two armies together are a hammer.",
		"reward": {"name": "One Grande Armée", "text": "The staffs share a table. Each army learns every reform the other has drilled.",
			"fx": {"share": true, "will": 3}}},
	"raab": {"road": 1, "name": "A granddaughter of Marengo", "weeks": 4, "goal": {"towns": ["raab"]}, "ask": "Take Raab.",
		"text": "They gather again at Raab, behind the river, with half of Hungary. Do not let them finish.",
		"reward": {"name": "The Iron Crown", "text": "The Emperor hands out the Iron Crown. Foot in the Army of Italy hits 8% harder.",
			"who": 1, "arms": [0, 1], "boons": {"steel": 1.08}, "power": 1.05}},

	"blood": {"road": 2, "name": "Boys into soldiers", "weeks": 5, "goal": {"wins": 2}, "ask": "Win two battles.",
		"text": "You write that your men are boys. So was I. Show them a victory.",
		"reward": {"name": "The bulletin", "text": "Paris reads of you at breakfast. Each victory gives France 2 more will.",
			"state": {"glory": 2.0}}},
	"school": {"road": 2, "name": "A school of war", "weeks": 5, "goal": {"drilled": 1}, "ask": "Have both armies drill the same reform.",
		"text": "Everyone sends me plans. Send me two armies that drill alike.",
		"reward": {"name": "The model camp", "text": "Straw huts in straight rows. An army can drill two reforms in one week.",
			"state": {"drill": 1.0}}},
	"honors": {"road": 2, "name": "Names for the flags", "weeks": 5, "goal": {"honors": 5}, "ask": "Your regiments hold five battle honors between them.",
		"text": "There is still white silk on your flags. I dislike white silk.",
		"reward": {"name": "Into the Guard", "text": "Your most honored regiment joins the Guard. It hits 10% harder, and losses shake it 12% less.",
			"fx": {"guard": true}}},
	"mustaches": {"road": 2, "name": "Old mustaches", "weeks": 5, "goal": {"xp": 0.72}, "ask": "Bring one army to an average experience of 72.",
		"text": "I want an army that grumbles. Only veterans grumble well.",
		"reward": {"name": "The grumblers", "text": "Old soldiers take the young ones in hand. Recruits arrive much less raw.",
			"state": {"raw": 0.12}}},

	# --- Austria. The words of the Emperor Francis are invented. ---
	"au_munich": {"side": 1, "road": 0, "name": "Into Bavaria", "weeks": 4, "goal": {"towns": ["munich"]}, "ask": "Take Munich.",
		"text": "My cousin in Munich owes his crown to Bonaparte. Go and ask him if it still fits.",
		"reward": {"name": "The storehouses of Munich", "text": "Bavarian bread, beer and boots. Every corps tires 8% more slowly.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"wind": 0.92}, "power": 1.02}},
	"au_regensburg": {"side": 1, "road": 0, "name": "The stone bridge", "weeks": 4, "goal": {"towns": ["regensburg"]}, "ask": "Take Regensburg.",
		"text": "One bridge joins our two armies, and it stands at Regensburg. I would like it in one piece.",
		"reward": {"name": "The bridge train", "text": "Boats on wagons follow the army. Forced marches cost half as many men.",
			"state": {"straggle": 0.5}}},
	"au_augsburg": {"side": 1, "road": 0, "name": "The French powder", "weeks": 5, "goal": {"towns": ["augsburg"]}, "ask": "Take Augsburg.",
		"text": "They keep their powder at Augsburg. It would please me to pay for this war with French powder.",
		"reward": {"name": "French powder", "text": "Full wagons for every battery. Your guns fire 8% faster.",
			"who": -1, "arms": [4], "boons": {"load": 1.08}, "power": 1.05}},
	"au_ulm": {"side": 1, "road": 0, "name": "The ghost of Ulm", "weeks": 5, "goal": {"towns": ["ulm"]}, "ask": "Take Ulm.",
		"text": "In 1805 an army of mine laid down its arms at Ulm. I have not slept well since. You understand me.",
		"reward": {"name": "Ulm avenged", "text": "The men speak of it at every fire. Losses shake every corps 5% less, and France loses 6 will.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"nerve": 0.95}, "power": 1.04, "fx": {"foe_will": -6}}},

	"au_udine": {"side": 1, "road": 1, "name": "Down to the plain", "weeks": 3, "goal": {"towns": ["udine"]}, "ask": "Take Udine.",
		"text": "Eugène is a viceroy of 27 with a borrowed army. Come down from the passes before he counts it.",
		"reward": {"name": "The border scouts", "text": "Men from the military frontier lead the way. Light regiments shoot 8% better.",
			"who": -1, "arms": [1], "boons": {"aim": 1.08}, "power": 1.05}},
	"au_tyrol": {"side": 1, "road": 1, "name": "Faithful Tyrol", "weeks": 5, "goal": {"towns": ["innsbruck"]}, "ask": "Hold Innsbruck.",
		"text": "The Tyrol was ours for four centuries and Bavarian for four years. The innkeepers can tell the difference.",
		"reward": {"name": "The mountain paths", "text": "Tyrolean guides know every path. The foot marches 4% faster.",
			"who": -1, "arms": [0, 1], "boons": {"march": 1.04}, "power": 1.02}},
	"au_verona": {"side": 1, "road": 1, "name": "To the Adige", "weeks": 5, "goal": {"towns": ["verona"]}, "ask": "Take Verona.",
		"text": "Bonaparte made his name on the Adige. Take the river away from him, and some of the name will go with it.",
		"reward": {"name": "Lombard horses", "text": "Fresh horses for every squadron. Horse regiments tire 15% more slowly.",
			"who": -1, "arms": [2, 3], "boons": {"wind": 0.85}, "power": 1.04}},
	"au_milan": {"side": 1, "road": 1, "name": "The iron crown", "weeks": 5, "goal": {"towns": ["milan"]}, "ask": "Take Milan.",
		"text": "He crowned himself King of Italy in Milan with a crown that was not his. Please bring it home.",
		"reward": {"name": "The iron crown", "text": "The crown of the Lombards travels to Vienna. Austria gains 6 will, and France loses 8.",
			"fx": {"will": 6, "foe_will": -8}}},

	"au_stand": {"side": 1, "road": 2, "name": "He can be beaten", "weeks": 5, "goal": {"stood": true}, "ask": "Win a battle in which the French attack you.",
		"text": "They say nobody holds a field against him. Choose a good field and hold it.",
		"reward": {"name": "A legend cracks", "text": "All Vienna sings about it. Each victory gives Austria 2 more will.",
			"state": {"glory": 2.0}}},
	"au_school": {"side": 1, "road": 2, "name": "The new drill book", "weeks": 5, "goal": {"drilled": 1}, "ask": "Have two corps drill the same reform.",
		"text": "My brother has written another drill book. I am told it is very good. See that somebody reads it.",
		"reward": {"name": "Camps of instruction", "text": "The corps learn from each other. A corps can drill two reforms in one week.",
			"state": {"drill": 1.0}}},
	"au_full": {"side": 1, "road": 2, "name": "A people in arms", "weeks": 5, "goal": {"full": 0.85}, "ask": "Bring all five corps to 85 men in every 100.",
		"text": "Bakers, clerks and students have asked me for muskets. Fill the ranks with them.",
		"reward": {"name": "The Landwehr stands", "text": "The militia has learned its trade. Recruits arrive much less raw.",
			"state": {"raw": 0.12}}},
	"au_theresa": {"side": 1, "road": 2, "name": "The cross of Maria Theresa", "weeks": 5, "goal": {"honors": 6}, "ask": "Your regiments hold six battle honors between them.",
		"text": "My grandmother founded an order for brave officers. I would like to give some of it away.",
		"reward": {"name": "The grenadiers", "text": "Your most honored regiment becomes a regiment of grenadiers. It hits 10% harder, and losses shake it 12% less.",
			"fx": {"guard": true}}},

	# --- The Dutch Republic, 1747. The words are invented. ---
	"nl_door": {"war": "1747", "side": 1, "road": 0, "name": "The door of Zeeland", "weeks": 4, "goal": {"hold": ["sluis", "hulst"], "until": 4}, "ask": "Hold Sluis and Hulst for four weeks.",
		"text": "Zeeland looks across the water and counts French tents. While our flag flies at Sluis, Zeeland sleeps.",
		"reward": {"name": "The pilots of the Scheldt", "text": "Men who know every sandbank lead the columns. All regiments march 3% faster.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"march": 1.03}, "power": 1.01}},
	"nl_water": {"war": "1747", "side": 1, "road": 0, "name": "Our oldest ally", "weeks": 6, "goal": {"drowned": 2}, "ask": "Flood two of your towns.",
		"text": "In 1672 we lost every battle and kept the country. The water did it. Ask the water again.",
		"reward": {"name": "Coehoorn's pupils", "text": "The engineers bring their little mortars. Batteries fire 8% faster.",
			"who": -1, "arms": [4], "boons": {"load": 1.08}, "power": 1.05}},
	"nl_antwerp": {"war": "1747", "side": 1, "road": 0, "name": "The Scheldt stays shut", "weeks": 7, "goal": {"towns": ["antwerp"]}, "ask": "Take Antwerp.",
		"text": "No sea ship has traded at Antwerp for a hundred years, because we do not allow it. The French might.",
		"reward": {"name": "Amsterdam is grateful", "text": "The merchants pay 90,000 guilders. France loses 5 will.",
			"fx": {"gold": 90, "foe_will": -5}}},
	"nl_barrier": {"war": "1747", "side": 1, "road": 0, "name": "The Barrier", "weeks": 6, "goal": {"towns": ["namur"]}, "ask": "Take Namur.",
		"text": "By treaty our garrisons stood in Namur, so that the war would happen there and not here. I would like the war back where it belongs.",
		"reward": {"name": "The Barrier stands again", "text": "The Republic gains 8 will. Losses shake every regiment 4% less.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"nerve": 0.96}, "power": 1.03, "fx": {"will": 8}}},

	"nl_hire": {"war": "1747", "side": 1, "road": 1, "name": "Other people's sons", "weeks": 3, "goal": {"hired": 2}, "ask": "Have two hired regiments with your armies.",
		"text": "We have more money than men. In Kassel it is the other way round. Providence has arranged this.",
		"reward": {"name": "An open ledger", "text": "Frankfurt sees that you pay on the day. Your credit rises by 12.", "fx": {"credit": 12}}},
	"nl_credit": {"war": "1747", "side": 1, "road": 1, "name": "The word of a merchant", "weeks": 5, "goal": {"credit": 75}, "ask": "Bring your credit in Frankfurt to 75.",
		"text": "A soldier's honor is his courage. Ours is the payment on the first of the month.",
		"reward": {"name": "The Exchange smiles", "text": "Rich widows lend to the state. The purse gains 70,000 guilders.", "fx": {"gold": 70}}},
	"nl_liege": {"war": "1747", "side": 1, "road": 1, "name": "The gunsmiths of Liège", "weeks": 6, "goal": {"towns": ["liege"]}, "ask": "Take Liège.",
		"text": "Half the muskets in Europe are made in Liège. We have bought them for years. It would be cheaper to own the street.",
		"reward": {"name": "Liège muskets", "text": "New barrels, all of one bore. The foot loads 6% faster.",
			"who": -1, "arms": [0, 1], "boons": {"load": 1.06}, "power": 1.04}},
	"nl_chest": {"war": "1747", "side": 1, "road": 1, "name": "A full chest", "weeks": 6, "goal": {"gold": 250}, "ask": "Have 250,000 guilders in the purse.",
		"text": "Wars are won by the last guilder. Let it be ours.",
		"reward": {"name": "The last guilder", "text": "Paris hears the sum and sits down. France loses 10 will.", "fx": {"foe_will": -10}}},

	"nl_win": {"war": "1747", "side": 1, "road": 2, "name": "One good day", "weeks": 5, "goal": {"wins": 1}, "ask": "Win a battle.",
		"text": "The people have hung out orange ribbons. They would like a reason.",
		"reward": {"name": "Orange cockades", "text": "Every hat wears one. Losses shake the foot 4% less.",
			"who": -1, "arms": [0, 1], "boons": {"nerve": 0.96}, "power": 1.03}},
	"nl_prince": {"war": "1747", "side": 1, "road": 2, "name": "The Prince in the camp", "weeks": 6, "goal": {"tilt": 2}, "ask": "Bring the balance to 2 or more toward Orange.",
		"text": "His Highness wishes to see the army. He has a new coat, and he has read about war.",
		"reward": {"name": "He asked their names", "text": "Each victory gives the Republic 2 more will.", "state": {"glory": 2.0}}},
	"nl_school": {"war": "1747", "side": 1, "road": 2, "name": "Thirty years of dust", "weeks": 5, "goal": {"drilled": 1}, "ask": "Have two armies drill the same reform.",
		"text": "Our drill book was written under King William. He has been dead for forty-five years. So has the book.",
		"reward": {"name": "The new drill book", "text": "Everybody turns the same way at last. An army can drill two reforms in one week.", "state": {"drill": 1.0}}},
	"nl_guards": {"war": "1747", "side": 1, "road": 2, "name": "The Blue Guards", "weeks": 6, "goal": {"honors": 5}, "ask": "Your regiments hold five battle honors between them.",
		"text": "Once the Dutch Guards walked through any army in Europe. Show me a regiment that still could.",
		"reward": {"name": "Blue coats", "text": "Your most honored regiment joins the Guards. It hits 10% harder, and losses shake it 12% less.", "fx": {"guard": true}}},

	# --- Prussia, 1757. The words of the King are invented. ---
	"pr_passes": {"war": "1757", "side": 1, "road": 0, "name": "Four roads over the hills", "weeks": 4, "goal": {"towns": ["leitmeritz", "reichenberg"]}, "ask": "Hold Leitmeritz and Reichenberg.",
		"text": "They think that I shall sit in Saxony and be surrounded. I shall come over the hills by four roads at once, before they have found their tents.",
		"reward": {"name": "Königsegg's flour", "text": "The Austrian magazines feed your marches. Forced marches cost half as many men.",
			"state": {"straggle": 0.5}}},
	"pr_prague": {"war": "1757", "side": 1, "road": 0, "name": "Prague before June", "weeks": 5, "goal": {"towns": ["prague"]}, "ask": "Take Prague.",
		"text": "Break them under the walls, and Bohemia is ours by summer. I do not like sieges. They are dull, and one eats badly.",
		"reward": {"name": "The arsenal of Prague", "text": "Good Bohemian barrels and dry powder. Your batteries fire 10% faster.",
			"who": -1, "arms": [4], "boons": {"load": 1.10}, "power": 1.06}},
	"pr_kolin": {"war": "1757", "side": 1, "road": 0, "name": "The old fox on the hill", "weeks": 5, "goal": {"towns": ["kolin"]}, "ask": "Take Kolin.",
		"text": "Daun sits on a hill beside the Vienna road. He has been sitting there for a week. Someone must ask him to leave.",
		"reward": {"name": "The road to Vienna", "text": "Vienna packs its silver. The coalition loses 8 will.",
			"fx": {"foe_will": -8}}},
	"pr_daun": {"war": "1757", "side": 1, "road": 0, "name": "One more hill", "weeks": 6, "goal": {"towns": ["koniggratz"]}, "ask": "Take Königgrätz.",
		"text": "There is always one more hill, and Daun is always on it. Take this one, and there are no more before Moravia.",
		"reward": {"name": "Quarters in Bohemia", "text": "The enemy will pay for the winter. Regiments tire 10% more slowly, and Prussia gains 6 will.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"wind": 0.90}, "power": 1.03, "fx": {"will": 6}}},

	"pr_silesia": {"war": "1757", "side": 1, "road": 1, "name": "My Silesia", "weeks": 8, "goal": {"hold": ["schweidnitz", "breslau"], "until": 8}, "ask": "Hold Schweidnitz and Breslau until the eighth week.",
		"text": "I took Silesia because I was young and had an army and wished to see my name in the papers. Now I must keep it. That is the harder half.",
		"reward": {"name": "Silesian cloth", "text": "New coats and dry boots. Every regiment marches 3% faster.",
			"who": -1, "arms": [0, 1, 2, 3, 4], "boons": {"march": 1.03}, "power": 1.01}},
	"pr_erfurt": {"war": "1757", "side": 1, "road": 1, "name": "The western door", "weeks": 8, "goal": {"towns": ["erfurt"]}, "ask": "Take Erfurt.",
		"text": "The French will come by Erfurt, with their cooks and their hairdressers. Shut that door before the hairdressers get in.",
		"reward": {"name": "Seydlitz gets the horse", "text": "The youngest major general commands all the cavalry. Your horse hits 8% harder.",
			"who": -1, "arms": [2, 3], "boons": {"steel": 1.08}, "power": 1.06}},
	"pr_janus": {"war": "1757", "side": 1, "road": 1, "name": "The battle in the west", "weeks": 8, "goal": {"beat": ["fo", "re"]}, "ask": "Beat the French or the army of the Empire.",
		"text": "They are two to one. They are also Soubise. I should like to see how it comes out.",
		"reward": {"name": "All Germany laughs", "text": "They sing about it even in Frankfurt. The coalition loses 9 will, and its courts quarrel.",
			"fx": {"foe_will": -9, "accord": -2.0}}},
	"pr_three": {"war": "1757", "side": 1, "road": 1, "name": "Three capitals", "weeks": 8, "goal": {"hold": ["berlin", "dresden", "breslau"], "until": 24}, "ask": "Hold Berlin, Dresden and Breslau until the twenty-fourth week.",
		"text": "They have divided my lands between them on paper. It is excellent paper. Let us see that it stays there.",
		"reward": {"name": "The fox in the middle", "text": "Prussia gains 10 will.", "fx": {"will": 10}}},

	"pr_wins": {"war": "1757", "side": 1, "road": 2, "name": "Short and lively", "weeks": 5, "goal": {"wins": 2}, "ask": "Win two battles.",
		"text": "Our wars must be short and lively. We are not rich enough for the other kind.",
		"reward": {"name": "Hats in the air", "text": "Berlin lights its windows. Each victory gives Prussia 2 more will.", "state": {"glory": 2.0}}},
	"pr_drill": {"war": "1757", "side": 1, "road": 2, "name": "The pillars of the army", "weeks": 7, "goal": {"tilt": 4}, "ask": "Bring Drill back to 4.",
		"text": "Good infantry takes three years to make and three hours to spend. Make me some more.",
		"reward": {"name": "Potsdam on the march", "text": "Every camp has its drill yard. An army can drill two reforms in one week.", "state": {"drill": 1.0}}},
	"pr_school": {"war": "1757", "side": 1, "road": 2, "name": "One clock for all", "weeks": 6, "goal": {"drilled": 1}, "ask": "Have two armies drill the same reform.",
		"text": "Schwerin has his way of doing things, and Moritz has his father's. I have a watch.",
		"reward": {"name": "Old sergeants", "text": "Invalids from Potsdam teach the new men. Recruits arrive much less raw.", "state": {"raw": 0.12}}},
	"pr_guards": {"war": "1757", "side": 1, "road": 2, "name": "First battalion", "weeks": 7, "goal": {"honors": 7}, "ask": "Your regiments hold seven battle honors between them.",
		"text": "My father collected tall soldiers. I collect good ones. Show me the best regiment you have.",
		"reward": {"name": "Silver lace", "text": "Your most honored regiment joins the Guards. It hits 10% harder, and losses shake it 12% less.", "fx": {"guard": true}}},
}


static func on(road: int, side := 0) -> Array:
	return LIST.keys().filter(func(id): return Wars.fits(LIST[id]) and LIST[id].road == road and LIST[id].get("side", 0) == side)


## Whether the war on the table has orders for the player.
static func any(c: Campaign) -> bool:
	return c.lead == "" and LIST.values().any(func(o): return Wars.fits(o))


## The order now open on a road, or "" once the road is done.
static func open_on(c: Campaign, road: int) -> String:
	if c.lead != "":
		return ""
	for id in on(road, c.player):
		if not id in c.deeds and not id in c.refused:
			return id
	return ""


## True if the goal is met now.
static func met(c: Campaign, id: String) -> bool:
	var g: Dictionary = LIST[id].goal
	var mine := c.own_armies(c.player)
	if g.has("towns"):
		return g.towns.all(func(t): return c.owner[t] == c.player)
	if g.has("hold"):
		return c.week >= g.until and g.hold.all(func(t): return c.owner[t] == c.player)
	if g.has("wins_with"):
		return c.owner[g.wins_with] == 0 and mine.any(func(a): return a.fight.get("won", false) and a.fight.week >= c.week - 1 and a.fight.get("holding", false))
	if g.has("beat"):
		return mine.any(func(a): return a.fight.get("won", false) and a.fight.get("foe", "") in g.beat)
	if g.has("stood"):
		return mine.any(func(a): return a.fight.get("won", false) and a.fight.get("stood", false))
	if g.has("meet"):
		return mine.all(func(a): return a.at != "" and Campaign.TOWNS[a.at].side == 1) and Campaign.distance(mine[0].at, mine[1].at) <= 1
	return progress(c, id)[0] >= progress(c, id)[1]


## How far a counted goal has come: [now, needed].
static func progress(c: Campaign, id: String) -> Array:
	var g: Dictionary = LIST[id].goal
	var mine := c.own_armies(c.player)
	if g.has("towns"):
		return [g.towns.filter(func(t): return c.owner[t] == c.player).size(), g.towns.size()]
	if g.has("wins"):
		return [mine.reduce(func(n, a): return n + a.wins, 0), g.wins]
	if g.has("drowned"):
		return [c.drowned.size(), g.drowned]
	if g.has("hired"):
		return [c.purse.get("hired", []).filter(func(h): return h.here).size(), g.hired]
	if g.has("credit"):
		return [int(c.purse.get("credit", 0)), g.credit]
	if g.has("gold"):
		return [c.purse.get("gold", 0), g.gold]
	if g.has("tilt"):
		return [int(Temper.level(c, c.player)), g.tilt]
	if g.has("drilled"):
		return [Reforms.LIST.keys().filter(func(r): return mine.filter(func(a): return r in a.reforms).size() > 1).size(), g.drilled]
	if g.has("honors"):
		return [mine.reduce(func(n, a): return n + a.regiments.reduce(func(k, r): return k + r.honors.size(), 0), 0), g.honors]
	if g.has("full"):
		return [mine.filter(func(a): return a.at != "" and a.strength() >= g.full).size(), mine.size()]
	if g.has("xp"):
		var top := 0.0
		for a in mine:
			top = maxf(top, a.regiments.reduce(func(n, r): return n + r.xp * r.men, 0.0) / maxf(1.0, a.men()))
		return [int(top * 100), int(g.xp * 100)]
	return [int(met(c, id)), 1]


## Weeks for a promise. "how" is 0 for the Emperor's date and 1 for sooner.
static func weeks(id: String, how: int) -> int:
	return LIST[id].weeks if how == 0 else ceili(LIST[id].weeks * 0.5)


## Boons and power that finished orders give to one arm of one army.
static func boons(deeds: Array, army: int, arm: int) -> Dictionary:
	var out := {}
	for id in deeds:
		if _touches(id, army, arm):
			out = Leaders.join(out, LIST[id].reward.boons)
	return out


static func power(deeds: Array, army: int, arm: int) -> float:
	var p := 1.0
	for id in deeds:
		if _touches(id, army, arm):
			p *= LIST[id].reward.power
	return p


static func _touches(id: String, army: int, arm: int) -> bool:
	var r: Dictionary = LIST[id].reward
	return r.has("boons") and r.who in [-1, army] and arm in r.arms


## What finished orders do to the whole state: the sum of a key.
static func state(deeds: Array, key: String) -> float:
	return deeds.reduce(func(x, id): return x + LIST[id].reward.get("state", {}).get(key, 0.0), 0.0)
