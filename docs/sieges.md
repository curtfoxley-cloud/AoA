# Sieges

`sim/siege.gd` holds the rules. `sim/events_siege.gd` holds six events. The map draws them in `view/campaign_map.gd`, and `view/main.gd` holds the siege sheet.

## The model

- `Siege.FORTS` lists the fortress towns of each war, with a level from 1 to 3.
- A fortress keeps its owner while an enemy army stands in it. `Campaign.sieges[town]` holds the army, the weeks and the bread. `Campaign.walls[town]` runs from 0 to 1. A missing entry means whole walls.
- Each week the heavy guns break part of the walls, if wagons reach the besiegers. Field guns alone do little. Bread falls by one week.
- The garrison will talk when the walls are at 45 or lower, or when the bread is gone. The besieger then grants the honors of war or demands prisoners.
- A storm is possible from the second week. Its chance and its cost follow the walls, the level and the size of the army.
- An army that marches to the relief fights in the siege lines. The besiegers lose the use of hills and valleys there. The garrison makes them weaker.
- A besieged town gives no recruits and no taxes. An army in a siege does not drill.
- The computer weighs a siege by its length, keeps to a siege it has begun, and marches to relieve its own towns.

## From the record

- [Bergen op Zoom, 1747](https://en.wikipedia.org/wiki/Siege_of_Bergen_op_Zoom_(1747)): the French opened trenches in July and stormed the town in September. Then they sacked it. An attack from outside had failed in August.
- [Maastricht, 1748](https://en.wikipedia.org/wiki/Siege_of_Maastricht_(1748)): about three weeks. The garrison left with the honors of war.
- [Olmütz, 1758](https://en.wikipedia.org/wiki/Siege_of_Olomouc): the Prussians gave up after they lost a great wagon train.
- [Raab, 1809](https://www.napoleon.org/en/history-of-the-two-empires/articles/1809-austrian-campaign-eugene-de-beauharnais-campaign-in-italy-and-the-battle-of-raab): the fortress fell ten days after the battle.
- [Graz, 1809](https://en.wikipedia.org/wiki/Battle_of_Graz): the castle hill held out.
- [Breslau and Schweidnitz, 1757](https://en.wikipedia.org/wiki/Battle_of_Breslau_(1757)): both changed hands that autumn.

## Guesses

- The levels, the bread, the weeks and every chance are guesses.
- Three towns stand for forts near them: Udine for Palmanova, Villach for the forts at Malborghetto and Predil, and Erfurt for the Petersberg. This comes from general knowledge. We did not check it.
- The six events and all their words are invented.
- The player cannot lead a storm as a battle yet.

## Tuning

`tools/campaign_balance.gd` prints how many sieges were begun, won and given up.

The computer played both sides after the last change. The player's side won 74 of 160 campaigns as France in 1809, 65 of 160 as Austria, 60 of 96 as the Dutch and 59 of 96 as Prussia. Hesse-Kassel won 48 of 80 and Frankfurt won 36 of 80. To get there, Hesse-Kassel needs 560,000 thalers instead of 500,000, the two corps from Bohemia are smaller if you lead France, and Napoleon brings fewer men if you lead Austria.
