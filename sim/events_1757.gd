class_name Events1757
extends RefCounted
## Events of the war of 1757. The format and the effects are those of CampaignEvents. The player leads side 1, Prussia.
## docs/prussia.md says which rest on the record and which are invented.

const LIST := {
	"pr_saxons": {"war": "1757", "side": 1, "title": "Ten Saxon regiments", "chance": 0.9,
		"text": "Last autumn the whole Saxon army gave itself up at Pirna. The King put it into Prussian coats and told it to cheer. Now the sentries report that whole companies walk home at night, with their sergeants in front.",
		"choices": [
			["Break them up among our own", "Each army gets 120 men. Drill falls, because they do not want to learn it.", {"own_recruits": 120, "temper": -0.5}],
			["Let them go", "Prussia gains 3 will. Nobody is sorry.", {"will": 3}]]},
	"pr_mother": {"war": "1757", "side": 1, "title": "A letter from Berlin", "chance": 0.8,
		"text": "The King's mother is dead. He has shut himself in his room for two days. His reader hears him through the door. He is weeping, and then he is writing verses in French.",
		"choices": [
			["Leave him in peace", "The King's army stays where it is this week. Drill rises a little, because nobody disturbs the sergeants.", {"king": "rest", "temper": 0.4}],
			["Bring him the dispatches", "He comes out and works. Prussia loses 3 will.", {"will": -3, "xp": 0.01}]]},
	"pr_subsidy": {"war": "1757", "side": 1, "title": "Mr. Pitt's money", "chance": 0.7,
		"text": "London has a new minister. He wants to win America, and he thinks that the best place to do it is Germany. He offers money. He would like to be thanked for it.",
		"choices": [
			["Take it for recruits", "Each army gets 160 men.", {"own_recruits": 160}],
			["Ask for a fleet in the Baltic", "The Swedes and Russians think again, or they do not.", {"odds": [0.4, {"foe_will": -9}, {"will": -2}]}]]},
	"pr_russians": {"war": "1757", "side": 1, "title": "The Russians are in East Prussia", "chance": 0.95,
		"text": "Eighty thousand Russians have crossed the border far away in the east. Old Lehwaldt has fewer than thirty thousand men. He asks whether he should fight, or only look as if he would.",
		"choices": [
			["Fight them", "He may stop them or lose his army. You will hear in two weeks.", {"later": [2, {"odds": [0.45, {"will": 5, "foe_will": -6}, {"will": -7}]}]}],
			["Send him help from here", "Each army gives up 120 men. The east holds.", {"own_recruits": -120, "foe_will": -2}],
			["Give up the province", "Prussia loses 6 will. The Russians have no bread, and will go home by themselves.", {"will": -6}]]},
	"pr_swedes": {"war": "1757", "side": 1, "title": "The Swedes are coming", "chance": 0.7,
		"text": "Sweden has landed 17,000 men in Pomerania. They have no tents, no bread wagons and no maps. The mayor of Anklam asks politely whether he should surrender.",
		"choices": [
			["Send the militia of Stettin", "They are old, and they are enough. The armies get 60 recruits fewer.", {"own_recruits": -60, "will": 2}],
			["Ignore them", "Prussia loses 3 will.", {"will": -3}]]},
	"pr_hadik": {"war": "1757", "side": 1, "title": "Hussars at the gates of Berlin", "chance": 1.0, "hot": true,
		"text": "General Hadik has ridden round everyone with a few thousand hussars and Croats. He stands in the suburbs of Berlin. He asks for 200,000 thalers and two dozen pairs of ladies' gloves, stamped with the arms of the city.",
		"choices": [
			["Pay him, and count the gloves", "Prussia loses 5 will. He is gone by morning.", {"will": -5}],
			["Send Moritz after him", "One army marches all night and is tired. It may even catch him.", {"tired": 2, "odds": [0.35, {"foe_will": -7}, {"will": -4}]}]]},
	"pr_gotha": {"war": "1757", "side": 1, "title": "Dinner at Gotha", "chance": 0.8,
		"text": "The French generals sit down to dinner in the castle at Gotha. Seydlitz stands outside with 1,500 horsemen. He could draw them up in one thin line on the hill, so that they look like an army.",
		"choices": [
			["Do it", "The French leave the soup, the cooks and the wigs. Or somebody counts your horsemen.", {"odds": [0.75, {"foe_will": -7, "will": 3}, {"will": -3}]}],
			["Too risky", "The French have dessert.", {}]]},
	"pr_voltaire": {"war": "1757", "side": 1, "title": "Voltaire writes", "chance": 0.55,
		"text": "Voltaire and the King have not spoken kindly for four years. Now Voltaire writes that a philosopher should bear defeat and make peace. The King reads it aloud in a very good imitation of Voltaire.",
		"choices": [
			["Answer in verse", "It takes the whole night. Prussia gains 4 will when the verses get about.", {"will": 4, "temper": -0.3}],
			["Answer with a victory", "The next victory has to be soon.", {"later": [3, {"king_word": 6}]}]]},
	"pr_cane": {"war": "1757", "side": 1, "title": "Thirty strokes", "chance": 0.6, "names": "army",
		"text": "In %s three men have run and have been caught. The book says thirty strokes for each. The chaplain has a different book.",
		"choices": [
			["Go by the book", "Drill rises. The army loses a few men in the night.", {"temper": 0.6, "thin": 0.015}],
			["Go by the chaplain's", "The men remember it. They fight better, and the line is less straight.", {"xp": 0.02, "temper": -0.4}]]},
	"pr_farms": {"war": "1757", "side": 1, "title": "Empty wagons", "chance": 0.9, "hot": true, "names": "army",
		"text": "%s has no bread. The Croats have burned the wagons, and they sat down to watch.",
		"choices": [
			["Take it from the villages", "The army eats for two weeks. The villages will tell the Croats everything.", {"food": 2, "foe_will": 2}],
			["Eat the horses that fell", "The army eats for one week. Prussia loses 2 will.", {"food": 1, "will": -2}]]},
	"pr_cross": {"war": "1757", "side": 1, "title": "A blue ribbon", "chance": 0.8, "hot": true, "names": "regiment",
		"text": "The King has asked for the colonel of the %s. He has the Pour le Mérite in his pocket, among the snuff.",
		"choices": [
			["Give it to the colonel", "The regiment fights a little harder from now on.", {"reg": {"marks": {"steel": 1.06, "nerve": 0.96}}}],
			["Give money to the men", "Each man gets a thaler. The army grows by a few men who had been lost.", {"gain": 0.04}]]},
	"pr_hats": {"war": "1757", "side": 1, "title": "Without lace", "chance": 0.9, "hot": true, "names": "army",
		"text": "One regiment of %s ran today. The King wants to cut the lace from its hats and take away its swords, as he has read that the Romans did.",
		"choices": [
			["Cut the lace", "The army burns to win it back. Drill rises.", {"temper": 0.8, "will": -1}],
			["Talk to them instead", "He calls them his children, and some of them weep. Prussia gains 3 will.", {"will": 3}]]},
	"pr_quarrel": {"war": "1757", "side": 1, "title": "The King's brother", "chance": 0.7,
		"text": "Prince August Wilhelm led a column back over the mountains, and lost its wagons, its pontoons and a town. The King will not speak to him. He has told the other generals that they all deserve to lose their heads.",
		"choices": [
			["Send the Prince home", "Every general is careful now. The armies lose heart.", {"will": -3, "temper": 0.6}],
			["Embrace him in front of the staff", "It costs the King a great deal. Prussia gains 4 will.", {"will": 4, "temper": -0.4}]]},
	"pr_pompadour": {"war": "1757", "side": 1, "title": "An offer for a lady", "chance": 0.55,
		"text": "They say that Madame de Pompadour rules France. An agent believes that half a million thalers would end the French war, or at least make it late.",
		"choices": [
			["Try it", "Each army gives up 80 recruits to pay for it. The coalition may quarrel.", {"own_recruits": -80, "odds": [0.4, {"accord": -2.0}, {"accord": 0.5}]}],
			["Call her a name instead", "The King has several ready. The whole court laughs, and so, in time, does she.", {"will": 2, "accord": 0.5}]]},
	"pr_envoys": {"war": "1757", "side": 1, "title": "Whose plan?", "chance": 0.6,
		"text": "You have a copy of the allied plan. In fact you have four, one from each court. They do not agree on the month.",
		"choices": [
			["Send each court the plan of the next", "The coalition quarrels.", {"accord": -1.5}],
			["Keep them and wait", "You know where they will be. Prussia gains 3 will.", {"will": 3}]]},
	"pr_beer": {"war": "1757", "side": 1, "title": "Coffee is for officers", "chance": 0.5, "names": "army",
		"text": "The King holds that his soldiers were raised on beer soup. In %s they have found forty sacks of coffee in a cellar.",
		"choices": [
			["Let them drink it", "The army is wide awake.", {"xp": 0.015}],
			["Sell it and buy beer", "Order is restored. So is the singing.", {"temper": 0.4}]]},
	"peace_talks": {"war": "1757", "side": 1, "title": "A quiet word from Vienna", "chance": 0.9, "hot": true,
		"text": "A Saxon gentleman has asked for a passport. In his other coat he has a letter from Count Kaunitz. The Empress will not say the word Silesia. She might not say it for a long time.",
		"choices": [
			["Accept the peace", "The war ends now, and you have won it.", {"peace": true}],
			["Ask for more", "Prussia gains 4 will.", {"will": 4}]]},
}


static func can(c: Campaign, id: String) -> int:
	var lead := c.king if c.king >= 0 and c.armies[c.king].at != "" else _first(c, func(_a): return true)
	if lead < 0:
		return -1
	match id:
		"pr_saxons":
			return lead if c.week >= 1 and c.owner.dresden == 1 else -1
		"pr_mother":
			return lead if c.week >= 10 and c.week <= 14 else -1
		"pr_subsidy":
			return lead if c.week >= 11 else -1
		"pr_russians":
			return lead if c.week >= 13 else -1
		"pr_swedes":
			return lead if c.week >= 20 else -1
		"pr_hadik":
			return lead if c.week >= 24 and c.owner.berlin == 1 and c.army_at("berlin") == null else -1
		"pr_gotha":
			return lead if c.week >= 18 and c.army_at("erfurt") == null and c.armies.any(func(a): return a.state == "fo" and a.at != "") else -1
		"pr_voltaire":
			return lead if c.will[1] < 75.0 else -1
		"pr_cane":
			return _first(c, func(a): return a.steps == 0) if c.week >= 2 else -1
		"pr_farms":
			return _first(c, func(a): return a.hungry > 0)
		"pr_cross":
			return _first(c, func(a): return CampaignEvents._fresh(c, a, true) and CampaignEvents._regiment(a, "cross") != "")
		"pr_hats":
			return _first(c, func(a): return CampaignEvents._fresh(c, a, false))
		"pr_quarrel":
			return lead if c.week >= 6 and c.armies.any(func(a): return a.side == 1 and a.fight.get("week", -9) >= c.week - 3 and not a.fight.won) else -1
		"pr_pompadour":
			return lead if c.week >= 9 else -1
		"pr_envoys":
			return lead if c.week >= 4 else -1
		"pr_beer":
			return _first(c, func(a): return a.steps == 0) if c.week >= 3 else -1
		"peace_talks":
			return lead if c.will[0] <= 30.0 and c.will[0] > 0.0 else -1
	return -1


static func _first(c: Campaign, fits: Callable) -> int:
	for i in c.armies.size():
		if c.leads(c.armies[i]) and c.armies[i].at != "" and fits.call(c.armies[i]):
			return i
	return -1


## Effects that only this war knows. Returns what to tell the player.
static func apply(c: Campaign, key: String, v: Variant) -> String:
	match key:
		"accord":
			Temper.tilt(c, 0, v)
			return "The coalition %s." % ("grows closer" if v > 0 else "quarrels")
		"king":
			if c.king >= 0 and c.armies[c.king].at != "":
				c.armies[c.king].steps = 2
				return "%s stays where it is this week." % c.armies[c.king].who()
		"king_word":
			var won := c.own_armies(1).any(func(a): return a.fight.get("won", false) and a.fight.week >= c.week - 3)
			c.shift_will(1, v if won else -4.0)
			return "Voltaire congratulates the King." if won else "No victory came. Voltaire is polite about it."
	return ""
