# The Dutch war of 1747

## Why this war

The Dutch Republic, Hesse-Kassel and Frankfurt fit badly into 1809. By then the Republic was a kingdom under Napoleon's brother, Kassel was the capital of another one, and Frankfurt had a prince. All three were alive in the Low Countries in 1747. So the game has a second campaign instead of a false 1809.

## Two wars, one set of rules

`sim/wars.gd` holds everything that differs between the wars: towns, roads, nations, dates, the map picture and the town that decides the end. `Campaign.use()` puts one war on the table. A save names its war. Events, reforms, orders and national characters carry a `war` key, and entries without one belong to 1809.

Side 0 is France in both. The player leads side 1, the Republic with its allies. `tools/art/map.py` draws each map from the same list of towns.

## On record

- France held almost all of the Austrian Netherlands by the spring of 1747. Dutch Flanders fell in April. Saxe won at [Lauffeld](https://en.wikipedia.org/wiki/Battle_of_Lawfeld) on 2 July. Löwendal stormed [Bergen op Zoom](https://en.wikipedia.org/wiki/Siege_of_Bergen_op_Zoom_(1747)) on 18 September.
- The [Orangist revolution](https://en.wikipedia.org/wiki/Orangist_revolution) of April and May 1747 made William of Orange stadtholder of every province.
- The commanders are real: Saxe, Löwendal, Clermont and Contades, and Waldeck, Cumberland, Batthyány and Schwartzenberg.
- Most uniforms follow common accounts. The Dutch coat [changed from grey to blue in the 1740s](https://horseandmusketgaming.blogspot.com/2024/10/the-dutch-are-coming.html), so ours is blue.

## Our guess

- The lists of regiments. Many names are real, and their places in these armies are not checked.
- That one player directs all allied armies. In the real war Cumberland, Waldeck and Batthyány argued.
- The size of the armies. The French start stronger, because they were.
- Where each corps stands on 17 April.
- The numbers behind each national character, and the shape of every battlefield.
- The events. The Orangist riots, the flooded polders, the Russians on the march and the talks at Breda have a real core. The words are ours.

## How it plays

It lasts 22 weeks. The player wins if Maastricht is still held in September and the will of the Republic is 40 or more. France wins if it breaks that will or takes Maastricht.

The computer fought 44 battles of this war against itself. The map's odds expected 25.6 French victories, and there were 22. `tools/campaign_odds.gd -- FIRST COUNT 1747` repeats this.

## Not built yet

- Leading France, Hesse-Kassel or Frankfurt in this war.
- Orders and a mission tree for the Republic.
- Sieges. A fortress is strong ground for now, and nothing more.
