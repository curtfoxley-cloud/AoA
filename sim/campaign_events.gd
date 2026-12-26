class_name CampaignEvents
extends RefCounted
## Events on the campaign map. Each has a cause, a text, and choices that show their price.
##
## when      function of (campaign) that returns the index of the army it concerns, -1 if it cannot happen now
## chance    likelihood in a week when it can happen
## choices   [text, price, effects]
## fact      true if the text rests on the record. docs/campaign.md has the sources.
##
## Effects:
##   will, foe_will   change in the will to fight of the player's side and of the other
##   own_recruits     for each army the player's state raised
##   recruits         for the army named in the event        foe_recruits   for each enemy army
##   gain, thin       share of full strength that joins or leaves the army
##   xp               experience for the army               food           weeks the army lives off the country
##   rest             the army may not march this week      tired          its legs are tired
##   take, lose       a town goes to the player or to the enemy, if no army of the other side stands in it
##   cut              [town, weeks] in which no wagons pass
##   odds             [chance, effects if it works, effects if not]
##   later            [weeks, effects]
##   peace            the war ends in a victory for the player
##   reg              for the regiment named in the event: {xp, marks, eagle}. Marks are boons that stay for good.
##   then             [weeks, event] that follows for certain
##   delay            [side, weeks] added to the reform that side is working on
##   share            both French armies know what either knows      guard    the most honored regiment joins the Guard
##   trust            {court: points}, "it" for the court in the event     promise   a court gets its prize promised
##   grant            a reform the French can drill     spread   the other French army learns a reform of this one
## side      1 for an event of the Austrian campaign
## A text may use %s once. "names" says what stands there: the general, the town, the army, the regiment, the reform or the court.
## hot       it follows from the last week, so it comes before the others

const LIST := {
	"tyrol": {"title": "The Tyrol rises", "chance": 1.0, "fact": true,
		"text": "Bavaria has taxed the Tyrol, drafted its sons and silenced its church bells. Now the peasants have come down with their rifles. Andreas Hofer, an innkeeper, leads them. Innsbruck is theirs.",
		"choices": [
			["Send the Bavarians back in", "The Army of Germany gives up 250 recruits. Innsbruck should return in two weeks.", {"lose": "innsbruck", "recruits": -250, "later": [2, {"take": "innsbruck"}], "trust": {"bavaria": 4}}],
			["Promise lower taxes", "France loses 5 will. Two times in three, the Tyrol goes home.", {"will": -5, "odds": [0.67, {}, {"lose": "innsbruck"}]}],
			["Leave the mountains alone", "Innsbruck is lost, and its road is closed.", {"lose": "innsbruck"}]]},
	"class_1810": {"title": "The class of 1810", "chance": 0.5, "fact": true,
		"text": "The war in Spain has emptied the depots. The Emperor can call up the men of 1810 a year early. They are boys of nineteen, and their mothers can count.",
		"choices": [
			["Call them now", "The Army of Germany gets 600 recruits. France loses 6 will.", {"recruits": 600, "will": -6}],
			["Call half of them", "The army gets 250 recruits. France loses 2 will.", {"recruits": 250, "will": -2}],
			["Let them be", "France gains 3 will.", {"will": 3}]]},
	"silver": {"title": "British silver", "chance": 0.35, "fact": true,
		"text": "London has promised Vienna a quarter of a million pounds in silver. The first chests are on their way through the Adriatic ports.",
		"choices": [
			["Watch the coast", "The Army of Italy stays where it is this week. Half the time, it catches the silver.", {"rest": 1, "odds": [0.5, {"will": 3}, {"foe_recruits": 100, "foe_will": 3}]}],
			["Let the silver pass", "Each Austrian army gets 100 recruits. Austria gains 3 will.", {"foe_recruits": 100, "foe_will": 3}]]},
	"farms": {"title": "Empty wagons", "chance": 0.8, "names": "general", "fact": false,
		"text": "The wagons have not come. The men boil grass and look at the farms. General %s asks what he may take.",
		"choices": [
			["Take what they need", "The army eats for two weeks. Austria gains 4 will, because the farmers will not forget.", {"food": 2, "foe_will": 4}],
			["Pay in good coin", "The army eats for two weeks. France loses 4 will over the bill.", {"food": 2, "will": -4}],
			["Hang the looters", "The army stays hungry. The rest learn order.", {"thin": 0.02, "xp": 0.03}]]},
	"wounded": {"title": "The barns are full", "chance": 0.6, "names": "general", "fact": false,
		"text": "The wounded lie in every barn along the road. The surgeons need a week. General %s has to choose between them and the march.",
		"choices": [
			["Stay with them", "The army may not march this week. Many wounded return to the ranks.", {"rest": 1, "gain": 0.07}],
			["Leave the surgeons and go", "Nothing changes on the map.", {}]]},
	"landwehr": {"title": "Vienna arms its people", "chance": 0.9, "fact": true,
		"text": "The French are close to the capital. Bakers and clerks drill on the ramparts with old muskets. They call themselves the Landwehr.",
		"choices": [
			["Offer them safe homes", "Half the time, many go home and Austria loses 6 will. If not, each Austrian army gets 180 recruits.", {"odds": [0.5, {"foe_will": -6}, {"foe_recruits": 180}]}],
			["Let them come", "Each Austrian army gets 180 recruits. Your army takes heart and learns a little.", {"foe_recruits": 180, "xp": 0.02}]]},
	"hungary": {"title": "A letter to Hungary", "chance": 0.7, "fact": true,
		"text": "Vienna is yours. The Emperor has drafted a proclamation. It asks the Hungarians to leave Austria and choose their own king.",
		"choices": [
			["Print it", "One time in four, Austria loses 14 will. If not, Austria gains 4, because Hungary takes offense.", {"odds": [0.25, {"foe_will": -14}, {"foe_will": 4}]}],
			["Burn it", "Austria loses 2 will. The nobles are grateful.", {"foe_will": -2}]]},
	"bavaria": {"title": "Bavaria names its price", "chance": 0.5, "fact": false,
		"text": "The King of Bavaria has fought for you since April. Now his minister asks what Bavaria will get. He would like Salzburg.",
		"choices": [
			["Promise him Salzburg", "The Army of Germany gets 400 recruits. Austria gains 5 will.", {"recruits": 400, "foe_will": 5}],
			["Smile and say nothing", "France loses 2 will.", {"will": -2}],
			["Remind him who made him king", "The army gets 150 recruits. France loses 4 will.", {"recruits": 150, "will": -4}]]},
	"rain": {"title": "Rain", "chance": 0.45, "names": "town", "fact": false,
		"text": "It has rained for five days. The roads round %s have turned to soup. The guns sink to their axles.",
		"choices": [
			["Wait for dry roads", "The army may not march this week. The men rest and dry their powder.", {"rest": 1, "xp": 0.01}],
			["Double the teams and push on", "The army is tired this week, and loses 2 men in 100.", {"tired": 1, "thin": 0.02}]]},
	"quarrel": {"title": "Two colonels", "chance": 0.3, "names": "general", "fact": false,
		"text": "Two colonels both claim the same captured flag. They have named seconds. General %s hears of it at supper.",
		"choices": [
			["Forbid the duel", "The army learns a little. The colonels sulk.", {"xp": 0.02}],
			["Give the flag to Paris", "France gains 3 will. Neither colonel gets the credit.", {"will": 3}]]},
	"envoy": {"title": "An envoy in the rain", "chance": 1.0, "fact": false,
		"text": "A carriage has come through the lines under a white flag. Austria offers Salzburg and money, if the war ends today.",
		"choices": [
			["Sign", "The war ends now, and France has won.", {"peace": true}],
			["Demand the Adriatic coast too", "Half the time, Austria loses 12 will. If not, it gains 8.", {"odds": [0.5, {"foe_will": -12}, {"foe_will": 8}]}],
			["Send the carriage back", "France loses 3 will. The fighting goes on.", {"will": -3}]]},
	# --- Fed by battles and reforms. "hot" events come first, while the news is fresh. ---
	"cross": {"title": "The Emperor's cross", "chance": 0.8, "hot": true, "names": "regiment", "fact": false,
		"text": "Everyone saw what the %s did in the last battle. The Emperor has sent one box of crosses.",
		"choices": [
			["Decorate the regiment", "Losses will shake this regiment 8% less, for good.", {"reg": {"marks": {"nerve": 0.92}}}],
			["Make its sergeants teach", "The whole army learns from them.", {"xp": 0.03}],
			["Print the story in Paris", "France gains 4 will.", {"will": 4}]]},
	"eagle": {"title": "A lost eagle", "chance": 0.8, "hot": true, "names": "regiment", "fact": false,
		"text": "The %s came back without its eagle. The men do not talk at supper. Paris does not know yet.",
		"choices": [
			["Let them win it back", "The regiment hits 10% harder, and its colonel takes more risks. A victory may return the eagle.", {"reg": {"eagle": true, "marks": {"steel": 1.10, "risk": 1.4}}}],
			["Tell Paris the truth", "France loses 3 will. The regiment starts afresh, and learns.", {"will": -3, "reg": {"xp": 0.08}}],
			["Hide it", "Half the time nobody finds out. If they do, France loses 7 will.", {"odds": [0.5, {}, {"will": -7}]}]]},
	"eagle_back": {"title": "The eagle returns", "chance": 1.0, "hot": true, "names": "regiment", "fact": false,
		"text": "A corporal of the %s walked into camp with something wrapped in a coat. It was the eagle.",
		"choices": [
			["Send the corporal to Paris", "France gains 6 will.", {"will": 6, "reg": {"eagle": false}}],
			["Let him carry it", "Losses will shake this regiment 8% less, for good.", {"reg": {"eagle": false, "marks": {"nerve": 0.92}}}]]},
	"old_guard": {"title": "The colonels object", "chance": 0.45, "hot": true, "names": "reform", "fact": false,
		"text": "Six colonels have signed a letter against the new reform: %s. They won at Austerlitz without it, they say.",
		"choices": [
			["Insist", "The reform goes on. France loses 2 will.", {"will": -2}],
			["Give them time", "The reform takes two weeks more. France gains 2 will.", {"delay": [0, 2], "will": 2}],
			["Retire the loudest", "The reform is ready one week sooner. The army loses some experience.", {"delay": [0, -1], "xp": -0.03}]]},
	"proof": {"title": "The new drill works", "chance": 0.8, "hot": true, "names": "army", "fact": false,
		"text": "The %s has won a battle with its new drill. The other army still laughs at it, but less than last week.",
		"choices": [
			["Send sergeants to the other army", "The other army learns one of these reforms at once. This army loses a little experience.", {"spread": true, "xp": -0.01}],
			["Tell the newspapers", "France gains 3 will.", {"will": 3}]]},
	"drill_book": {"title": "A book in a saddlebag", "chance": 0.6, "hot": true, "names": "army", "fact": false,
		"text": "The %s has found an Austrian drill book on the field. One page shows the closed mass, the block of men that our horse could not break.",
		"choices": [
			["Copy it", "Your armies can drill the mass. Their columns will stand against horse, but march 3% slower. France loses 2 will.", {"grant": "masses", "will": -2}],
			["Show it to the cavalry", "The army learns where a mass is weak.", {"xp": 0.02}],
			["Send it back with a polite note", "Austria loses 2 will.", {"foe_will": -2}]]},

	# --- Politics ---
	"schill": {"title": "A major leaves Berlin", "chance": 1.0, "fact": true,
		"text": "Major Schill told Berlin he was taking his hussars out to drill. He did not come back. He has called on all Germany to rise against you. Prussia says it knows nothing.",
		"choices": [
			["Send a detachment north", "The Army of Germany gives up 250 recruits for three weeks. They will catch him.", {"recruits": -250, "then": [3, "stralsund"]}],
			["Let the Danes and the Dutch hunt him", "Two times in three, they do. If not, France loses 4 will and Austria gains 3.", {"odds": [0.67, {}, {"will": -4, "foe_will": 3}]}],
			["Offer his men a pardon", "France loses 2 will. The hussars go home.", {"will": -2}]]},
	"stralsund": {"title": "The streets of Stralsund", "chance": 0.0, "fact": true,
		"text": "They caught Schill in Stralsund. He died in the street, sword in hand. Your detachment is on its way back. It asks what to do with his officers.",
		"choices": [
			["Treat them as soldiers", "The army gets its 250 recruits back. Austria loses 2 will.", {"recruits": 250, "foe_will": -2}],
			["Shoot them as rebels", "The army gets its 250 recruits back. France gains 3 will, and Austria gains 4.", {"recruits": 250, "will": 3, "foe_will": 4}]]},
	"pope": {"title": "The Pope's paper", "chance": 0.8, "fact": true,
		"text": "French flags now fly over Rome. In the night, someone has nailed a paper to the church doors. The Pope has cast the Emperor out of the Church. Half of the Army of Italy crosses itself.",
		"choices": [
			["Arrest the Pope", "Italy goes quiet, and the Army of Italy gets 200 recruits. France loses 5 will.", {"recruits": 200, "will": -5}],
			["Tear the papers down", "Half the time, nothing follows. If not, peasants stop the wagons at Treviso for two weeks.", {"odds": [0.5, {}, {"cut": ["treviso", 2]}]}],
			["Let the priests talk", "The Army of Italy loses 200 recruits, who stay at home.", {"recruits": -200}]]},
	"russia": {"title": "An ally in no hurry", "chance": 0.7, "fact": true,
		"text": "The Tsar is your ally. His army has marched into Austrian Galicia at last. It moves as slowly as it can, and it takes care to meet nobody.",
		"choices": [
			["Press the Tsar", "One time in three, each Austrian army loses 250 recruits to the east. If not, France loses 2 will.", {"odds": [0.33, {"foe_recruits": -250}, {"will": -2}]}],
			["Thank him warmly", "Austria loses 2 will, because it cannot be sure of him.", {"foe_will": -2}]]},
	"court": {"title": "Two brothers in Vienna", "chance": 0.6, "fact": false,
		"text": "Archduke Charles never believed in this war. Now he says so at table. His brother the Emperor listens with a face like a shut door.",
		"choices": [
			["Write to Charles", "Half the time, Austria loses 7 will. If not, it gains 3.", {"odds": [0.5, {"foe_will": -7}, {"foe_will": 3}]}],
			["Let them quarrel", "Austria's reforms stand still for three weeks. Austria loses 1 will.", {"delay": [1, 3], "foe_will": -1}]]},
	"marriage": {"title": "A word about a marriage", "chance": 0.7, "fact": false,
		"text": "You hold Vienna. An old diplomat pours the coffee. The Emperor of the French has no heir, he says. The Emperor of Austria has a daughter of seventeen.",
		"choices": [
			["Ask for her hand", "Austria loses 10 will. France loses 4, because Paris loves Josephine.", {"foe_will": -10, "will": -4}],
			["Drink the coffee", "France gains 2 will.", {"will": 2}]]},
	"woods": {"title": "Men in the woods", "chance": 0.7, "fact": false,
		"text": "Whole villages have gone to live in the woods. They took their sons with them. The prefects count empty beds and send you the numbers.",
		"choices": [
			["Send the gendarmes", "The Army of Germany gets 400 recruits. France loses 5 will.", {"recruits": 400, "will": -5}],
			["Pardon all who come back", "The army gets 150 recruits.", {"recruits": 150}],
			["Let them stay", "France gains 3 will.", {"will": 3}]]},
	"signed": {"title": "A court changes sides", "chance": 0.0, "names": "court", "fact": false,
		"text": "The envoy of %s has asked for his passports. His king has signed with Austria. The men who shared our fires last week now stand across the road.",
		"choices": [
			["Remember it", "Its division fights for Austria. Beat Austria back, and the court may return.", {}]]},
	"dresden": {"title": "Austrians near Dresden", "chance": 0.7, "fact": true,
		"text": "An Austrian column has crossed out of Bohemia and is marching on Dresden. The Saxon court is packing its silver. The Saxon division is here on the Danube with you.",
		"choices": [
			["Send men home", "The Saxon division loses 7 men in 100. Saxony trusts you more.", {"thin": 0.07, "trust": {"saxony": 12}}],
			["The war is decided here", "Saxony trusts you much less.", {"trust": {"saxony": -16}}]]},
	"whispers": {"title": "A visitor from Vienna", "chance": 0.8, "names": "court", "fact": false,
		"text": "A gentleman with an Austrian accent has dined twice at the court of %s. He talks of independence and keeps his voice low.",
		"choices": [
			["Pay for a better dinner", "France loses 3 will. The court trusts you more.", {"will": -3, "trust": {"it": 9}}],
			["Open his letters", "Austria loses 3 will. The court trusts you less.", {"trust": {"it": -8}, "foe_will": -3}]]},
	"spoils": {"title": "King Frederick asks for Ulm", "chance": 0.6, "fact": false,
		"text": "King Frederick of Württemberg has written again. His men are bleeding for the Emperor, he says. Ulm lies at his door, and it belongs to Bavaria.",
		"choices": [
			["Give him Ulm", "Württemberg trusts you more for good. Bavaria will not forget it.", {"promise": "wurttemberg"}],
			["Say it can wait", "Württemberg trusts you less.", {"trust": {"wurttemberg": -8}}],
			["Send him a sword of honor", "France loses 3 will. Württemberg trusts you a little more.", {"will": -3, "trust": {"wurttemberg": 6}}]]},
	"prince": {"title": "The Crown Prince's table", "chance": 0.5, "fact": false,
		"text": "Crown Prince Ludwig of Bavaria commands a division for France and hates it. He says so at dinner, in front of French officers.",
		"choices": [
			["Laugh it off", "France loses 1 will. Bavaria trusts you a little more.", {"will": -1, "trust": {"bavaria": 5}}],
			["Report him to Paris", "France gains 2 will. Bavaria trusts you less.", {"will": 2, "trust": {"bavaria": -10}}]]},
	"white_coats": {"title": "White coats in the smoke", "chance": 0.9, "hot": true, "fact": true,
		"text": "The Saxons wear white, and so do the Austrians. In the smoke, men have fired on their own side. The Saxon colonels want an answer.",
		"choices": [
			["Tie a green branch to every hat", "The Saxon division may not march this week. Saxony trusts you more.", {"rest": 1, "trust": {"saxony": 6}}],
			["Such things happen", "Saxony trusts you less.", {"trust": {"saxony": -10}}]]},
	"praise": {"title": "Who won the battle?", "chance": 0.8, "names": "court", "hot": true, "fact": false,
		"text": "The bulletin is ready for Paris. The division from %s fought well, and the draft does not name it.",
		"choices": [
			["Name it in the first line", "The court trusts you more. France loses 2 will, because Paris likes French heroes.", {"trust": {"it": 12}, "will": -2}],
			["Print it as it stands", "France gains 2 will. The court trusts you less.", {"will": 2, "trust": {"it": -8}}]]},

	# --- Austria. The player leads the white coats, so "will" is Austria's here. ---
	"au_tyrol": {"side": 1, "title": "An innkeeper asks for powder", "chance": 1.0, "fact": true,
		"text": "The Tyrol has risen against its Bavarian masters. Andreas Hofer, an innkeeper with a great black beard, leads the peasants. He asks for powder, officers and one kind word from the Emperor.",
		"choices": [
			["Send powder and officers", "Prince Hohenzollern's corps gives up 200 recruits. Innsbruck comes over to you, and the Tyrol stays armed.", {"recruits": -200, "take": "innsbruck", "trust": {"bavaria": -5}}],
			["Send the kind word", "Half the time, Innsbruck comes over to you.", {"odds": [0.5, {"take": "innsbruck"}, {}]}],
			["Tell him to wait", "Bavaria trusts Napoleon less, because you could have done worse. Austria loses 2 will.", {"will": -2, "trust": {"bavaria": -10}}]]},
	"au_landwehr": {"side": 1, "title": "Bakers with muskets", "chance": 0.7, "fact": true,
		"text": "The Landwehr is drilling in every market square. The men are willing. Some of the muskets are older than the men.",
		"choices": [
			["Send them to the corps", "Each of your corps gets 150 recruits. Austria loses 3 will, because the shops are empty.", {"own_recruits": 150, "will": -3}],
			["Drill them first", "In three weeks each corps gets 170 recruits.", {"later": [3, {"own_recruits": 170}]}],
			["Send them home for the harvest", "Austria gains 4 will.", {"will": 4}]]},
	"au_appeal": {"side": 1, "title": "Words for the Germans", "chance": 0.8, "fact": true,
		"text": "Archduke Charles has written an address. It speaks of freedom, and it speaks to all Germans. The printer asks how many copies you want.",
		"choices": [
			["Send it to every village", "All three German courts trust Napoleon less. Austria loses 2 will, because kings dislike such words.", {"trust": {"bavaria": -6, "wurttemberg": -6, "saxony": -6}, "will": -2}],
			["Read it to the army", "This corps learns a little, and Austria gains 2 will.", {"xp": 0.02, "will": 2}]]},
	"au_silver": {"side": 1, "title": "Chests from London", "chance": 0.8, "fact": true,
		"text": "The first British silver has arrived. It is less than London promised and more than Vienna feared. Everyone at court has an idea for it.",
		"choices": [
			["Pay the army", "Each of your corps gets 100 recruits.", {"own_recruits": 100}],
			["Pay the ministers of our neighbors", "All three German courts trust Napoleon less.", {"trust": {"bavaria": -5, "wurttemberg": -9, "saxony": -5}}],
			["Pay the bankers", "Austria gains 4 will.", {"will": 4}]]},
	"au_brothers": {"side": 1, "title": "The Emperor's brother", "chance": 0.7, "fact": false,
		"text": "The generals want to stop and reform. The ministers want to press on. The Emperor Francis has listened to both and agreed with each of them.",
		"choices": [
			["Side with the generals", "The army learns a little. Austria loses 3 will.", {"xp": 0.03, "will": -3}],
			["Side with the ministers", "Austria gains 3 will. This corps is tired this week.", {"will": 3, "tired": 1}]]},
	"au_farms": {"side": 1, "title": "The flour is late", "chance": 0.8, "names": "general", "fact": false,
		"text": "The wagons are stuck two days behind, as usual. The men of %s have started to look at other people's cows.",
		"choices": [
			["Take the cows", "The corps eats for two weeks. France gains 3 will.", {"food": 2, "foe_will": 3}],
			["Pay in paper money", "The corps eats for two weeks. Austria loses 3 will, because everyone knows what the paper is worth.", {"food": 2, "will": -3}],
			["Tell them to be patient", "The corps stays hungry. It learns order.", {"thin": 0.02, "xp": 0.03}]]},
	"au_wounded": {"side": 1, "title": "The monastery", "chance": 0.6, "names": "general", "fact": false,
		"text": "The monks have given up their library to the wounded. General %s has been asked to stay a week and guard the road.",
		"choices": [
			["Guard the road", "The corps may not march this week. Many wounded return to the ranks.", {"rest": 1, "gain": 0.07}],
			["Thank the monks and go", "Nothing changes on the map.", {}]]},
	"au_rain": {"side": 1, "title": "Rain", "chance": 0.45, "names": "town", "fact": false,
		"text": "The rain has found every hole in every tent. The roads round %s have gone under.",
		"choices": [
			["Wait for dry roads", "The corps may not march this week. The men rest.", {"rest": 1, "xp": 0.01}],
			["March in the mud", "The corps is tired this week, and loses 2 men in 100.", {"tired": 1, "thin": 0.02}]]},
	"au_schill": {"side": 1, "title": "Hussars from Berlin", "chance": 1.0, "fact": true,
		"text": "A Prussian major named Schill has ridden out of Berlin with his hussars, to start a war that his king does not want. He has sent you a letter. It is mostly exclamation marks.",
		"choices": [
			["Praise him in every newspaper", "France loses 4 will. Prussia is offended, and Austria loses 1.", {"foe_will": -4, "will": -1}],
			["Send him an officer", "One time in three, North Germany stirs and France loses 9 will. If not, nothing comes of it.", {"odds": [0.33, {"foe_will": -9}, {}]}]]},
	"au_hungary": {"side": 1, "title": "The nobles of Hungary", "chance": 0.8, "fact": true,
		"text": "The Hungarian nobles have mounted for the Emperor, as the old law asks. They have splendid hats. They have not all brought the same kind of sword.",
		"choices": [
			["Send them to the front", "Each of your corps gets 180 recruits. They are proud and raw, and this corps loses a little experience.", {"own_recruits": 180, "xp": -0.03}],
			["Let them guard the depots", "Austria gains 4 will.", {"will": 4}]]},
	"au_court": {"side": 1, "title": "Carriages at night", "chance": 1.0, "fact": false,
		"text": "The French are two marches from Vienna. The court is packing. Forty carriages stand in the yard of the Hofburg, and somebody has asked for forty more.",
		"choices": [
			["Let them go quietly", "Austria loses 3 will.", {"will": -3}],
			["Ask the Emperor to stay", "Half the time he does, and Austria gains 6 will. If not, it loses 7.", {"odds": [0.5, {"will": 6}, {"will": -7}]}],
			["Take the horses for the guns", "The corps gets 150 recruits and good teams. Austria loses 6 will.", {"recruits": 150, "will": -6}]]},
	"au_lost_vienna": {"side": 1, "title": "Shells over Vienna", "chance": 1.0, "fact": true,
		"text": "French howitzers fired on the city at night, and the city gave up. Old Haydn told his servants not to be afraid. The army is still in the field.",
		"choices": [
			["Tell the army the truth", "Austria loses 2 will. The army is angry, and learns.", {"will": -2, "xp": 0.03}],
			["Say that a city is only a city", "Half the time people believe it, and Austria gains 5 will. If not, it loses 5.", {"odds": [0.5, {"will": 5}, {"will": -5}]}]]},
	"au_pope": {"side": 1, "title": "News from Rome", "chance": 0.8, "fact": true,
		"text": "The Pope has cast Napoleon out of the Church. The news has crossed the Alps in a monk's shoe.",
		"choices": [
			["Have it read from every pulpit", "France loses 5 will. Bavaria trusts Napoleon less.", {"foe_will": -5, "trust": {"bavaria": -6}}],
			["Leave God out of it", "Austria gains 2 will.", {"will": 2}]]},
	"au_russia": {"side": 1, "title": "The polite Russians", "chance": 0.7, "fact": true,
		"text": "Russia is at war with you, on paper. Its army has crossed the border of Galicia. Its general has sent a note to say where he will not be next week.",
		"choices": [
			["Leave one regiment to watch", "Each of your corps gets 80 recruits from the east.", {"own_recruits": 80}],
			["Move the whole reserve west", "Two times in three, each corps gets 200 recruits. If not, Austria loses 6 will.", {"odds": [0.67, {"own_recruits": 200}, {"will": -6}]}]]},
	"au_ships": {"side": 1, "title": "Sails in the Channel", "chance": 0.8, "fact": true,
		"text": "London is loading an army onto ships. It will land on the Dutch coast, they say, and it will be the greatest fleet England ever sent out. They have been saying so since May.",
		"choices": [
			["Tell the world it has sailed", "Half the time, France loses 8 will. If not, Austria loses 4.", {"odds": [0.5, {"foe_will": -8}, {"will": -4}]}],
			["Write to London again", "Austria gains 2 will.", {"will": 2}]]},
	"au_envoy": {"side": 1, "title": "A marshal under a white flag", "chance": 1.0, "fact": false,
		"text": "A French marshal has ridden in with a white flag and very clean boots. Napoleon offers peace. You keep all that is yours, and he goes home.",
		"choices": [
			["Sign", "The war ends now, and Austria has won.", {"peace": true}],
			["Ask for the Tyrol and Venice", "Half the time, France loses 12 will. If not, it gains 8.", {"odds": [0.5, {"foe_will": -12}, {"foe_will": 8}]}],
			["Admire his boots and send him back", "Austria loses 3 will. The fighting goes on.", {"will": -3}]]},
	"au_cross": {"side": 1, "title": "The Order of Maria Theresa", "chance": 0.8, "hot": true, "names": "regiment", "fact": false,
		"text": "The whole corps saw what the %s did. The Order of Maria Theresa rewards officers who did well without being told to. The colonel swears that nobody told him anything.",
		"choices": [
			["Give him the cross", "Losses will shake this regiment 8% less, for good.", {"reg": {"marks": {"nerve": 0.92}}}],
			["Ask him to teach the others", "The whole corps learns.", {"xp": 0.03}],
			["Hold a parade in Vienna", "Austria gains 4 will.", {"will": 4}]]},
	"au_flag": {"side": 1, "title": "The flag of Zach", "chance": 0.9, "hot": true, "names": "general", "fact": false,
		"text": "The line was breaking when somebody took up a flag and walked forward with it. By evening the whole army said it was the commander himself. General %s asks what he should write.",
		"choices": [
			["Write that it was the commander", "Austria gains 5 will.", {"will": 5}],
			["Write that it was the men", "The corps learns, and it will not forget.", {"xp": 0.04}]]},
	"au_old_guard": {"side": 1, "title": "The old generals", "chance": 0.45, "hot": true, "names": "reform", "fact": false,
		"text": "Three generals with ninety years of service between them have read about the new reform: %s. They have asked to see the Emperor.",
		"choices": [
			["Insist", "The reform goes on. Austria loses 2 will.", {"will": -2}],
			["Form a committee", "The reform takes two weeks more. Austria gains 2 will.", {"delay": [1, 2], "will": 2}],
			["Let them see a doctor instead", "The reform is ready one week sooner. This corps loses some experience.", {"delay": [1, -1], "xp": -0.03}]]},
	"au_proof": {"side": 1, "title": "The new drill works", "chance": 0.8, "hot": true, "names": "army", "fact": false,
		"text": "%s has won with its new drill. The other corps have sent officers to watch. They pretend that they came for the coffee.",
		"choices": [
			["Lend them the drill sergeants", "One other corps learns one of these reforms at once.", {"spread": true, "xp": -0.01}],
			["Tell the newspapers", "Austria gains 3 will.", {"will": 3}]]},
	"au_rank": {"side": 1, "title": "Who signs first?", "chance": 0.6, "fact": false,
		"text": "Five generals have agreed on a plan. They have not agreed on the order of the signatures. The oldest is 71. The best of them is 46, and he is outside, looking at the enemy.",
		"choices": [
			["Oldest first", "Order rises. The plan leaves tomorrow.", {"temper": 1.0, "will": -1}],
			["Send it unsigned", "Order falls. This corps moves today, and learns something.", {"temper": -1.0, "xp": 0.03}]]},
	"au_beds": {"side": 1, "title": "Eleven hundred wagons", "chance": 0.6, "fact": false,
		"text": "The staff has counted the wagons. One carries a bathtub. Two carry a general's wine, and the general says that it is medicine.",
		"choices": [
			["Leave the furniture here", "Each corps gets 110 drivers as recruits. Order falls.", {"own_recruits": 110, "temper": -1.0}],
			["An army without tents is a mob", "Order rises.", {"temper": 1.0}]]},
	"plunder": {"title": "An army eats", "chance": 0.9, "hot": true, "names": "army", "fact": false,
		"text": "%s has outrun its wagons. The men know what to do. In the next village the geese have already gone quiet.",
		"choices": [
			["Look the other way", "Élan rises. The farmers write to Vienna, and Austria gains 2 will.", {"temper": 1.0, "foe_will": 2}],
			["Pay for the geese", "France loses 2 will. The army gets another week of food.", {"will": -2, "food": 1}]]},
	"soup": {"title": "Nothing happens", "chance": 0.8, "hot": true, "fact": false,
		"text": "The men have cleaned their buttons three times this week. An old grenadier asks a young one if he has come here to see a war. Paris asks the same.",
		"choices": [
			["Hold a review, with music", "Élan rises by 1.5. France loses 2 will for the cost.", {"temper": 1.5, "will": -2}],
			["Give the sergeants a free hand", "This army learns its drill. Nobody sings.", {"xp": 0.04}]]},
	"rivals": {"title": "Two sabers", "chance": 0.6, "names": "general", "fact": false,
		"text": "Two colonels under %s both want the first place in the next attack. They have settled it at dawn, behind a barn. One has a bandage. Both still want it.",
		"choices": [
			["Let the wounded one lead", "Élan rises.", {"temper": 1.0, "thin": 0.01}],
			["Arrest them both", "Élan falls. This army learns some manners.", {"temper": -0.5, "xp": 0.02}]]},
	"au_signed": {"side": 1, "title": "A king changes sides", "chance": 0.0, "names": "court", "fact": false,
		"text": "The envoy of %s has come by the back stairs. His king has signed. The division that marched against you last week now asks where you would like it to stand.",
		"choices": [
			["Welcome them", "Its division is yours to lead. If France recovers, the court may go back.", {}]]},
}


static var _books := {}


## The events of the war on the table.
static func book() -> Dictionary:
	if not _books.has(Wars.id):
		_books[Wars.id] = {"1809": LIST, "1747": Events1747.LIST, "1757": Events1757.LIST}[Wars.id].merged(EventsSiege.LIST)
	return _books[Wars.id]


static func _can(c: Campaign, id: String) -> int:
	if EventsSiege.LIST.has(id):
		return EventsSiege.can(c, id)
	if book()[id].get("side", 0) != c.player:
		return -1
	if book()[id].get("lead", "") != c.lead:
		return -1
	if Wars.id == "1747":
		return Events1747.can(c, id)
	if Wars.id == "1757":
		return Events1757.can(c, id)
	var lead := c.armies.find(c.own_armies(c.player)[0])
	var up: bool = c.armies[lead].at != ""
	match id:
		"au_tyrol":
			return lead if up and c.owner.innsbruck == 0 and c.army_at("innsbruck") == null else -1
		"au_landwehr":
			return lead if c.week >= 1 else -1
		"au_appeal":
			return lead if up and c.week <= 4 and not c.courts.is_empty() else -1
		"au_silver":
			return lead if c.week >= 2 and not c.courts.is_empty() else -1
		"au_brothers":
			return lead if up and c.week >= 3 else -1
		"au_rank":
			return lead if up and c.week >= 2 and Temper.level(c, 1) < 4.5 else -1
		"au_beds":
			return lead if up and c.week >= 3 else -1
		"plunder":
			return _first(c, func(a): return a.lives > 0)
		"soup":
			return lead if up and c.week >= 2 and not c.temper.is_empty() and Temper.level(c, 0) <= 1.0 else -1
		"rivals":
			return lead if up and Temper.level(c, 0) >= 3.0 else -1
		"au_farms":
			return _first(c, func(a): return a.hungry > 0)
		"au_wounded":
			return _first(c, func(a): return a.at != "" and a.strength() < 0.75 and a.regiments.any(func(r): return not r.last.is_empty() and r.last.lost > 60))
		"au_rain":
			return _first(c, func(a): return a.at != "" and a.tired == 0) if c.week in [1, 2, 3, 8, 9] else -1
		"au_schill":
			return lead if c.week >= 3 and c.week <= 6 else -1
		"au_hungary":
			return lead if c.week >= 6 else -1
		"au_court":
			return _first(c, func(a): return a.at != "") if c.owner.vienna == 1 and c.side_armies(0).any(func(a): return a.at != "" and Campaign.distance(a.at, "vienna") <= 2) else -1
		"au_lost_vienna":
			return _first(c, func(a): return a.at != "") if c.owner.vienna == 0 else -1
		"au_pope":
			return lead if c.week >= 9 else -1
		"au_russia":
			return lead if c.week >= 8 else -1
		"au_ships":
			return lead if c.week >= 11 else -1
		"au_envoy":
			return lead if c.will[0] <= 30.0 and c.will[0] > 0.0 else -1
		"au_cross":
			return _first(c, func(a): return _fresh(c, a, true) and _regiment(a, "cross") != "")
		"au_flag":
			return _first(c, func(a): return _fresh(c, a, true) and a.fight.get("stood", false))
		"au_old_guard":
			return lead if not c.decree[1].is_empty() and up else -1
		"au_proof":
			return _first(c, func(a): return _fresh(c, a, true) and _to_spread(c, a) != "")
		"tyrol":
			return 0 if c.week >= 1 and c.owner.innsbruck == 0 and c.army_at("innsbruck") == null else -1
		"class_1810":
			return 0 if c.week >= 2 and c.armies[0].at != "" else -1
		"silver":
			return 1 if c.week >= 2 and c.owner.trieste == 1 and c.armies[1].at != "" else -1
		"farms":
			return _first(c, func(a): return a.hungry > 0)
		"wounded":
			return _first(c, func(a): return a.at != "" and a.strength() < 0.75 and a.regiments.any(func(r): return not r.last.is_empty() and r.last.lost > 60))
		"landwehr":
			return _first(c, func(a): return a.at != "" and c.owner.vienna == 1 and Campaign.distance(a.at, "vienna") <= 2)
		"hungary":
			return 0 if c.owner.vienna == 0 else -1
		"bavaria":
			return 0 if c.week >= 4 and c.owner.munich == 0 and c.armies[0].at != "" else -1
		"rain":
			return _first(c, func(a): return a.at != "" and a.tired == 0) if c.week in [1, 2, 3, 8, 9] else -1
		"quarrel":
			return _first(c, func(a): return a.wins > 0 and a.at != "")
		"cross":
			return _first(c, func(a): return _fresh(c, a, true) and _regiment(a, "cross") != "")
		"eagle":
			return _first(c, func(a): return _fresh(c, a, false) and _regiment(a, "eagle") != "")
		"eagle_back":
			return _first(c, func(a): return _fresh(c, a, true) and _regiment(a, "eagle_back") != "")
		"old_guard":
			return 0 if not c.decree[0].is_empty() and c.armies[0].at != "" else -1
		"proof":
			return _first(c, func(a): return _fresh(c, a, true) and _to_spread(c, a) != "")
		"drill_book":
			return _first(c, func(a): return _fresh(c, a, true))
		"schill":
			return 0 if c.week >= 3 and c.week <= 6 and c.armies[0].at != "" else -1
		"pope":
			return 1 if c.week >= 9 and c.armies[1].at != "" else -1
		"russia":
			return 0 if c.week >= 8 else -1
		"court":
			return 0 if c.will[1] < 60.0 else -1
		"marriage":
			return 0 if c.owner.vienna == 0 and c.will[1] < 55.0 else -1
		"woods":
			return 0 if c.will[0] < 65.0 and c.armies[0].at != "" else -1
		"dresden":
			return _court(c, "saxony") if c.week >= 6 and c.owner.budweis == 1 else -1
		"whispers":
			for k in c.courts:
				if not c.courts[k].left and c.courts[k].trust < 45.0:
					return _court(c, k)
			return -1
		"spoils":
			return _court(c, "wurttemberg") if c.week >= 3 and c.courts.has("wurttemberg") and c.courts.wurttemberg.promise == "" and c.owner.ulm == 0 else -1
		"prince":
			return _court(c, "bavaria") if c.week >= 2 else -1
		"white_coats":
			return _first_ally(c, "saxony", func(a): return a.fight.get("week", -9) == c.week - 1)
		"praise":
			for k in c.courts:
				if _first_ally(c, k, func(a): return _fresh(c, a, true)) >= 0:
					return _court(c, k)
			return -1
		"envoy":
			return 0 if c.will[1] <= 30.0 and c.will[1] > 0.0 else -1
	return -1


## The division of a court that still marches with France, or -1.
static func _court(c: Campaign, id: String) -> int:
	return _first_ally(c, id, func(a): return a.at != "")


static func _first_ally(c: Campaign, id: String, fits: Callable) -> int:
	if not c.courts.has(id) or c.courts[id].left:
		return -1
	var a := Courts.division(c, id)
	return c.armies.find(a) if a and fits.call(a) else -1


static func _first(c: Campaign, fits: Callable) -> int:
	for i in c.armies.size():
		if c.leads(c.armies[i]) and c.armies[i].court == "" and fits.call(c.armies[i]):
			return i
	return -1


## True if the army fought in the week that has just closed, with this result.
static func _fresh(c: Campaign, a: CampaignArmy, won: bool) -> bool:
	return a.at != "" and a.fight.get("week", -9) == c.week - 1 and a.fight.won == won


## The regiment an event is about, or "".
static func _regiment(a: CampaignArmy, id: String) -> String:
	var best := ""
	var top := 0.0
	for r in a.regiments:
		if r.last.is_empty():
			continue
		var x := 0.0
		match id:
			"cross":
				x = r.last.kills - r.last.lost * 0.5 - 60.0
			"eagle":
				# Only regiments of foot lose their eagle here, and only after a hard day.
				x = r.last.lost / float(r.full) - 0.25 if r.arm == Formations.Arm.LINE_INFANTRY else 0.0
			"eagle_back":
				x = float(r.get("eagle", false))
		if x > top:
			top = x
			best = r.name
	return best


## A reform this army has drilled and another army of its state has not, though it could.
static func _to_spread(c: Campaign, a: CampaignArmy) -> String:
	for o in c.own_armies(c.seat()):
		if o != a:
			for id in a.reforms:
				if not id in o.reforms:
					return id
	return ""


## At most one event a week, and each happens once. News from the last battle comes first.
## A story that was promised comes before everything.
static func draw(c: Campaign) -> void:
	for x in c.coming:
		if x[0] <= c.week:
			c.coming.erase(x)
			c.event = {"id": x[1], "army": x[2]}
			return
	var hot := []
	var rest := []
	for id in book():
		if not id in c.seen:
			(hot if book()[id].get("hot", false) else rest).append(id)
	# Politics comes in no fixed order.
	for i in range(rest.size() - 1, 0, -1):
		var j: int = c.rng.randi() % (i + 1)
		var x = rest[i]
		rest[i] = rest[j]
		rest[j] = x
	for id in hot + rest:
		var i := _can(c, id)
		if i >= 0 and c.rng.randf() < book()[id].chance:
			c.event = {"id": id, "army": i, "reg": _regiment(c.armies[i], id.trim_prefix("au_").trim_prefix("hk_").trim_prefix("ff_").trim_prefix("pr_"))}
			c.seen.append(id)
			return


static func text(c: Campaign) -> String:
	var e: Dictionary = book()[c.event.id]
	var a: CampaignArmy = c.armies[c.event.army]
	match e.get("names", ""):
		"general":
			return e.text % a.general.name
		"siege":
			return e.text % EventsSiege.place(c)
		"town":
			return e.text % Campaign.TOWNS[a.at].name
		"army":
			return e.text % a.who()
		"court":
			return e.text % Courts.LIST[a.court if a.court != "" else "bavaria"].name
		"regiment":
			return e.text % c.event.get("reg", a.regiments[0].name)
		"reform":
			return e.text % Reforms.LIST[c.decree[c.seat()].get("id", Reforms.of(c.seat(), c.lead)[0])].name
	return e.text


## Answers the waiting event. Returns what came of it, in words.
static func answer(c: Campaign, choice: int) -> String:
	var e := c.event
	c.event = {}
	return apply(c, book()[e.id].choices[choice][2], c.armies[e.army], e.get("reg", ""))


static func apply(c: Campaign, fx: Dictionary, a: CampaignArmy, reg := "") -> String:
	var said := []
	for k in fx:
		var v = fx[k]
		match k:
			"will", "foe_will":
				var side := c.seat() if k == "will" else 1 - c.player
				c.shift_will(side, v)
				said.append("%s %s %d %s." % [Campaign.LAND[side] if side < 2 else c.home(), "gains" if v > 0 else "loses", absi(v), "will" if side < 2 else c.heart()])
			"recruits":
				a.unplan()
				var n := maxi(v, -a.recruits)
				a.recruits += n
				a.share_out()
				# If the depot is empty, trained men make up the difference.
				if n > v:
					a.thin(float(n - v) / maxi(1, a.men()))
				said.append("%s %s %d %s." % [a.who(), "gets" if v > 0 else "gives up", absi(v), "recruits" if v > 0 else "men"])
			"foe_recruits":
				for x in c.side_armies(1 - c.player):
					x.unplan()
					x.recruits = maxi(0, x.recruits + v)
					x.share_out()
				said.append("Each %s army %s %d recruits." % [Campaign.OF[1 - c.player], "gets" if v > 0 else "loses", absi(v)])
			"own_recruits":
				for x in c.own_armies(c.seat()):
					x.unplan()
					x.recruits = maxi(0, x.recruits + v)
					x.share_out()
				said.append("Each of your %s %s %d recruits." % ["corps" if c.player == 1 and Wars.id == "1809" else "armies", "gets" if v > 0 else "gives up", absi(v)])
			"gain":
				for r in a.regiments:
					r.men = mini(r.full, r.men + int(r.full * v))
				a.unplan()
				a.share_out()
				said.append("Men return to the ranks.")
			"thin":
				a.thin(v)
			"trust":
				for k2 in v:
					var id: String = a.court if k2 == "it" else k2
					if c.courts.has(id) and not c.courts[id].left:
						Courts.remember(c, id, v[k2])
						said.append(("%s trusts you %s." if c.player == 0 else "%s trusts Napoleon %s.") % [Courts.LIST[id].name, "more" if v[k2] > 0 else "less"])
			"promise":
				if c.courts.has(v):
					Courts.act(c, v, "promise")
			"xp":
				for r in a.regiments:
					r.xp = clampf(r.xp + v, 0.1, 0.97)
			"food":
				a.foraged = v
				a.hungry = 0
				said.append("%s eats for %d week%s." % [a.who(), v, "" if v == 1 else "s"])
			"rest":
				a.steps = 2
				said.append("%s stays where it is this week." % a.who())
			"tired":
				a.tired = maxi(a.tired, v)
			"take", "lose":
				var side := c.player if k == "take" else 1 - c.player
				var there := c.army_at(v)
				if c.owner[v] != side and (there == null or there.side == side):
					c.take(v, side)
					said.append("%s is in %s hands." % [Campaign.TOWNS[v].name, Campaign.OF[side]])
					c._tell(said[-1], v)
			"cut":
				c.cut[v[0]] = v[1]
			"odds":
				var luck: bool = c.rng.randf() < v[0]
				said.append(("It works. " if luck else "It fails. ") + apply(c, v[1] if luck else v[2], a, reg))
			"later":
				c.later.append([c.week + v[0], v[1], c.armies.find(a)])
			"then":
				c.coming.append([c.week + v[0], v[1], c.armies.find(a)])
			"reg":
				for r in a.regiments:
					if r.name == reg:
						r.xp = minf(0.97, r.xp + v.get("xp", 0.0))
						r.marks = Leaders.join(r.get("marks", {}), v.get("marks", {}))
						if v.has("eagle"):
							r.eagle = v.eagle
						said.append("The %s will remember it." % reg)
			"delay":
				var d: Dictionary = c.decree[v[0]]
				if not d.is_empty():
					d.left = maxi(0, d.left + v[1])
					if d.left == 0:
						c.grant(v[0], d.id)
			"grant":
				c.grant(0, v)
				said.append("%s: your armies can now drill it." % Reforms.LIST[v].name)
			"spread":
				var id := _to_spread(c, a)
				for o in c.own_armies(c.player):
					if o != a and id != "" and not id in o.reforms:
						o.reforms.append(id)
						said.append("%s has learned: %s." % [o.who(), Reforms.LIST[id].name])
						break
			"share":
				var two := c.own_armies(0)
				for i in 2:
					for id in two[1 - i].reforms:
						if not id in two[i].reforms:
							two[i].reforms.append(id)
			"guard":
				var best := {}
				for x in c.own_armies(c.player):
					for r in x.regiments:
						if best.is_empty() or r.honors.size() * 100000 + r.kills > best.honors.size() * 100000 + best.kills:
							best = r
				best.guard = true
				best.marks = Leaders.join(best.get("marks", {}), {"steel": 1.10, "nerve": 0.88})
			"temper":
				var g := Temper.of(c, c.player)
				Temper.tilt(c, c.player, v)
				if not g.is_empty():
					said.append("%s %s." % [g.gauge, "rises" if v > 0 else "falls"] if Temper.id_of(c.player) != "republic" else "The balance moves toward %s." % ("Orange" if v > 0 else "the regents"))
			"drain":
				c.flooded.clear()
			"kassel":
				said.append(Landgrave.apply(c, v))
			"bank":
				said.append(Banker.apply(c, v))
			"gold" when c.lead != "":
				c.chest().gold = maxi(0, c.chest().gold + v)
				said.append("The chest %s %d,000 %s." % ["gains" if v > 0 else "loses", absi(v), c.coin()])
			"gold":
				c.purse.gold = maxi(0, c.purse.gold + v)
				said.append("The purse %s %d,000 guilders." % ["gains" if v > 0 else "loses", absi(v)])
			"hessians", "british", "truth":
				said.append(Events1747.apply(c, k, v))
			"walls", "stores", "yield", "near":
				said.append(EventsSiege.apply(c, k, v, a))
			"accord", "king", "king_word":
				said.append(Events1757.apply(c, k, v))
			"credit":
				c.purse.credit = clampf(c.purse.credit + v, 0.0, 100.0)
				said.append("Your credit in Frankfurt %s." % ("rises" if v > 0 else "falls"))
			"peace":
				c.seen.append(["peace", "peace_1"][c.player])
	return " ".join(said).strip_edges()
