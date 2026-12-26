class_name History
extends RefCounted
## What really happened at each place, and the words of people who lived then.
##
## Nothing here is invented. Every quotation was found in a source, and docs/history.md gives the source of each entry.
## Letters from the camp, the Emperor's orders and most events are invented. They never appear in this file.
##
## short: one line for the battle menu. text: the page. words: [the words, who said them, and when].

## The page of the war on the table.
static func war() -> Dictionary:
	match Wars.id:
		"1747": return History1747.CAMPAIGN
		"1757": return History1757.CAMPAIGN
	return CAMPAIGN


static func place(t: String) -> Dictionary:
	match Wars.id:
		"1747": return History1747.PLACES[t]
		"1757": return History1757.PLACES[t]
	return PLACES[t]


const CAMPAIGN := {
	"title": "The spring of 1809",
	"text": ["Austria had lost to Napoleon in 1805. Now part of the French army was tied down in Spain. On 10 April 1809 the Austrians crossed the Inn into Bavaria. They did not declare war first.",
		"Talleyrand had been Napoleon's foreign minister. By 1808 he worked against him in secret. That year he spoke with the Tsar at Erfurt. He later told Metternich, the Austrian ambassador, who wrote it down."],
	"words": [["The liberty of Europe has taken refuge under your banners.", "Archduke Charles to the Austrian army, 6 April 1809"],
		["Sire, what have you come to do here? It is up to you to save Europe and you will only succeed by standing up to Napoleon.", "Talleyrand to Tsar Alexander, 1808, as Metternich reported it"]],
}

const PLACES := {
	"ulm": {"short": "In 1805 an Austrian army of about 25,000 men gave itself up here.",
		"text": ["In October 1805 Napoleon marched round the Austrian army of General Mack and shut it up in Ulm. Mack gave himself up with about 25,000 men.",
			"That same month Talleyrand wrote to Napoleon from Strasbourg. He asked him to spare Austria and make a friend of it. Napoleon took land from Austria instead."],
		"words": [["It's against the Russians that we must fortify Austria today.", "Talleyrand to Napoleon, October 1805"]]},
	"augsburg": {"short": "The French army was to gather here in April 1809. It was not ready.",
		"text": ["The French planned to gather at Augsburg if Austria attacked. Napoleon was still in Paris, and Marshal Berthier held the command. The Austrians came sooner than expected, and the French corps stood far apart.",
			"Napoleon reached Donauwörth on 17 April and took over."],
		"words": [["I greatly desire the arrival of your Majesty.", "Marshal Berthier to Napoleon, 16 April 1809"]]},
	"ingolstadt": {"short": "Napoleon ran the first days of the campaign from here.",
		"text": ["Napoleon came to Ingolstadt on 18 April 1809. Two days later he beat the Austrians at Abensberg, to the east. Their army was cut in two."], "words": []},
	"regensburg": {"short": "Napoleon won at Eckmühl, south of here, and was wounded under these walls.",
		"text": ["On 21 and 22 April 1809 Napoleon beat Archduke Charles at Eckmühl, on the Laber. Charles fell back on Regensburg.",
			"The French stormed the town on 23 April. A shot hit Napoleon in the foot. Charles got his army away over the Danube."], "words": []},
	"landshut": {"short": "French grenadiers took a burning bridge here in 1809.",
		"text": ["On 21 April 1809 the Austrians held Landshut behind the Isar. They set fire to the bridge, but the wood was wet with rain.",
			"General Mouton led the grenadiers of the 17e Ligne across. They did not stop to fire. The town fell just after noon."], "words": []},
	"munich": {"short": "Munich was the capital of Bavaria, an ally of France.",
		"text": ["Bavaria fought on the side of France. It belonged to the Confederation of the Rhine, a league of German states under Napoleon's protection.",
			"Austria hoped that the Germans would rise. The Bavarian army stayed with Napoleon. In the peace of 1809 Bavaria received Salzburg."], "words": []},
	"passau": {"short": "The Inn was the border. The Austrians crossed it on 10 April 1809.",
		"text": ["The Inn meets the Danube at Passau. In 1809 the Inn was the border between Bavaria and Austria. Archduke Charles led his army over it on 10 April, and the war began."], "words": []},
	"innsbruck": {"short": "The Tyrolese fought four battles on the Bergisel in 1809.",
		"text": ["Tyrol had been given to Bavaria in 1805. In April 1809 its farmers rose. They fought four battles on the Bergisel, a hill just south of Innsbruck.",
			"They won in April, in May and in August. They lost on 1 November. Their leader was Andreas Hofer. After the victory in August he governed the free part of Tyrol from Innsbruck."], "words": []},
	"trent": {"short": "The Austrians took Trent on 23 April 1809 and marched on toward Verona.",
		"text": ["The road over the Alps to Italy follows the Adige past Trent. General Chasteler took the town on 23 April 1809. Three days later he stood before Rovereto, on the road to Verona."], "words": []},
	"milan": {"short": "Milan was the capital of Napoleon's kingdom of Italy.",
		"text": ["Napoleon made himself King of Italy in 1805. He left his stepson Eugène in Milan to govern for him. In 1809 he led the army there against the Austrians.",
			"Napoleon gave him advice in 1805. Part of it was about the ground."],
		"words": [["It is possible that you will go to war before you are thirty, and knowledge of the territory is a huge advantage.", "Napoleon to Eugène, Milan, June 1805"]]},
	"verona": {"short": "Armies fought over the heights of Caldiero in 1805 and again in 1809.",
		"text": ["Verona guards the Adige. The heights of Caldiero rise about 15 kilometers to the east. A battle was fought there in 1805.",
			"From 27 to 30 April 1809 Archduke John held the same ground against Eugène. He won there. Eight days later he lost on the Piave."], "words": []},
	"treviso": {"short": "Eugène forced the Piave on 8 May 1809 while the river rose behind him.",
		"text": ["On 8 May 1809 Eugène sent his army over the fords of the Piave. The river rose during the battle and drowned the fords. By the afternoon no more men could cross.",
			"The troops who were over won the battle. The Austrians lost almost 3,900 men and 15 guns."], "words": []},
	"udine": {"short": "Archduke John came this way in April 1809 and beat Eugène at Sacile.",
		"text": ["Archduke John crossed the border into Friuli on 10 April 1809. On 16 April he beat Eugène at Sacile, west of Udine. ",
			"Eugène fell back behind the Adige. By the end of May he had won it all back, and Graz had fallen too."], "words": []},
	"trieste": {"short": "Austria lost Trieste and its whole coast in the peace of 1809.",
		"text": ["Trieste was Austria's great port. In the treaty of 14 October 1809 Austria gave up its harbors on the Adriatic. It had no way to the sea any more."], "words": []},
	"laibach": {"short": "The Austrians fell back here after they lost Italy.",
		"text": ["In May 1809 an Austrian corps under Ignaz Gyulai drew back toward Laibach. Eugène sent General Macdonald after it.",
			"In the peace Austria gave up all of Carniola, and Laibach with it. The town is Ljubljana today."], "words": []},
	"villach": {"short": "A few hundred men held the forts at Malborghetto and Predil for days.",
		"text": ["Two small forts blocked the passes from Italy to Villach. A few hundred border troops held them against Eugène's army from 15 May 1809.",
			"Malborghetto was stormed on 17 May. Captain Hensel, who commanded it, was killed. Predil fell the next day. Its commander and all its men were killed."], "words": []},
	"graz": {"short": "Two French battalions held a cemetery here against a whole corps.",
		"text": ["On 25 June 1809 two battalions of the 84e Ligne marched into Graz. An Austrian corps closed round them. They held the cemetery of St. Leonhard for about 16 hours and then broke out.",
			"Napoleon let the regiment put three words on its colors. The castle hill never fell."],
		"words": [["Un contre dix. (One against ten.)", "On the colors of the 84e Ligne, 1809"]]},
	"salzburg": {"short": "Marshal Lefebvre took Salzburg at the end of April 1809.",
		"text": ["Marshal Lefebvre and his Bavarians took Salzburg at the end of April 1809. From here he marched into Tyrol and beat the Austrians at Wörgl on 13 May.",
			"In the peace Austria had to give Salzburg to Bavaria."], "words": []},
	"linz": {"short": "Masséna stormed the long bridge at Ebersberg, close by, on 3 May 1809.",
		"text": ["On 3 May 1809 the Austrian rear guard held Ebersberg, where a bridge 550 meters long crossed the Traun. Marshal Masséna sent his men straight over it.",
			"He took the place. Each side lost thousands of men. Napoleon was not pleased."],
		"words": [["The stupidity to attack by force this famous position.", "Napoleon to Marshal Lannes, in private, May 1809"]]},
	"budweis": {"short": "An Austrian corps gathered here in May 1809 to strike at Linz.",
		"text": ["General Kolowrat was left to guard Bohemia. He gathered his corps at Budweis on 13 May 1809 and marched on Linz.",
			"On 17 May he attacked the bridgehead there. Württemberg troops held it until Marshal Bernadotte came up. Kolowrat had to go back."], "words": []},
	"krems": {"short": "In 1805 a French division was trapped between the hills and the river near here.",
		"text": ["Dürnstein lies just up the Danube from Krems. On 11 November 1805 the Russians and Austrians trapped a French division there, on the narrow strip between the hills and the river.",
			"The French lost more than 40 men in every 100. At night the rest got away over the Danube."], "words": []},
	"vienna": {"short": "Vienna gave itself up on 13 May 1809, after a night of shells.",
		"text": ["The French reached the suburbs on 10 May 1809. Their howitzers fired into the city through the night of 11 May. Vienna gave itself up on 13 May.",
			"The war was not over. Archduke Charles stood across the Danube. He threw the French back at Aspern on 22 May. Napoleon beat him at Wagram on 6 July."],
		"words": [["What a destructive, disorderly life I see and hear around me, nothing but drums, cannons, and human misery in every form.", "Beethoven, in Vienna, 26 July 1809"]]},
	"brunn": {"short": "The war of 1809 ended in Moravia, with a truce at Znaim.",
		"text": ["After Wagram, Archduke Charles drew back north into Moravia. The French caught up with him at Znaim on 10 July 1809. The fighting stopped the next day, and the truce was signed on 12 July."],
		"words": [["The Austrians had fled but they were not conquered.", "Isaac Coles, back from France, to Thomas Jefferson, 26 July 1809"]]},
	"pressburg": {"short": "Marshal Davout shelled Pressburg in June 1809.",
		"text": ["Pressburg lies down the Danube from Vienna. In June 1809 Marshal Davout ordered his guns to fire on the town. By 26 June whole neighborhoods were destroyed. The town is Bratislava today."], "words": []},
	"raab": {"short": "Eugène beat Archduke John here on 14 June 1809.",
		"text": ["On 14 June 1809 Archduke John stood on the hill of Szabadhegy, behind a marshy brook. A stone farm, Kis-Megyer, held the middle of his line. Eugène attacked and won.",
			"The date was the anniversary of Marengo and of Friedland, two of Napoleon's great victories. The town is Győr today."],
		"words": [["Sire, I hasten to inform Your Majesty that I gave battle today to the Prince Johann.", "Eugène to Napoleon, 14 June 1809"], ["A granddaughter of Marengo and Friedland.", "Napoleon to Eugène, 16 June 1809"]]},
}

## The single battlefields are invented fights on real ground.
const FIELDS := {
	"danube_1809": {"title": "The Danube, summer 1809",
		"text": ["This battle is invented. The real armies met twice on the plain across from Vienna.", "At Aspern on 21 and 22 May 1809 the river broke the French bridges, and Napoleon had to go back. Marshal Lannes was hit there and died nine days later. Napoleon crossed again in July and won at Wagram."],
		"words": [["I am in great grief for the loss of the Duke of Montebello, who died this morning.", "Napoleon to Josephine, on Marshal Lannes, 31 May 1809"]]},
	"piave_1809": {"title": "The Piave, May 1809", "from": "treviso"},
	"laber_1809": {"title": "The Laber, April 1809", "from": "regensburg"},
}


static func field(id: String) -> Dictionary:
	var f: Dictionary = FIELDS[id].duplicate()
	if f.has("from"):
		f.text = ["This battle is invented. The ground and the war are real."] + PLACES[f.from].text
		f.words = PLACES[f.from].words
	return f


## The lines of a page. Quotations stand in quotation marks, with the name below.
static func lines(page: Dictionary) -> Array:
	var out: Array = page.text.duplicate()
	for w in page.words:
		out.append("\"%s\"\n%s" % w)
	return out
