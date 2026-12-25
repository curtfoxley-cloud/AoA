# Landmarks

`sim/landmarks.gd` holds the great building of each town: its name, and one or two lines about it. `tools/art/landmarks.py` draws it. 23 stand on the map of 1809 and 21 on the map of 1747.

- **On the map** a small picture stands beside the town. `CampaignMap._set_landmarks()` tries places around the town and takes the one that covers the least: names, roads, other towns, and the spots where armies stand.
- **In battle** the town lies behind the holder's line, outside the field. No troops go there, and it does not change the fight. The battle opens with a short look at it. Any press ends the look and also does its own work.
- **On the history page** the picture stands beside its story.

A battlefield's name now ends with the town. Saves from before this change have no town in the name. They open as before, without the town.

Ostend, Tongeren, Hulst, Eindhoven, Venlo, Treviso and Raab have no landmark. No source was read for them.

## How they are drawn

The shapes are simple solids drawn by the same engraving renderer as the soldiers. They give the main masses of each building in the right order and at roughly the right height. They are not measured drawings. Hills are lower and narrower than the real ones, so that they fit.

## Sources

Read in December 2026. Heights and dates in the game come from these pages.

| Town | Source |
|---|---|
| Ulm | [Ulm Minster](https://en.wikipedia.org/wiki/Ulm_Minster). It says the tower had reached about 100 m by 1543. The picture shows it lower and blunt, which is a guess. |
| Augsburg | [Perlachturm](https://en.wikipedia.org/wiki/Perlachturm) |
| Regensburg | [Regensburg Cathedral](https://en.wikipedia.org/wiki/Regensburger_Dom), [Stone Bridge](https://en.wikipedia.org/wiki/Stone_Bridge_(Regensburg)). The middle bridge tower was gone by 1784, so two are drawn. |
| Landshut | [St. Martin's Church](https://en.wikipedia.org/wiki/St._Martin%27s_Church,_Landshut) |
| Munich | [Frauenkirche](https://en.wikipedia.org/wiki/Munich_Frauenkirche) |
| Passau | [Veste Oberhaus](https://en.wikipedia.org/wiki/Veste_Oberhaus) |
| Innsbruck | [Hofkirche](https://en.wikipedia.org/wiki/Hofkirche,_Innsbruck) |
| Trent | [Buonconsiglio Castle](https://en.wikipedia.org/wiki/Buonconsiglio_Castle) |
| Milan | [Milan Cathedral](https://en.wikipedia.org/wiki/Milan_Cathedral) |
| Verona | [Verona Arena](https://en.wikipedia.org/wiki/Verona_Arena) |
| Udine | [Castles of Friuli](https://consorziocastelli.it/castles/udine/udine) |
| Trieste | [Trieste Cathedral](https://en.wikipedia.org/wiki/Trieste_Cathedral) |
| Laibach | [Ljubljana Castle](https://en.wikipedia.org/wiki/Ljubljana_Castle) |
| Graz | [Schlossberg](https://www.wikiwand.com/en/articles/Schlossberg_(Graz)) |
| Salzburg | [Hohensalzburg](https://en.wikipedia.org/wiki/Hohensalzburg_Fortress) |
| Linz | [Pöstlingberg church](https://www.upperaustria.com/en/activities/health-and-wellness/hideaways/oesterreich-poi/detail/401745/poestlingberg-church.html) |
| Budweis | [Black Tower](https://en.wikipedia.org/wiki/Black_Tower_(%C4%8Cesk%C3%A9_Bud%C4%9Bjovice)) |
| Krems | [Göttweig Abbey](https://en.wikipedia.org/wiki/G%C3%B6ttweig_Abbey) |
| Vienna | [St. Stephen's Cathedral](https://en.wikipedia.org/wiki/St._Stephen%27s_Cathedral,_Vienna) |
| Brünn | [Špilberk Castle](https://en.wikipedia.org/wiki/%C5%A0pilberk_Castle) |
| Pressburg | [Bratislava Castle](https://en.wikipedia.org/wiki/Bratislava_Castle) |
| Lille | [Citadel of Lille](https://en.wikipedia.org/wiki/Citadel_of_Lille) |
| Bruges | [Belfry of Bruges](https://en.wikipedia.org/wiki/Belfry_of_Bruges) |
| Ghent | [Belfry of Ghent](https://en.wikipedia.org/wiki/Belfry_of_Ghent). The page does not describe the spire of 1747. Its shape here is a guess. |
| Antwerp | [Cathedral of Our Lady](https://en.wikipedia.org/wiki/Cathedral_of_Our_Lady_(Antwerp)) |
| Brussels | [Town Hall](https://en.wikipedia.org/wiki/Brussels_Town_Hall) |
| Mons | [Belfry of Mons](https://en.wikipedia.org/wiki/Belfry_of_Mons) |
| Leuven | [Town Hall](https://en.wikipedia.org/wiki/Leuven_Town_Hall) |
| Namur | [Citadel of Namur](https://en.wikipedia.org/wiki/Citadel_of_Namur) |
| Liège | [St. Lambert's Cathedral](https://en.wikipedia.org/wiki/Saint_Lambert%27s_Cathedral,_Li%C3%A8ge) |
| Sluis | [Town hall and belfry](https://www.zeeland.com/en/visit/255_en/sluis-town-hall-belfry) |
| Middelburg | [Middelburg Abbey](https://en.wikipedia.org/wiki/Middelburg_Abbey) |
| Bergen op Zoom | [Gertrudiskerk](https://en.wikipedia.org/wiki/Gertrudiskerk) |
| Breda | [Great Church](https://en.wikipedia.org/wiki/Grote_Kerk_(Breda)) |
| Rotterdam | [St. Lawrence's Church](https://en.wikipedia.org/wiki/Grote_of_Sint-Laurenskerk_(Rotterdam)) |
| Den Bosch | [St. John's Cathedral](https://en.wikipedia.org/wiki/St._John%27s_Cathedral_(%27s-Hertogenbosch)). The date of the dome is not known here. |
| Nijmegen | [Valkhof castle](https://en.intonijmegen.com/discover/history/historical-timeline/valkhof-castle) |
| Roermond | [Munsterkerk](https://en.wikipedia.org/wiki/Munsterkerk) |
| Maastricht | [Basilica of St. Servatius](https://en.wikipedia.org/wiki/Basilica_of_Saint_Servatius) |
| Aachen | [Aachen Cathedral](https://en.wikipedia.org/wiki/Aachen_Cathedral) |
| Kassel | [Hercules monument](https://en.wikipedia.org/wiki/Hercules_monument_(Kassel)) |
| Frankfurt | [Frankfurt Cathedral](https://en.wikipedia.org/wiki/Frankfurt_Cathedral) |
| Berlin | [Berlin Palace](https://berliner-schloss.de/en/palace-history/short-architectural-history) |
| Dresden | [Frauenkirche](https://en.wikipedia.org/wiki/Frauenkirche,_Dresden) |
| Breslau | [Cathedral of St. John the Baptist](https://medievalheritage.eu/en/main-page/heritage/poland/wroclaw-st-john-the-baptist-cathedral/) |
| Schweidnitz | [Church of Peace](https://en.wikipedia.org/wiki/Holy_Trinity_Church_of_Peace_in_%C5%9Awidnica) |
| Prague | [Charles Bridge](https://en.wikipedia.org/wiki/Charles_Bridge) |
| Magdeburg | [Cathedral](https://en.wikipedia.org/wiki/Magdeburg_Cathedral) |
| Wittenberg | [All Saints' Church](https://en.wikipedia.org/wiki/All_Saints%27_Church,_Wittenberg) |
| Torgau | [Torgau](https://en.wikipedia.org/wiki/Torgau) |
| Halle | [Market Church](https://en.wikipedia.org/wiki/Marktkirche_Unser_Lieben_Frauen) |
| Leipzig | [St. Thomas Church](https://en.wikipedia.org/wiki/St._Thomas_Church,_Leipzig) |
| Naumburg | [Cathedral](https://en.wikipedia.org/wiki/Naumburg_Cathedral) |
| Bautzen | [Bautzen](https://en.wikipedia.org/wiki/Bautzen) |
| Erfurt | [Cathedral](https://en.wikipedia.org/wiki/Erfurt_Cathedral) |
| Eisenach | [Wartburg](https://en.wikipedia.org/wiki/Wartburg) |
| Bamberg | [Cathedral](https://en.wikipedia.org/wiki/Bamberg_Cathedral) |
| Pilsen | [St. Bartholomew](https://en.wikipedia.org/wiki/Cathedral_of_St._Bartholomew_(Plze%C5%88)) |
| Königgrätz | [Hradec Králové](https://en.wikipedia.org/wiki/Hradec_Kr%C3%A1lov%C3%A9) |
| Olmütz | [Holy Trinity Column](https://en.wikipedia.org/wiki/Holy_Trinity_Column_in_Olomouc) |
| Glatz | [Fortress](https://en.wikipedia.org/wiki/K%C5%82odzko_Fortress) |

Not checked for 1757: the exact shape of most towers and caps, above all at Breslau, Wittenberg, Torgau, Halle and Naumburg, the spires at Erfurt, and that the cathedral of Prague was unfinished (general knowledge). Thirteen towns of 1757 have no landmark yet.

Not checked against a source: the cornerwise towers of Ingolstadt, the free-standing tower at Villach, the red tower of St. John's at Maastricht, and the shape of the Frankfurt tower before 1867.
