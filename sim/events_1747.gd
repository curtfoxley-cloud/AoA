class_name Events1747
extends RefCounted
## Events of the war of 1747. The format and the effects are those of CampaignEvents. The player leads side 1.
## docs/dutch_war.md says which rest on the record and which are invented.

const LIST := {
	"orange": {"war": "1747", "side": 1, "title": "Orange banners", "chance": 0.95, "hot": true,
		"text": "The French stand in Dutch Flanders, and the crowd has lost patience with the regents. In Zeeland people wear orange and break windows. They want the Prince of Orange as stadtholder, now.",
		"choices": [["Proclaim him", "The Republic gains 10 will. The rich towns pay 40,000 guilders less.", {"will": 10, "gold": -40}],
			["Let the regents bargain first", "The purse gains 50,000 guilders. The crowd takes it badly.", {"gold": 50, "will": -4}]]},
	"flood": {"war": "1747", "side": 1, "title": "Open the sluices", "chance": 0.5,
		"text": "An engineer spreads a map on your table. Three sluices, he says, and the land before Bergen op Zoom is a lake. The farmers wait outside with their hats in their hands.",
		"choices": [["Open them", "No wagons and no supplies pass Antwerp for three weeks. The Republic loses 3 will.", {"cut": ["antwerp", 3], "will": -3}],
			["Spare the farms", "The farmers bring bread, and their sons.", {"own_recruits": 80}]]},
	"landgrave": {"war": "1747", "side": 1, "title": "A letter from Kassel", "chance": 0.7,
		"text": "The landgrave writes about his dead. He is sorry for every one of them, and he has added them up. If you pay now, he says, the next ones will be cheaper.",
		"choices": [["Pay 30,000 guilders", "Each hired regiment gets new men and learns that you pay.", {"gold": -30, "hessians": 90}],
			["Ask him to wait", "The hired regiments hear of it.", {"hessians": -40}]]},
	"twice_sold": {"war": "1747", "side": 1, "title": "Sold twice", "chance": 0.5,
		"text": "A Hessian officer tells a story at dinner. In 1744 the landgrave rented 6,000 men to Britain and 6,000 to Bavaria, in the same war, on both sides. A secret clause kept them from shooting at each other. The table goes quiet.",
		"choices": [["Laugh, and pour him wine", "It is a true story. Your Hessians feel at home.", {"hessians": 40}],
			["Write a stricter contract", "The lawyers cost 15,000 guilders. The bankers approve.", {"gold": -15, "credit": 10}]]},
	"bankers": {"war": "1747", "side": 1, "title": "Dinner in Frankfurt", "chance": 0.55,
		"text": "Your envoy sits between two bankers. One asks about Maastricht. The other asks about the price of herring. The envoy thinks that both questions are the same question.",
		"choices": [["Tell them the truth", "Good news lifts your credit, and bad news hurts it.", {"truth": 14}],
			["Send them a ship of herring", "It costs 12,000 guilders. Your credit rises.", {"gold": -12, "credit": 10}]]},
	"convoy": {"war": "1747", "side": 1, "title": "The silver fleet is late", "chance": 0.45,
		"text": "The ships from Batavia should have passed Texel ten days ago. The exchange in Amsterdam has gone pale.",
		"choices": [["Borrow against the cargo", "The purse gains 60,000 guilders now. In four weeks it loses 75,000.", {"gold": 60, "later": [4, {"gold": -75}]}],
			["Wait for the ships", "In three weeks they come in, or they do not.", {"later": [3, {"odds": [0.7, {"gold": 45}, {"will": -3}]}]}]]},
	"cumberland": {"war": "1747", "side": 1, "title": "Who commands?", "chance": 0.6,
		"text": "Cumberland says that a king's son gives the orders. Waldeck says that this is Dutch soil. Batthyány says nothing, and writes it down for Vienna.",
		"choices": [["Cumberland commands", "The British fight better. The Dutch do not.", {"british": 0.04, "will": -2}],
			["Each commands his own", "The Republic gains 3 will. Nobody else gains anything.", {"will": 3}]]},
	"farms": {"war": "1747", "side": 1, "title": "Empty wagons", "chance": 0.9, "hot": true, "names": "army",
		"text": "The %s has no bread. There are farms on the road, and they are Dutch farms.",
		"choices": [["Take what we need", "The army eats for two weeks. The Republic loses 4 will.", {"food": 2, "will": -4}],
			["Buy it", "It costs 25,000 guilders. The army eats for two weeks.", {"gold": -25, "food": 2}],
			["Go hungry", "The men tighten their belts.", {}]]},
	"fever": {"war": "1747", "side": 1, "title": "Zeeland fever", "chance": 0.5, "names": "army",
		"text": "The air stands still over the ditches. In the %s one man in ten shakes with fever. The doctors blame the fog. The men blame the doctors.",
		"choices": [["Move the camp to higher ground", "The army rests this week and loses few men.", {"rest": 1, "thin": 0.02}],
			["Stay where we are", "The army loses 7 men in 100.", {"thin": 0.07}]]},
	"cross": {"war": "1747", "side": 1, "title": "A gold medal", "chance": 0.8, "hot": true, "names": "regiment",
		"text": "Everyone who stood near the %s says the same thing. The States General have a gold medal in a drawer, and no plan for it.",
		"choices": [["Give it to the regiment", "It fights a little harder from now on.", {"reg": {"marks": {"steel": 1.06, "nerve": 0.96}}}],
			["Give it to the general", "He writes home about it. The Republic gains 2 will.", {"will": 2}]]},
	"russians": {"war": "1747", "side": 1, "title": "Thirty thousand Russians", "chance": 0.7,
		"text": "The Empress in Petersburg has an army to rent. It is large, it is far away, and it would have to walk. The British will pay half.",
		"choices": [["Sign the treaty", "It costs 80,000 guilders. France loses 12 will when it hears of it.", {"gold": -80, "foe_will": -12}],
			["We have Hessians", "The money stays here.", {}]]},
	"spies": {"war": "1747", "side": 1, "title": "The actress", "chance": 0.45,
		"text": "Marshal Saxe takes a troupe of actors on campaign. One of the ladies writes to her sister in Liège. The sister offers you the letters.",
		"choices": [["Buy the letters", "They cost 20,000 guilders. The French lose a chance to surprise you, and 4 will.", {"gold": -20, "foe_will": -4}],
			["Read only good plays", "The purse stays shut.", {}]]},
	"peace_talks": {"war": "1747", "side": 1, "title": "A quiet word from Versailles", "chance": 0.9, "hot": true,
		"text": "King Louis says that he makes war as a king and will make peace as one, not as a merchant. His minister adds that the king is tired of paying for it.",
		"choices": [["Accept the peace", "The war ends now, and you have won it.", {"peace": true}],
			["Ask for more", "The Republic gains 4 will.", {"will": 4}]]},
}


static func can(c: Campaign, id: String) -> int:
	var lead := c.armies.find(c.own_armies(1)[0])
	match id:
		"orange":
			return lead if c.week >= 1 else -1
		"flood":
			return lead if c.owner.antwerp == 0 and c.owner.bergen == 1 and c.week >= 2 else -1
		"landgrave", "twice_sold":
			return lead if c.purse.hired.any(func(h): return h.here) and c.week >= (4 if id == "landgrave" else 2) else -1
		"bankers":
			return lead if c.week >= 3 else -1
		"convoy":
			return lead if c.week >= 5 else -1
		"cumberland":
			return lead if c.week >= 2 else -1
		"farms":
			return _first(c, func(a): return a.hungry > 0)
		"fever":
			return _first(c, func(a): return a.at in ["sluis", "hulst", "middelburg", "bergen"]) if c.week >= 8 else -1
		"cross":
			return _first(c, func(a): return CampaignEvents._fresh(c, a, true) and CampaignEvents._regiment(a, "cross") != "")
		"russians":
			return lead if c.week >= 12 else -1
		"spies":
			return lead if c.week >= 4 else -1
		"peace_talks":
			return lead if c.will[0] <= 30.0 and c.will[0] > 0.0 else -1
	return -1


static func _first(c: Campaign, fits: Callable) -> int:
	for i in c.armies.size():
		if c.armies[i].side == 1 and c.armies[i].at != "" and fits.call(c.armies[i]):
			return i
	return -1


## Effects that only this war knows. Returns what to tell the player.
static func apply(c: Campaign, key: String, v: Variant) -> String:
	match key:
		"hessians":
			var any := false
			for h in c.purse.hired:
				var r := Purse.regiment(c, h)
				if not r.is_empty():
					any = true
					r.men = clampi(r.men + int(v), 1, r.full)
			return "" if not any else ("The Hessian ranks fill up." if v > 0 else "Some Hessians slip away at night.")
		"british":
			for a in c.own_armies(1):
				if a.state == "gb":
					for r in a.regiments:
						r.xp = minf(0.97, r.xp + v)
			return "The British army is pleased."
		"truth":
			var good: bool = c.will[1] >= c.will[0]
			c.purse.credit = clampf(c.purse.credit + (v if good else -v), 0.0, 100.0)
			return "The news is good. Your credit rises." if good else "The news is bad. Your credit falls."
	return ""
