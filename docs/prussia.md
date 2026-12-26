# Prussia, 1757

## Why this war

Frederick fought four great battles in 1757. He won three and lost one, against three different enemies. No other year shows so well what a small drilled army in the middle can do. The campaign runs from 18 April to winter quarters at the end of October.

## How it differs

- **Inner lines.** A second march in one week from one Prussian town to another costs nothing. This is `Temper.inner()`.
- **The King.** `Campaign.king` is the army he rides with. It fights better. A victory gives more will, and a defeat costs more. He can ride to another army once a week.
- **Drill.** The gauge of Prussia starts high and falls with every battle. Quiet weeks bring it back.
- **The oblique order.** The word of command in battle. The foot goes in faster and keeps its order.
- **Accord.** The gauge of the coalition. It rises when the allies win and falls when they lose. At 0 the French and the Army of the Empire stay in camp.
- **Limits.** Half the army is pressed men, so forced marches in enemy country and retreats cost more. The free battalions are poor.
- **Armies that come late.** The French and the Army of the Empire arrive in the summer.

Side 0 is the coalition, and side 1 is Prussia. `"swap": true` in `sim/wars.gd` gives Prussia the blue on the map and in battle.

## On record

- [Reichenberg](https://en.wikipedia.org/wiki/Battle_of_Reichenberg), [Prague](https://en.wikipedia.org/wiki/Battle_of_%C5%A0t%C4%9Brboholy), [Kolin](https://en.wikipedia.org/wiki/Battle_of_Kol%C3%ADn), [Moys](https://en.wikipedia.org/wiki/Battle_of_Moys), [Rossbach](https://warfarehistorynetwork.com/article/frederick-the-great-the-battle-of-rossbach/), [Breslau](https://en.wikipedia.org/wiki/Battle_of_Breslau_(1757)) and [Leuthen](https://en.wikipedia.org/wiki/Battle_of_Leuthen).
- The commanders: Charles of Lorraine, Königsegg, Daun, Arenberg, Soubise and Hildburghausen, and Keith, Moritz, Bevern and Schwerin.
- [The raid on Berlin](https://historynet.com/hussars-at-the-gates-of-berlin/), with the 200,000 thalers and the gloves.
- [The Saxons pressed into the army, and their desertion](https://en.wikipedia.org/wiki/Siege_of_Pirna).
- [The 17,000 Swedes, the Russians in the east, and the march of 274 kilometers in twelve days](https://en.wikipedia.org/wiki/Third_Silesian_War).
- [The disgrace of Prince August Wilhelm after Zittau](https://en.wikipedia.org/wiki/Prince_Augustus_William_of_Prussia).

## From general knowledge, not checked

- The death of the King's mother in June 1757, the money from London, the letters to and from Voltaire, and the attempt to buy Madame de Pompadour.
- Most uniforms. Prussian blue, the mitre caps of the guard, white Austrian coats and red Zieten hussars follow common accounts.
- The joke about coffee and beer soup. The King wrote about it much later, in 1777.
- That the Empire declared war in January 1757, and that Wilhelmine was margravine of Bayreuth.

## Our guess

- Which regiment stood in which army, and how strong each army is. One regiment here stands for many.
- Where each army stands on 18 April.
- All numbers for Drill, Accord and the King.
- The words of every event, order and reform.
- One coat for the whole Army of the Empire. In truth each small state had its own.
- The shape of every battlefield.

## Left out

The Russians and the Swedes appear only in events, because East Prussia and Pomerania are off the map. There are no sieges yet, so Prague falls with the battle.

## Balance

`tools/campaign_balance.gd -- 1 240 prussia` plays whole wars with the computer on both sides. Prussia won 136 of 240. A computer that uses no reforms, plans or acts wins less often. The coalition's regiments are 15% larger for this reason (`Army1757.SIZE`).
