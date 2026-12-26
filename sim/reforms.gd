class_name Reforms
extends RefCounted
## shy: the computer leaves this one alone, because it fits a plan and not a crisis.
## Military reforms. Each one changes how regiments fight, and each has a price that lasts.
##
## A reform goes through two steps:
##   1. The capital decrees it. That costs will to fight, sometimes recruits, and takes weeks. One decree runs at a time.
##   2. An army drills it. It takes a week in a town with supplies, without a march. One reform a week.
## Reforms with "state" need no drill. They change the whole state at once.
## After a lost battle nobody defends the old ways, so for three weeks a decree costs half the will.
##
## side     0 France, 1 Austria, 2 Hesse-Kassel          arms    which regiments change
## will     price in will to fight       recruits  price for each army
## weeks    from the decree to the drill
## gain, cost   what the player reads    boons   see Regiment.boon()
## power    what it adds to a regiment when a general fights the battle alone. An estimate.
## state    {reach, draft, raw}: roads for wagons, share of recruits, experience of a recruit
## not      a reform that rules this one out
## gift     no decree brings it. An event does.
## letter   what a soldier writes home once an army has drilled it. All invented.
## docs/reforms.md says what each one rests on.

const LINE := [Formations.Arm.LINE_INFANTRY]
const FOOT := [Formations.Arm.LINE_INFANTRY, Formations.Arm.LIGHT_INFANTRY]
const HORSE := [Formations.Arm.HEAVY_CAVALRY, Formations.Arm.LIGHT_CAVALRY]
const HEAVY := [Formations.Arm.HEAVY_CAVALRY]
const GUNS := [Formations.Arm.ARTILLERY]
const ALL := [0, 1, 2, 3, 4]

const LIST := {
	"skirmish": {"side": 0, "name": "Skirmish school", "arms": LINE, "will": 4, "weeks": 2,
		"gain": "Line regiments may fight in skirmish order.", "cost": "They hit 6% less hard hand to hand.",
		"letter": "A baker's son from Lyon writes: \"They told us to lie down and shoot. I have waited for that order since April.\"",
		"text": "Every battalion already has one company of voltigeurs who fight in open order. Now the whole regiment learns it.",
		"power": 1.02, "boons": {"open": 2.0, "steel": 0.94}},
	"columns": {"side": 0, "name": "Assault columns", "arms": LINE, "will": 3, "weeks": 1, "not": "fire_drill",
		"gain": "Columns hit 18% harder.", "cost": "Cannon shot kills 20% more men in a column.",
		"letter": "A drummer writes: \"From inside the column you see only the pack in front of you. That is a mercy.\"",
		"text": "Raw men will not hold a thin line. In a deep column they feel brave. At Wagram, Macdonald will take one of 8,000 men at the enemy center.",
		"power": 1.03, "boons": {"column": 1.18, "deep": 1.20}},
	"fire_drill": {"side": 0, "name": "Fire drill", "arms": FOOT, "will": 5, "weeks": 2, "not": "columns",
		"gain": "The foot loads 12% faster.", "cost": "One recruit in twelve stays home.",
		"letter": "A corporal writes: \"I can load in the dark now. My wife says I do it in my sleep.\"",
		"text": "Many conscripts have hardly fired a live round before their first battle. Give them powder and a target.",
		"power": 1.05, "boons": {"load": 1.12}, "state": {"draft": 0.92}},
	"regiment_guns": {"side": 0, "name": "Guns for the regiments", "arms": LINE, "will": 4, "weeks": 2,
		"gain": "Two light guns fire canister with each line regiment.", "cost": "The regiments march 6% slower.",
		"letter": "A grenadier writes: \"We named ours Josephine. She is loud and she never misses supper.\"",
		"text": "The Emperor took these guns away in 1803. In June 1809 he gave them back, because young infantry needs their noise beside it.",
		"power": 1.05, "boons": {"guns": 2.0, "march": 0.94}},
	"horse_teams": {"side": 0, "name": "Better gun teams", "arms": GUNS, "will": 2, "recruits": 150, "weeks": 2,
		"gain": "Batteries limber 30% faster and move 20% faster.", "cost": "Each army gives up 150 recruits.",
		"letter": "A driver writes: \"The captain asks how fast we can go. I ask him how much he likes his hat.\"",
		"text": "More horses to a gun, and drivers who are soldiers. A battery that moves fast can shoot twice in one battle, from two places.",
		"power": 1.04, "boons": {"form": 0.70, "march": 1.20}},
	"remounts": {"side": 0, "name": "Remount depots", "arms": HORSE, "will": 2, "recruits": 150, "weeks": 2,
		"gain": "Horse regiments tire 25% more slowly.", "cost": "Each army gives up 150 recruits.",
		"letter": "A hussar writes: \"My new horse belonged to a count. He still looks at me as if I should bow.\"",
		"text": "Austria is full of good horses, and the owners have run away. Collect them, feed them, and let the tired ones rest.",
		"power": 1.05, "boons": {"wind": 0.75}},
	"officers": {"side": 0, "name": "Officers from the ranks", "arms": ALL, "will": 3, "weeks": 1,
		"gain": "Losses shake regiments 5% less, and they learn faster.", "cost": "Colonels lead from the front. More of them fall.",
		"letter": "A new lieutenant writes: \"Yesterday I stole the captain's chicken. Today I must punish the man who did it.\"",
		"text": "Schools cannot make officers fast enough. Sergeants can. They know the men, and the men know them.",
		"power": 1.04, "boons": {"nerve": 0.95, "learn": 1.2, "risk": 1.35}},
	"march_battalions": {"side": 0, "name": "March battalions", "will": 3, "weeks": 2,
		"gain": "Recruits drill on the road and arrive less raw.", "cost": "One recruit in ten arrives too late.",
		"letter": "A conscript writes: \"We learned to turn left at Metz and to turn right at Ulm. In Vienna we may learn to stop.\"",
		"text": "Conscripts join a battalion at the depot, and drill each evening on the road to the army.",
		"state": {"raw": 0.12, "draft": 0.90}},
	"wagon_train": {"side": 0, "name": "The wagon train", "will": 4, "recruits": 150, "weeks": 2,
		"gain": "Wagons reach five roads from a depot, not four.", "cost": "Each army gives up 150 recruits as drivers.",
		"letter": "A baker writes: \"The bread reached the men still warm. An old sergeant wept, and then he asked for butter.\"",
		"text": "Hired drivers let the army starve in Poland. Since 1807 soldiers drive the bread wagons. There are too few of them.",
		"state": {"reach": 1}},

	"masses": {"side": 0, "gift": true, "name": "Closed masses", "arms": FOOT, "will": 0, "weeks": 0,
		"gain": "A steady column throws back horse, like an Austrian mass.", "cost": "The foot marches 3% slower.",
		"letter": "A sergeant writes: \"We stand so close that when one man sneezes, forty say bless you.\"",
		"text": "It comes from a captured Austrian drill book.",
		"power": 1.03, "boons": {"mass": 2.8, "march": 0.97}},

	"third_rank": {"side": 1, "shy": true, "name": "The third rank", "arms": LINE, "will": 3, "weeks": 2,
		"gain": "Line regiments may fight in skirmish order.", "cost": "They hit 5% less hard hand to hand.",
		"letter": "A tailor's son from Brno writes: \"The third rank used to hold the second rank's coats. Now we go in front, and nobody holds ours.\"",
		"text": "The drill book lets the third rank fight in open order. Few colonels have ever tried it.",
		"power": 1.02, "boons": {"open": 2.0, "steel": 0.95}},
	"short_trains": {"side": 1, "shy": true, "name": "Shorter wagon trains", "arms": ALL, "will": 3, "weeks": 2,
		"gain": "All regiments march 5% faster.", "cost": "Without tents, they tire 4% faster.",
		"letter": "A captain writes: \"My bathtub has gone home to Graz. I think of it as a casualty.\"",
		"text": "Each corps drags tents, chests and officers' beds behind it. The French sleep under the sky and arrive first.",
		"power": 1.03, "boons": {"march": 1.05, "wind": 1.04}},
	"depot_roads": {"side": 1, "shy": true, "name": "Boats on the Danube", "will": 4, "recruits": 100, "weeks": 2,
		"gain": "Supplies reach five roads from a depot, not four.", "cost": "Each corps gives up 100 recruits as boatmen.",
		"text": "Flour travels better on water than on wheels. Hire the boatmen, and give them soldiers to help.",
		"state": {"reach": 1}},
	"stud_farms": {"side": 1, "shy": true, "name": "Horses from Hungary", "arms": HORSE, "will": 2, "recruits": 100, "weeks": 2,
		"gain": "Horse regiments tire 20% more slowly.", "cost": "Each corps gives up 100 recruits.",
		"letter": "A chevauleger writes: \"The new horse understands only Hungarian. So do I, when I fall off.\"",
		"text": "The best horses in Europe graze in Hungary. Buy them before somebody else does.",
		"power": 1.04, "boons": {"wind": 0.80}},

	"backplates": {"side": 1, "name": "Backplates", "arms": HEAVY, "will": 2, "weeks": 2,
		"gain": "Heavy horse hits 12% harder.", "cost": "It moves 4% slower.",
		"text": "Austrian cuirassiers wear iron only in front. In a long fight that costs them dearly.",
		"letter": "A cuirassier writes: \"They have given us iron for our backs. I asked if that is a compliment.\"",
		"power": 1.05, "boons": {"steel": 1.12, "march": 0.96}},
	"live_fire": {"side": 1, "name": "Target practice", "arms": FOOT, "will": 3, "weeks": 2,
		"gain": "The foot shoots 7% better.", "cost": "It costs powder and will.",
		"text": "The drill book of 1807 says each man must hit the target to stay in the ranks. Now they mean it.",
		"letter": "A Bohemian writes: \"I hit the target nine times. The tenth time I hit the target of the man beside me. He thanked me.\"",
		"power": 1.04, "boons": {"aim": 1.07}},
	"massed_guns": {"side": 1, "name": "Guns under one hand", "arms": GUNS, "will": 3, "weeks": 2,
		"gain": "Batteries fire 10% faster.", "cost": "They move 10% slower.",
		"text": "Since 1808 the guns stand in batteries. Now one officer directs them all.",
		"letter": "A gunner writes: \"Twelve guns spoke at once today. My ears still ring, and so do theirs.\"",
		"power": 1.05, "boons": {"load": 1.10, "march": 0.90}},
	"militia": {"side": 1, "name": "Militia in the line", "will": 2, "weeks": 1,
		"gain": "Austria gets 15% more recruits.", "cost": "They arrive raw.",
		"text": "The Landwehr drilled on Sundays. Now its men fill the gaps in the regular regiments.",
		"state": {"draft": 1.15, "raw": -0.08}},
	"young_officers": {"side": 1, "name": "Younger officers", "arms": ALL, "will": 4, "weeks": 2,
		"gain": "Losses shake regiments 5% less.", "cost": "The court does not like it.",
		"text": "Old colonels go home with a pension. The Emperor asks if the new men are patriots for him.",
		"letter": "An ensign writes: \"Our new colonel is 34. The old one has left us his wig.\"",
		"power": 1.03, "boons": {"nerve": 0.95}},

	# --- The war of 1747 ---
	"platoons": {"war": "1747", "side": 1, "name": "Platoon fire", "arms": FOOT, "will": 4, "weeks": 2,
		"gain": "The foot loads 9% faster.", "cost": "It changes formation 6% more slowly.",
		"letter": "A man from Utrecht writes: \"We fire by platoons now, like the English. The French can no longer count to three and run.\"",
		"text": "The British never fire all at once. Some platoon is always loaded. Their sergeants are willing to teach it, for beer.",
		"power": 1.05, "boons": {"load": 1.09, "form": 1.06}},
	"steel_rods": {"war": "1747", "side": 1, "name": "Iron ramrods", "arms": LINE, "will": 2, "weeks": 3,
		"gain": "Line regiments load 5% faster.", "cost": "Nothing but the money and the wait.",
		"letter": "A corporal writes: \"The old rod broke in every fight. The new one only breaks my thumb.\"",
		"text": "Prussian foot loads with iron rods, and wins. Wooden ones swell in the rain and snap in a hurry.",
		"power": 1.03, "boons": {"load": 1.05}},
	"field_guns": {"war": "1747", "side": 1, "name": "Battalion guns", "arms": LINE, "will": 4, "weeks": 2,
		"gain": "Two light guns fire canister with each line regiment.", "cost": "The regiments march 6% slower.",
		"letter": "A gunner writes: \"They put me with the foot. I now know every song they have. There are four.\"",
		"text": "Small guns that six men can pull, right beside the flags. Most armies have them. Ours stand in a shed at Delft.",
		"power": 1.05, "boons": {"guns": 2.0, "march": 0.94}},
	"dikes": {"war": "1747", "side": 1, "name": "Barges and canals", "will": 3, "recruits": 80, "weeks": 1,
		"gain": "Supplies reach five roads from a depot, not four.", "cost": "Each army gives up 80 recruits as bargemen.",
		"text": "No country in Europe has so much water, or so many boats. Let the bread float to the army.",
		"state": {"reach": 1}},
	"waardgelders": {"war": "1747", "side": 1, "name": "The citizen guards", "will": 3, "weeks": 1,
		"gain": "The armies get 20% more recruits.", "cost": "They arrive raw.",
		"text": "The town guards have fine sashes and a good cellar. Ask who among them would like to see a Frenchman.",
		"state": {"draft": 1.20, "raw": -0.08}},
	"merit": {"war": "1747", "side": 1, "name": "No more bought colonels", "arms": ALL, "will": 6, "weeks": 2,
		"gain": "Losses shake regiments 6% less.", "cost": "The great families will not forgive it.",
		"letter": "A captain writes: \"Our colonel was made a colonel at the age of nine. He has gone home to his ponies.\"",
		"text": "Too many regiments belong to cousins of a burgomaster. The Prince could give them to soldiers.",
		"power": 1.04, "boons": {"nerve": 0.94}},
	# Prussia, 1757.
	"pr_advance": {"war": "1757", "side": 1, "name": "Shouldered arms", "arms": LINE, "will": 3, "weeks": 1, "not": "pr_volleys",
		"gain": "Line regiments hit 15% harder.", "cost": "They shoot 8% worse.",
		"letter": "A grenadier writes: \"We are to walk up to them with the musket on the shoulder and say nothing. Hans said something. It was a prayer.\"",
		"text": "The King believes that no enemy waits for a steady line. So let the line walk on without firing. The generals ask what happens if the enemy waits.",
		"power": 1.03, "boons": {"steel": 1.15, "aim": 0.92}},
	"pr_volleys": {"war": "1757", "side": 1, "name": "Five shots a minute", "arms": LINE, "will": 4, "weeks": 2, "not": "pr_advance",
		"gain": "Line regiments load 9% faster.", "cost": "They march 4% slower under all that powder.",
		"letter": "A man from Magdeburg writes: \"The sergeant has a watch. I have never hated a watch before.\"",
		"text": "Fire is what kills. A regiment that fires five times while the enemy fires three is a bigger regiment.",
		"power": 1.05, "boons": {"load": 1.09, "march": 0.96}},
	"pr_gallop": {"war": "1757", "side": 1, "name": "At the gallop", "arms": HORSE, "will": 4, "weeks": 2,
		"gain": "Horse regiments hit 12% harder.", "cost": "They tire 10% sooner.",
		"letter": "A cuirassier writes: \"General Seydlitz rode between the sails of a windmill for a bet. He asks a little less of us.\"",
		"text": "Any commander of horse who waits to be attacked is to be broken. The last eight hundred paces go at a gallop, knee to knee.",
		"power": 1.06, "boons": {"steel": 1.12, "wind": 1.10}},
	"pr_growlers": {"war": "1757", "side": 1, "name": "The Growlers of Glogau", "arms": GUNS, "will": 4, "recruits": 40, "weeks": 2,
		"gain": "Batteries shoot 12% better.", "cost": "They move 12% slower, and each army gives up 40 recruits to pull them.",
		"letter": "A gunner writes: \"They come from a fortress and weigh as much as one. When they speak, even the horses take off their hats.\"",
		"text": "Heavy twelve-pounders stand on the walls of Glogau, doing nothing. The Austrians have better field guns now. We could bring the walls.",
		"power": 1.08, "boons": {"aim": 1.12, "march": 0.88}},
	"pr_free": {"war": "1757", "side": 1, "name": "More free battalions", "will": 2, "weeks": 1,
		"gain": "The armies get 20% more recruits.", "cost": "They arrive raw, and some of them were in prison on Monday.",
		"text": "Croats own the woods. We need rogues of our own. The King calls them something worse than rogues, and signs the order.",
		"state": {"draft": 1.20, "raw": -0.07}},
	"pr_barges": {"war": "1757", "side": 1, "name": "Flour on the Elbe", "will": 3, "recruits": 80, "weeks": 1,
		"gain": "Supplies reach five roads from a depot, not four.", "cost": "Each army gives up 80 recruits as boatmen and bakers.",
		"text": "Magdeburg is full of flour, and the Elbe runs to Dresden. An army is a snake, the King likes to say, and it moves on its belly.",
		"state": {"reach": 1}},
	"pr_cantons": {"war": "1757", "side": 1, "name": "Neighbors in one company", "arms": FOOT, "will": 5, "weeks": 2,
		"gain": "Losses shake the foot 6% less.", "cost": "When a company falls, a village mourns. That is the will it costs.",
		"letter": "A farmhand writes: \"On my left is my cousin, and on my right is the man who owes me a cow. I cannot run from either.\"",
		"text": "Each regiment draws its men from its own district. Put the men of one village in one company, and nobody wants to be the first to go.",
		"power": 1.04, "boons": {"nerve": 0.94}},
	# The coalition, 1757. The computer leads it.
	"ao_guns": {"war": "1757", "side": 0, "name": "Prince Liechtenstein's guns", "arms": GUNS, "will": 4, "weeks": 2,
		"gain": "Batteries shoot 6% better.", "cost": "The Prince pays for part of it himself.",
		"text": "One rich prince has spent ten years and a fortune on the Austrian artillery. It shows.",
		"power": 1.05, "boons": {"aim": 1.06}},
	"ao_drill": {"war": "1757", "side": 0, "name": "Daun's drill book", "arms": FOOT, "will": 4, "weeks": 3,
		"gain": "The foot changes formation 8% faster.", "cost": "The old colonels grumble.",
		"text": "Since 1749 the whole Austrian foot has one drill. Every regiment used to have its own.",
		"power": 1.03, "boons": {"form": 0.92}},
	"ao_croats": {"war": "1757", "side": 0, "name": "The small war", "arms": [Formations.Arm.LIGHT_INFANTRY], "will": 3, "weeks": 1,
		"gain": "Light regiments shoot 8% better.", "cost": "The villages suffer for it.",
		"text": "Let the Croats do what they do. Burn wagons, cut roads, and be gone by breakfast.",
		"power": 1.05, "boons": {"aim": 1.08}},
	"ao_wagons": {"war": "1757", "side": 0, "name": "Wagons from Moravia", "will": 3, "recruits": 60, "weeks": 2,
		"gain": "Supplies reach five roads from a depot, not four.", "cost": "Each army gives up 60 recruits as drivers.",
		"text": "The farmers of Moravia are asked for wagons. They are asked by dragoons.",
		"state": {"reach": 1}},
	# Hesse-Kassel, for a player who leads it. "will" is the patience of the people. gold: thousands of thalers.
	# A rented regiment keeps what it drilled with the corps.
	"hk_rods": {"war": "1747", "side": 2, "name": "Iron ramrods for all", "arms": LINE, "will": 0, "gold": 25, "weeks": 1,
		"gain": "Line regiments load 6% faster.", "cost": "Nothing but the money.",
		"letter": "A man of Donop writes: \"We load so fast now that the sergeant has stopped counting. He only nods.\"",
		"text": "The Prussians have them. A regiment that fires faster also sells faster.",
		"power": 1.04, "boons": {"load": 1.06}},
	"hk_drill": {"war": "1747", "side": 2, "name": "Drill until dark", "arms": FOOT, "will": 6, "gold": 5, "weeks": 1,
		"gain": "The foot changes formation 10% faster and orders its ranks 8% sooner.", "cost": "The men write home about the cane.",
		"letter": "A recruit writes: \"Tell Mother I can now turn left in my sleep. My neighbor says I do.\"",
		"text": "Every envoy wants to see the regiments turn like a door on a hinge. It takes a year, or a very hard month.",
		"power": 1.05, "boons": {"form": 0.90, "order": 1.08}},
	"hk_cantons": {"war": "1747", "side": 2, "name": "Every village sends a man", "will": 9, "gold": 0, "weeks": 1,
		"gain": "The cantons send 60% more recruits each week.", "cost": "They arrive raw, and the farms miss them.",
		"text": "Each regiment gets its own valleys to recruit from. The bailiffs keep the lists. A list is hard to hide from.",
		"state": {"draft": 1.6, "raw": -0.04}},
	"hk_surgeons": {"war": "1747", "side": 2, "name": "Surgeons with the regiments", "arms": ALL, "will": 0, "gold": 30, "weeks": 2,
		"gain": "More wounded come back to the ranks.", "cost": "Buyers pay for dead men. There will be fewer.",
		"letter": "A trumpeter writes: \"The new surgeon washes his hands. We thought he was nervous.\"",
		"text": "A wounded man who comes back is worth more than the money for a dead one. The paymaster has checked it twice.",
		"power": 1.02, "boons": {"care": 1.30}},
	"hk_pensions": {"war": "1747", "side": 2, "name": "A fund for widows", "will": 0, "gold": 40, "weeks": 1,
		"gain": "Each dead man costs half as much patience at home.", "cost": "Nothing but the money.",
		"text": "One thaler from every month's pay, and a room in Kassel where a clerk hands it out again. He is told to be polite."},
	"hk_cartridges": {"war": "1747", "side": 2, "name": "Live powder for practice", "arms": FOOT, "will": 0, "gold": 35, "weeks": 2,
		"gain": "The foot shoots 5% better.", "cost": "The regiments carry more powder and march 3% slower.",
		"letter": "A jäger writes: \"Today the line regiments shot at a barn door. The door is still afraid of us, but less.\"",
		"text": "Most armies teach a man to load and never let him hit anything. Powder is dear. So is missing.",
		"power": 1.04, "boons": {"aim": 1.05, "march": 0.97}},
	# Frankfurt, for a player who leads it. "will" is the liberty of the city. gold: thousands of gulden.
	"ff_ledgers": {"war": "1747", "side": 2, "name": "Double books", "will": 0, "gold": 25, "weeks": 1,
		"gain": "Every new loan earns 3 in 100 more.", "cost": "Nothing but the money.",
		"text": "Each sum is written twice, once on the left and once on the right. The clerks find 3 gulden in every 100 that nobody had missed."},
	"ff_exchange": {"war": "1747", "side": 2, "name": "A longer fair", "will": 5, "gold": 20, "weeks": 2,
		"gain": "The city earns 5,000 gulden more each week.", "cost": "The guilds call it a gift to strangers.",
		"text": "The fair may open three days early and close a week late. The innkeepers are for it. The bakers want to know who else will be allowed to bake."},
	"ff_walls": {"war": "1747", "side": 2, "name": "Guns on the walls", "will": 0, "gold": 45, "weeks": 2,
		"gain": "Liberty rises a little each week.", "cost": "Nothing but the money.",
		"text": "The old guns have birds in them. New ones would not stop an army. They would make it ask first."},
	"ff_passes": {"war": "1747", "side": 2, "name": "Passes with four seals", "will": 0, "gold": 30, "weeks": 1,
		"gain": "Raiders find a quarter fewer trains.", "cost": "Nothing but the money.",
		"text": "Each wagon carries a letter with the seals of London, The Hague, Vienna and Versailles. Two of them are even real."},
	"ff_riders": {"war": "1747", "side": 2, "name": "Better horses for the escort", "arms": [2, 3], "will": 0, "gold": 25, "weeks": 1,
		"gain": "The city's horse hits 8% harder.", "cost": "It eats oats that cost more than its pay.",
		"letter": "A rider of the Geleit writes: \"My new horse is from Holstein and knows it. We are learning to be seen together.\"",
		"text": "The escort has ridden to the fair and back for 300 years. Its horses look as if they had done all of it.",
		"power": 1.05, "boons": {"steel": 1.08}},
	"ff_shooting": {"war": "1747", "side": 2, "name": "A prize for the best shot", "arms": FOOT, "will": 0, "gold": 20, "weeks": 1,
		"gain": "The foot shoots 7% better.", "cost": "The battalions practice at the target and march 2% slower.",
		"letter": "A man of the First Battalion writes: \"I won the ham. My wife has told the whole street, and now I must win the next one.\"",
		"text": "The citizens have shot at wooden birds every summer since anyone can remember. Now there is a ham for the winner, and the target wears a hat.",
		"power": 1.05, "boons": {"aim": 1.07, "march": 0.98}},
	"fo_shock": {"war": "1747", "side": 0, "name": "Cold steel", "arms": FOOT, "will": 3, "weeks": 2,
		"gain": "The foot hits 7% harder.", "cost": "It shoots 3% worse.",
		"text": "Marshal Saxe thinks little of musketry. He wants his foot to walk up and use the bayonet.",
		"power": 1.03, "boons": {"steel": 1.07, "aim": 0.97}},
	"fo_guns": {"war": "1747", "side": 0, "name": "Light Swedish guns", "arms": GUNS, "will": 3, "weeks": 2,
		"gain": "Batteries move 15% faster.", "cost": "Their shot is lighter by 3%.",
		"text": "Short guns on light wheels, made after a Swedish pattern. They keep up with the foot.",
		"power": 1.03, "boons": {"march": 1.15, "aim": 0.97}},
	"fo_step": {"war": "1747", "side": 0, "name": "Marching in step", "arms": FOOT, "will": 2, "weeks": 2,
		"gain": "The foot changes formation 8% faster.", "cost": "Nothing but time on the drill ground.",
		"text": "The marshal wants the drum to set the pace of the march. The old colonels think that is for dancers.",
		"power": 1.03, "boons": {"form": 0.92}},
}


## The small states share one desk, so "lead" says whose papers lie on it.
static func of(side: int, lead := "hk") -> Array:
	return LIST.keys().filter(func(id): return Wars.fits(LIST[id]) and LIST[id].side == side and (side != 2 or id.begins_with(lead)) and not LIST[id].get("gift", false))


## Boons that one army's reforms give to one arm.
static func boons(done: Array, arm: int) -> Dictionary:
	var out := {}
	for id in done:
		if arm in LIST[id].get("arms", []):
			out = Leaders.join(out, LIST[id].boons)
	return out


static func power(done: Array, arm: int) -> float:
	var p := 1.0
	for id in done:
		if arm in LIST[id].get("arms", []):
			p *= LIST[id].power
	return p


## What decreed reforms do to the whole state: the sum of a key, or the product for "draft".
static func state(decreed: Array, key: String) -> float:
	var x := 1.0 if key == "draft" else 0.0
	for id in decreed:
		var s: Dictionary = LIST[id].get("state", {})
		if s.has(key):
			x = x * s[key] if key == "draft" else x + s[key]
	return x


static func needs_drill(id: String) -> bool:
	return LIST[id].has("boons")
