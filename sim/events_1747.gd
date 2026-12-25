class_name Events1747
extends RefCounted
## Events of the war of 1747. The format and the effects are those of CampaignEvents. The player leads side 1.
## docs/dutch_war.md says which rest on the record and which are invented.

const LIST := {
	"orange": {"war": "1747", "side": 1, "title": "Orange banners", "chance": 0.95, "hot": true,
		"text": "The French stand in Dutch Flanders, and the crowd has lost patience with the regents. In Zeeland people wear orange and break windows. They want the Prince of Orange as stadtholder, now.",
		"choices": [["Proclaim him", "The Republic gains 10 will. The rich towns pay 40,000 guilders less.", {"will": 10, "gold": -40, "temper": 2.0}],
			["Let the regents bargain first", "The purse gains 50,000 guilders. The crowd takes it badly.", {"gold": 50, "will": -4, "temper": -1.5}]]},
	"flood": {"war": "1747", "side": 1, "title": "Open the sluices", "chance": 0.5,
		"text": "An engineer spreads a map on your table. Three sluices, he says, and the land before Bergen op Zoom is a lake. The farmers wait outside with their hats in their hands.",
		"choices": [["Open them", "No wagons and no supplies pass Antwerp for three weeks. The Republic loses 3 will.", {"cut": ["antwerp", 3], "will": -3}],
			["Spare the farms", "The farmers bring bread, and their sons.", {"own_recruits": 80}]]},
	"landgrave": {"war": "1747", "side": 1, "title": "A letter from Kassel", "chance": 0.7,
		"text": "The regent writes about his dead. He is sorry for every one of them, and he has added them up. If you pay now, he says, the next ones will be cheaper.",
		"choices": [["Pay 30,000 guilders", "Each hired regiment gets new men and learns that you pay.", {"gold": -30, "hessians": 90}],
			["Ask him to wait", "The hired regiments hear of it.", {"hessians": -40}]]},
	"twice_sold": {"war": "1747", "side": 1, "title": "Sold twice", "chance": 0.5,
		"text": "A Hessian officer tells a story at dinner. In 1744 the regent rented 6,000 men to Britain and 6,000 to Bavaria, in the same war, on both sides. A secret clause kept them from shooting at each other. The table goes quiet.",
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
	"tax_farm": {"war": "1747", "side": 1, "title": "The tax farmer's windows", "chance": 0.7,
		"text": "The city sells the right to collect the tax on butter. The man who bought it wears silk. Last night the crowd threw his silk, his mirrors and his piano into the canal.",
		"choices": [["End the tax farms", "The purse loses 35,000 guilders. The Republic gains 5 will.", {"gold": -35, "will": 5, "temper": 1.5}],
			["Send the city guard", "Order returns, and so does the tax: 25,000 guilders.", {"gold": 25, "will": -4, "temper": -1.5}]]},
	"bentinck": {"war": "1747", "side": 1, "title": "Bentinck's list", "chance": 0.6,
		"text": "Willem Bentinck speaks for the Prince. He has written down the names of the regents who should go home. It is a long list, and his handwriting is very clear.",
		"choices": [["Sign it", "The Prince gets his men into every town hall. The bankers do not like surprises.", {"temper": 2.0, "credit": -8}],
			["Lose it in a drawer", "The regents remember who was kind.", {"temper": -1.0, "credit": 6}]]},
	"nephew": {"war": "1747", "side": 1, "title": "A favor for the Company", "chance": 0.55,
		"text": "A director of the East India Company has a nephew. The nephew would like a regiment. He has never seen one, but he has a horse.",
		"choices": [["Give him one", "The Company lends you 35,000 guilders and forgets to ask for them. One army learns the price.", {"gold": 35, "xp": -0.02, "temper": -1.0}],
			["Give it to a sergeant's son", "The ranks hear of it.", {"xp": 0.02, "temper": 1.0}]]},
	"sluice_night": {"war": "1747", "side": 1, "title": "Someone has closed the sluice", "chance": 0.8, "hot": true,
		"text": "The water has stopped rising. At the sluice the guard finds forty farmers, one lantern and no guilt. Their cows stand on the roof of the church.",
		"choices": [["Pay for the cows", "It costs 20,000 guilders. The water stays.", {"gold": -20}],
			["Put soldiers on the dike", "The water stays. The Republic loses 4 will.", {"will": -4}],
			["Let the land dry", "Every flooded road opens again. The Republic gains 3 will.", {"drain": true, "will": 3}]]},
	# For the regent of Hesse-Kassel. See Landgrave.
	"hk_sold": {"war": "1747", "side": 1, "lead": "hk", "title": "Found out", "chance": 0.0,
		"text": "The envoy from London does not sit down. A Hessian button has been picked up in Marshal Saxe's camp. He puts it on your desk, and waits.",
		"choices": [["It is a common button", "London may believe you, and pay again at once. If it does not, it stops its subsidy for four weeks more.", {"odds": [0.4, {"kassel": {"subsidy": 0}}, {"kassel": {"subsidy": 4, "trust": {"gb": -10}}}]}],
			["Bring them home and say sorry", "Every regiment in French pay comes back. It costs 30,000 thalers. London and The Hague trust you more.", {"gold": -30, "kassel": {"home": "fo", "trust": {"gb": 15, "nl": 10, "fo": -30}}}],
			["Business is business", "Versailles trusts you more. The people at home are ashamed.", {"will": -4, "kassel": {"trust": {"fo": 15}}}]]},
	"hk_widows": {"war": "1747", "side": 1, "lead": "hk", "title": "Women at the gate", "chance": 0.8, "hot": true,
		"text": "Forty women stand at the palace gate in Kassel. They do not shout. Each holds a letter from a regimental clerk, and all the letters use the same words.",
		"choices": [["Pay each of them a pension", "It costs 25,000 thalers. The people do not forget it.", {"gold": -25, "will": 9}],
			["Write a better letter", "It costs nothing. The people do not forget it.", {"will": -5}]]},
	"hk_harvest": {"war": "1747", "side": 1, "lead": "hk", "title": "Nobody to cut the rye", "chance": 0.8,
		"text": "The rye stands ripe in Hesse, and the men who should cut it stand in Brabant. The bailiffs send you samples of the grain. It is excellent, and it is falling to the ground.",
		"choices": [["Send men home for a month", "The corps loses 8 men in 100. The people gain heart.", {"thin": 0.08, "will": 9}],
			["Let the women cut it", "They do. They also talk while they work.", {"will": -5}],
			["Hire hands from Hanover", "It costs 25,000 thalers.", {"gold": -25, "will": 2}]]},
	"hk_painting": {"war": "1747", "side": 1, "lead": "hk", "title": "A Rembrandt for sale", "chance": 0.7,
		"text": "A dealer in Amsterdam has a Rembrandt. He says that war is the best time to buy. You love pictures, and you have a regiment's pay in the drawer.",
		"choices": [["Buy it", "It costs 40,000 thalers. At the end of the war it is worth 65,000. The people at home cannot eat it.", {"gold": -40, "will": -3, "kassel": {"art": 65}}],
			["Look at it for one hour, and go home", "The dealer keeps the picture. You keep the money.", {}]]},
	"hk_versailles": {"war": "1747", "side": 1, "lead": "hk", "title": "A visitor without a name", "chance": 0.75,
		"text": "A gentleman from Versailles has come to admire your gardens. In the second hour he remembers that Marshal Saxe is short of steady foot. He leaves a purse on a stone bench.",
		"choices": [["Keep the purse", "You gain 20,000 thalers. Versailles trusts you more. London hears that he was here.", {"gold": 20, "kassel": {"trust": {"fo": 15, "gb": -8}}}],
			["Send it after him", "London and The Hague hear of that, too.", {"kassel": {"trust": {"gb": 8, "nl": 8, "fo": -15}}}]]},
	"hk_review": {"war": "1747", "side": 1, "lead": "hk", "title": "Three members of Parliament", "chance": 0.6,
		"text": "Three gentlemen from London want to see what their taxes buy. They have never met a soldier. One asks if the bayonets are real.",
		"choices": [["Give them a grand review", "It costs 10,000 thalers in powder and wine. London trusts you much more.", {"gold": -10, "kassel": {"trust": {"gb": 18}}}],
			["Show them the hospital", "They go home quiet. London trusts you a little more, and the men have seen you there.", {"will": 3, "kassel": {"trust": {"gb": 4}}}]]},
	"hk_deserters": {"war": "1747", "side": 1, "lead": "hk", "title": "The road to Hamburg", "chance": 0.6,
		"text": "Sixty men have left the corps by night. A recruiting officer in Hamburg writes that he has just signed up sixty fine fellows, already drilled, with Hessian accents.",
		"choices": [["Buy them back, and ask no questions", "It costs 6,000 thalers. The corps gets 60 trained men.", {"gold": -6, "gain": 0.02}],
			["Make an example of the next one", "The ranks stiffen. The villages hear of it.", {"xp": 0.02, "will": -5}]]},
	"hk_prince": {"war": "1747", "side": 1, "lead": "hk", "title": "The prince wants a battle", "chance": 0.65,
		"text": "Your son writes from the camp. He has a sword from his father-in-law, King George, and nobody to point it at. He asks you to stop counting for one day.",
		"choices": [["Let him ride with the first line", "The corps learns from it. London is pleased.", {"xp": 0.03, "kassel": {"trust": {"gb": 6}}}],
			["Remind him what a regiment costs", "The people at home like a careful prince.", {"will": 4}]]},
	"hk_hungry": {"war": "1747", "side": 1, "lead": "hk", "title": "No bread for the corps", "chance": 0.9, "hot": true, "names": "army",
		"text": "%s has no bread. The wagons of the allies went to the allies first.",
		"choices": [["Buy bread", "It costs 15,000 thalers. The corps eats for two weeks.", {"gold": -15, "food": 2}],
			["Take it from the farms", "The Hague sends you the bill, and its regrets.", {"food": 2, "kassel": {"trust": {"nl": -12}}}],
			["Go hungry", "The men write home about it.", {"will": -2}]]},
	"hk_cross": {"war": "1747", "side": 1, "lead": "hk", "title": "What are they worth now?", "chance": 0.85, "hot": true, "names": "regiment",
		"text": "Three envoys watched the %s today. All three have asked for its price since supper. Its colonel asks for something else: a new flag, with your name on it.",
		"choices": [["Give it the flag", "It fights a little harder from now on.", {"reg": {"marks": {"steel": 1.06, "nerve": 0.95}}}],
			["Talk to the envoys", "London, The Hague and Vienna trust you more.", {"kassel": {"trust": {"gb": 6, "nl": 6, "ao": 6}}}]]},
	"hk_king": {"war": "1747", "side": 1, "lead": "hk", "title": "Your brother in Stockholm", "chance": 0.55,
		"text": "Your brother is landgrave of Hesse-Kassel, and also king of Sweden. He has not been home for years. He writes that Swedish winters are dear, and that he has heard about the subsidies.",
		"choices": [["Send him 25,000 thalers", "He thanks you, and the estates see a loyal brother.", {"gold": -25, "will": 6}],
			["Send him a picture of the garden", "The estates laugh. Then they wonder.", {"will": -2}]]},
	# For the bankers of Frankfurt. See Banker.
	"ff_billets": {"war": "1747", "side": 1, "lead": "ff", "title": "Beds for two thousand", "chance": 0.7,
		"text": "A French commissary has counted the beds in Frankfurt. He says it was idle curiosity. He has the number written on his cuff.",
		"choices": [["Pay him to forget the number", "It costs 25,000 gulden.", {"gold": -25, "will": 3}],
			["Close the gates and man the walls", "Versailles trusts you less. The citizens stand a little taller.", {"will": 5, "bank": {"trust": {"fo": -14}}}],
			["Let him have two hundred beds", "Versailles is pleased. The other three hear about it by supper.", {"will": -6, "bank": {"trust": {"fo": 12, "gb": -5, "nl": -5, "ao": -5}}}]]},
	"ff_emperor": {"war": "1747", "side": 1, "lead": "ff", "title": "The Emperor remembers you", "chance": 0.65,
		"text": "Emperor Francis was crowned in your church two years ago. He writes that a free city enjoys his protection. On the next page he writes what the protection costs.",
		"choices": [["Pay", "It costs 30,000 gulden. The city's liberty is worth something again.", {"gold": -30, "will": 9, "bank": {"trust": {"ao": 10}}}],
			["Send him the bill for the coronation", "It was never paid in full. Vienna trusts you less.", {"gold": 10, "bank": {"trust": {"ao": -14}}}]]},
	"ff_guilds": {"war": "1747", "side": 1, "lead": "ff", "title": "The guilds want to see the books", "chance": 0.7,
		"text": "Butchers, bakers and coopers stand in the town hall with their hats on. They have heard that the city lends money to both sides. They ask which side is the good one.",
		"choices": [["Show them the books", "They understand very little, and go home proud.", {"will": 5, "gold": -5}],
			["Show them the door", "The council saves its dignity and loses some friends.", {"will": -5}]]},
	"ff_letter": {"war": "1747", "side": 1, "lead": "ff", "title": "A letter with the wrong seal", "chance": 0.7,
		"text": "A courier brings news of a great battle, one day before anyone else has it. If it is true, you can sell and buy before the market opens. The seal on the letter is a little too new.",
		"choices": [["Act on it", "It may earn 45,000 gulden, or cost 35,000.", {"odds": [0.5, {"gold": 45}, {"gold": -35}]}],
			["Read it aloud at the exchange", "Nobody gains, and everybody remembers that you were honest.", {"bank": {"trust": {"gb": 6, "nl": 6, "ao": 6, "fo": 6}}}]]},
	"ff_diamonds": {"war": "1747", "side": 1, "lead": "ff", "title": "A box of diamonds", "chance": 0.6,
		"text": "A lady from Versailles puts a box on the counter. The diamonds belong to her husband, a general, who does not know that they are traveling. She needs 30,000 gulden and no questions.",
		"choices": [["Lend her the money", "She may come back and pay 55,000. If not, the diamonds turn out to be worth 20,000.", {"gold": -30, "odds": [0.6, {"gold": 55}, {"gold": 20}]}],
			["Escort her to the coach", "She thanks you with one look. It is not a good look.", {}]]},
	"ff_smiths": {"war": "1747", "side": 1, "lead": "ff", "title": "Who sold the muskets?", "chance": 0.6,
		"text": "Six hundred muskets have left the city as church bells. The bells were bound for Marshal Saxe. London has a list of the numbers.",
		"choices": [["Fine the gunsmiths", "The city gains 12,000 gulden. The guilds grumble.", {"gold": 12, "will": -3, "bank": {"trust": {"gb": 5}}}],
			["Sell six hundred to the allies, too", "The city gains 25,000 gulden. Everyone is angry in the same measure.", {"gold": 25, "bank": {"trust": {"gb": -5, "nl": -5, "fo": -5}}}],
			["Praise the bells", "Versailles is grateful. London is not.", {"bank": {"trust": {"fo": 10, "gb": -10}}}]]},
	"ff_peace": {"war": "1747", "side": 1, "lead": "ff", "title": "Two envoys and one inn", "chance": 0.6,
		"text": "An Englishman and a Frenchman have taken rooms in the same inn, by accident. Each asks you, by accident, whether the other might want to talk.",
		"choices": [["Give them a quiet room and good wine", "Both sides lose some of their anger. The city gains liberty.", {"gold": -8, "will": 6, "bank": {"allies": -3, "france": -3}}],
			["Sell each one what the other said", "The city gains 30,000 gulden. Both find out in the end.", {"gold": 30, "will": -5, "bank": {"trust": {"gb": -8, "fo": -8}}}]]},
	"ff_cross": {"war": "1747", "side": 1, "lead": "ff", "title": "They held the wagons", "chance": 0.9, "hot": true, "names": "regiment",
		"text": "The %s stood by the wagons today and did not move. They are clerks and coopers. Tonight they talk like grenadiers.",
		"choices": [["Give them a flag with the eagle", "They fight a little harder from now on.", {"reg": {"marks": {"steel": 1.06, "nerve": 0.94}}}],
			["Give them a dinner in the town hall", "It costs 5,000 gulden. The whole city eats with them.", {"gold": -5, "will": 6}]]},
	"ff_robbed": {"war": "1747", "side": 1, "lead": "ff", "title": "One wagon came back", "chance": 0.75, "hot": true,
		"text": "The raiders kept the silver and sent back one wagon. It holds the empty chests, neatly stacked, and a receipt.",
		"choices": [["Pay a spy to find the camp", "It costs 10,000 gulden. He may bring back 40,000.", {"gold": -10, "odds": [0.55, {"gold": 40}, {}]}],
			["Frame the receipt", "The city laughs, and stands together.", {"will": 4}]]},
	"ff_harvest": {"war": "1747", "side": 1, "lead": "ff", "title": "Bread is dear", "chance": 0.7,
		"text": "Four armies are eating the harvest of the Rhine. In Frankfurt a loaf costs twice what it cost in May. There are always people at the baker's door now, and they are not all buying.",
		"choices": [["Open the city's granary", "It costs 20,000 gulden. The people do not forget it.", {"gold": -20, "will": 8}],
			["Let the price find its level", "It does. So do the stones.", {"will": -6}]]},
	"peace_talks": {"war": "1747", "side": 1, "title": "A quiet word from Versailles", "chance": 0.9, "hot": true,
		"text": "King Louis says that he makes war as a king and will make peace as one, not as a merchant. His minister adds that the king is tired of paying for it.",
		"choices": [["Accept the peace", "The war ends now, and you have won it.", {"peace": true}],
			["Ask for more", "The Republic gains 4 will.", {"will": 4}]]},
}


static func can(c: Campaign, id: String) -> int:
	var lead := c.armies.find(c.own_armies(c.seat())[0])
	match id:
		"tax_farm":
			return lead if c.week >= 3 else -1
		"bentinck":
			return lead if c.week >= 4 and "orange" in c.seen else -1
		"nephew":
			return lead if c.week >= 2 and c.armies[lead].at != "" else -1
		"sluice_night":
			return lead if not c.flooded.is_empty() else -1
		"hk_widows":
			return lead if c.will[Landgrave.SEAT] < 88.0 else -1
		"hk_harvest":
			return lead if c.week >= 12 and c.week <= 17 and c.armies[lead].at != "" else -1
		"hk_painting":
			return lead if c.week >= 4 and c.kassel.gold >= 60 else -1
		"hk_versailles":
			return lead if c.week >= 2 else -1
		"hk_review":
			return lead if c.week >= 3 else -1
		"hk_deserters":
			return lead if c.week >= 5 and c.armies[lead].at != "" else -1
		"hk_prince":
			return lead if c.week >= 4 and c.armies[lead].at != "" and c.armies[lead].wins == 0 else -1
		"hk_king":
			return lead if c.week >= 7 else -1
		"hk_hungry":
			return _first(c, func(a): return a.hungry > 0)
		"hk_cross":
			return _first(c, func(a): return CampaignEvents._fresh(c, a, true) and CampaignEvents._regiment(a, "cross") != "")
		"ff_billets":
			return lead if c.week >= 3 and Banker.ahead(c) > 8.0 else -1
		"ff_emperor":
			return lead if c.week >= 2 else -1
		"ff_guilds":
			return lead if c.week >= 4 and not c.bank.loans.is_empty() else -1
		"ff_letter", "ff_smiths":
			return lead if c.week >= 5 and c.bank.gold >= 35 else -1
		"ff_diamonds":
			return lead if c.week >= 6 and c.bank.gold >= 30 else -1
		"ff_peace":
			return lead if c.week >= 8 and absf(Banker.ahead(c)) < Banker.AHEAD else -1
		"ff_cross":
			return _first(c, func(a): return CampaignEvents._fresh(c, a, true) and CampaignEvents._regiment(a, "cross") != "")
		"ff_robbed":
			return lead if c.bank.lost > 0 else -1
		"ff_harvest":
			return lead if c.week >= 12 else -1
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
		if c.leads(c.armies[i]) and c.armies[i].at != "" and fits.call(c.armies[i]):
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
