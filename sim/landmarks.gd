class_name Landmarks
extends RefCounted
## The great building of each town, as it stood in the year of the war. docs/landmarks.md gives the sources.
## The pictures come from tools/art/landmarks.py: landmark_TOWN.png for the battlefield, and one cell of landmarks.png for the map.

const COLUMNS := 8            # cells in a row of landmarks.png
const ROWS := 8
const FAR := 160.0            # metres from the edge of the battlefield to the landmark

## cell: its place in landmarks.png, the same as ORDER in the script. wide: drawn at a smaller scale, because it stands on a hill.
const LIST := {
	"ulm": {"cell": 0, "name": "Ulm Minster", "note": "Work on its great tower had stopped in 1543. The tower had no spire until 1890."},
	"augsburg": {"cell": 1, "name": "The Perlach tower and the town hall", "note": "Elias Holl gave the old watchtower its present shape in the 1610s."},
	"ingolstadt": {"cell": 2, "name": "The Minster of Our Lady", "note": "Its two towers stand cornerwise to the church."},
	"regensburg": {"cell": 3, "wide": true, "name": "The Stone Bridge and the cathedral", "note": "The bridge dates from about 1140. The fighting of 1809 damaged its north tower. The cathedral got its spires only in 1869."},
	"landshut": {"cell": 4, "name": "St. Martin's church", "note": "Its brick tower is about 130 metres high."},
	"munich": {"cell": 5, "name": "The Frauenkirche", "note": "Its two domes date from the 1520s. There was no money for pointed spires."},
	"passau": {"cell": 6, "wide": true, "name": "The Veste Oberhaus", "note": "The prince-bishops built this fortress in 1219. Napoleon used it in his wars against Austria."},
	"innsbruck": {"cell": 7, "name": "The Hofkirche", "note": "It holds the empty tomb of Emperor Maximilian. Andreas Hofer, who led the revolt of 1809, is buried here."},
	"trent": {"cell": 8, "name": "Buonconsiglio castle", "note": "The prince-bishops of Trent lived here until 1803."},
	"milan": {"cell": 9, "name": "Milan Cathedral", "note": "Napoleon ordered the front finished in May 1805. The masons were still at work in 1809."},
	"verona": {"cell": 10, "name": "The Arena", "note": "The Romans built it. Only four arches of its outer ring still stand. Napoleon came to see bull hunts here in 1805 and 1807."},
	"udine": {"cell": 11, "wide": true, "name": "Udine castle", "note": "It took this form in 1517. After Venice fell it served as offices, a fort and a barracks."},
	"trieste": {"cell": 12, "wide": true, "name": "The cathedral of San Giusto", "note": "Two old churches were joined into one in the 14th century. A castle stands beside it."},
	"laibach": {"cell": 13, "wide": true, "name": "Laibach castle", "note": "The French took the town and the castle in 1809. They used it as a barracks and a hospital."},
	"villach": {"cell": 14, "name": "St. Jakob's church", "note": "Its tall tower stands apart in front of the church."},
	"graz": {"cell": 15, "wide": true, "name": "The Schlossberg", "note": "The French blew up this fortress after the peace of 1809. The people of Graz paid to save the clock tower and the bell tower."},
	"salzburg": {"cell": 16, "wide": true, "name": "Hohensalzburg", "note": "Work began in 1077. The fortress gave itself up to the French in 1800 without a fight."},
	"linz": {"cell": 17, "wide": true, "name": "The church on the Pöstlingberg", "note": "Pilgrims climbed the hill to this church. It was finished in 1748."},
	"budweis": {"cell": 18, "name": "The Black Tower", "note": "This bell tower of the 16th century stands by the great square."},
	"krems": {"cell": 19, "wide": true, "name": "Göttweig Abbey", "note": "It burned down in 1718. The monks built it again on a grander scale."},
	"vienna": {"cell": 20, "name": "St. Stephen's cathedral", "note": "The south tower is about 136 metres high. Watchers stood in it during the Turkish sieges of 1529 and 1683. The north tower was never finished."},
	"brunn": {"cell": 21, "wide": true, "name": "The Spielberg", "note": "This fortress was also a prison. Captured French revolutionaries were held here."},
	"pressburg": {"cell": 22, "wide": true, "name": "Pressburg castle", "note": "It was a barracks in 1809, and the French shelled it. Careless soldiers burned it down in 1811."},

	"lille": {"cell": 23, "wide": true, "name": "The citadel", "note": "Vauban built it after the French took Lille in 1667. He called it the queen of citadels."},
	"bruges": {"cell": 24, "name": "The Belfry", "note": "Fire took its wooden spire in 1741. No one ever built it again."},
	"ghent": {"cell": 25, "name": "The Belfry", "note": "A gilded dragon has stood on top since 1377."},
	"antwerp": {"cell": 26, "name": "The Cathedral of Our Lady", "note": "One tower is 123 metres high. The other was given up after a fire in 1533."},
	"brussels": {"cell": 27, "name": "The Town Hall", "note": "French guns burned it out in 1695. The stone walls and the tower of 1455 stood."},
	"mons": {"cell": 28, "name": "The Belfry", "note": "It was built in the 1660s. It is the only Baroque belfry in the country."},
	"leuven": {"cell": 29, "name": "The Town Hall", "note": "It was finished in 1469. Its niches had none of today's 236 statues yet."},
	"namur": {"cell": 30, "wide": true, "name": "The citadel", "note": "It stands where the Sambre meets the Meuse. Vauban made it stronger after the siege of 1692."},
	"liege": {"cell": 31, "name": "The Cathedral of St. Lambert", "note": "Its great tower was 135 metres high. The people of Liège began to pull the cathedral down in 1794. Nothing of it stands today."},
	"sluis": {"cell": 32, "name": "The Belfry", "note": "It is the only belfry in the Netherlands. A wooden man has struck its bell since 1424."},
	"middelburg": {"cell": 33, "name": "The abbey tower", "note": "The lower part is from the 14th century. The top was new in 1712."},
	"bergen": {"cell": 34, "name": "St. Gertrude's church", "note": "French guns burned it out in the siege of 1747. It is drawn here as it stood before."},
	"breda": {"cell": 35, "name": "The Great Church", "note": "Its tower is 97 metres high. The old spire burned in 1694, and this one dates from 1702."},
	"rotterdam": {"cell": 36, "name": "St. Lawrence's church", "note": "Its wooden spire was made of poor wood and came down in 1645. The tower began to lean, and was set straight by 1655."},
	"denbosch": {"cell": 37, "name": "St. John's cathedral", "note": "Fire took the high middle tower in 1584. A dome replaced it."},
	"nijmegen": {"cell": 38, "wide": true, "name": "The Valkhof", "note": "Emperor Frederick Barbarossa rebuilt this palace in 1155. Most of it was pulled down in 1797."},
	"roermond": {"cell": 39, "name": "The Munsterkerk", "note": "It had one small belfry then. Its tall front towers came after 1863."},
	"maastricht": {"cell": 40, "name": "The church of St. Servatius", "note": "A Gothic spire stood between its two old towers from 1556. The red tower beside it belongs to St. John's."},
	"aachen": {"cell": 41, "name": "The cathedral", "note": "Charlemagne built the round chapel. Thirty kings and more were crowned in it."},
	"kassel": {"cell": 42, "wide": true, "name": "The Hercules", "note": "Landgrave Karl set this copper giant over his park. It was finished in 1717."},
	"frankfurt": {"cell": 43, "name": "St. Bartholomew's church", "note": "The electors chose the German emperors here. From 1562 they were crowned here too."},

	"berlin": {"cell": 44, "name": "The royal palace", "note": "Andreas Schlüter made it a Baroque palace from 1699. Its dome came only in 1850. King Frederick preferred Potsdam."},
	"dresden": {"cell": 45, "name": "The Frauenkirche", "note": "The stone church was finished in 1743. In 1760 Frederick's guns fired at it. Witnesses said the balls bounced off the dome."},
	"breslau": {"cell": 46, "name": "The cathedral of St. John", "note": "Its towers got new caps after 1556. A fire took the towers in 1759."},
	"schweidnitz": {"cell": 47, "name": "The Church of Peace", "note": "The Emperor allowed the Protestants one church and made it hard to build. They used wood, clay and straw, and finished in ten months. It holds 7,500 people."},
	"prague": {"cell": 48, "wide": true, "name": "The stone bridge and the castle", "note": "Charles IV began the bridge in 1357. Most of its statues were put up between 1683 and 1714. The cathedral on the hill was still unfinished."},
	"magdeburg": {"cell": 49, "name": "The cathedral", "note": "It took about 300 years to build. A cross went up on the north tower in 1520. Both towers are about 100 metres high."},
	"wittenberg": {"cell": 50, "name": "The castle church", "note": "Luther is buried here. Guns of the Imperial army set it on fire in 1760, and it burned out."},
	"torgau": {"cell": 51, "name": "Hartenfels castle", "note": "The electors of Saxony lived here. Luther opened its chapel in 1544. Bears are kept in the moat."},
	"halle": {"cell": 52, "name": "The market church and the Red Tower", "note": "Four towers and one more gave Halle the name of the city of five towers. Handel was baptized here in 1685."},
	"leipzig": {"cell": 53, "name": "St. Thomas's church", "note": "Johann Sebastian Bach led the music here from 1723 until he died in 1750."},
	"naumburg": {"cell": 54, "name": "The cathedral", "note": "Its founders stand inside in stone. Uta is the most famous of them. The western towers got their roofs only in the 19th century."},
	"bautzen": {"cell": 55, "name": "The Reichenturm", "note": "It leans, and you can still climb it."},
	"erfurt": {"cell": 56, "name": "The cathedral and St. Severus", "note": "Two churches share one hill. The bell Gloriosa was cast in 1497. It weighs more than eleven tons."},
	"eisenach": {"cell": 57, "wide": true, "name": "The Wartburg", "note": "Luther hid here in 1521 and 1522. By 1757 parts of the castle were falling down. Today's great tower was finished in 1859."},
	"bamberg": {"cell": 58, "name": "The cathedral", "note": "A pope and an emperor lie here. The eastern towers were still the lower ones. They were raised after 1766."},
	"pilsen": {"cell": 59, "name": "St. Bartholomew's church", "note": "Its tower is about 102 metres high. A second tower was planned and never finished."},
	"koniggratz": {"cell": 60, "name": "The White Tower", "note": "This bell tower was begun in 1574. It is 72 metres high."},
	"olmutz": {"cell": 61, "name": "The Holy Trinity Column", "note": "It was new. Maria Theresa came to its blessing in 1754. In 1758 the townspeople asked General Keith to spare it from his guns, and he agreed."},
	"glatz": {"cell": 62, "wide": true, "name": "The fortress", "note": "Prussia took the town in 1742 and made the fortress much larger."},
}


static func has(t: String) -> bool:
	return LIST.has(t)


## Where the picture lies in landmarks.png.
static func cell(t: String, sheet: Vector2) -> Rect2:
	var s := sheet / Vector2(COLUMNS, ROWS)
	var n: int = LIST[t].cell
	return Rect2(Vector2(n % COLUMNS, n / COLUMNS) * s, s)
