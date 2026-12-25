# National character

Curt asked for nations that play differently in battle, on the map and in the choices. The differences come from history and from the equipment of each army. `sim/temper.gd` and `sim/nations.gd` hold them.

## The gauges

| State | Gauge | Goes up | Goes down | What it does |
|---|---|---|---|---|
| France, 1809 | Élan, 0 to 5 | A battle won, 1. A town worth 3 or more, a half | A week with neither, a quarter | Above 2, regiments hit harder and march faster. At 0 Paris loses 1 will a week |
| Austria, 1809 | Order, 0 to 5 | A quiet week, a half. A battle won on the defense, 1 | A battle lost, 1. A forced march, a half | Above 1, losses shake regiments less. At 0 there are no forced marches |
| The Republic, 1747 | Regents or Orange, -5 to 5 | Your choices | Your choices | Regents bring money and credit. Orange steadies the men |

The player spends the gauge on three acts. The computer uses the bulletin, the Landwehr and the sluices too.

## On the map

- **France pursues and forages.** `Temper.pursues` leaves a victorious attacker one more march. `LIVES` weeks without wagons cost no men.
- **Austria digs in.** `CampaignArmy.dug` counts the weeks. It enters `Campaign.odds` and steadies the defenders in battle. A corps falls back without loss.
- **The Republic floods.** `Campaign.flooded` closes a town to the French for four weeks. Each town can be flooded once, and then pays no taxes.

## In battle

Each side has one word of command, twice in a battle. `Temper.CRIES` lists them. The computer uses them as well. The side's largest body of foot decides which one it gets.

## What the record says

- Austrian 12-pounders [performed about like a French 8-pounder](https://www.napoleon-series.org/military-info/organization/Austria/ArmyStudy/c_AustrianArmyArtillery.html), and the army had more guns for each thousand men.
- The Austrian army [depended on depots, while the French lived off enemy land](https://warhistory.org/2020/05/21/why-the-austrians-lost/?wref=tp). Its rank and file were brave. Its generals were old and liked a defensive line.
- The [Austrian wagon train was large and slow, and many French soldiers of 1809 were recent conscripts](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). The Landwehr carried poor weapons.
- In April and May 1747 the provinces [made William of Orange stadtholder](https://en.wikipedia.org/wiki/Orangist_revolution). The regents lost ground to him.
- The water line was [30 to 60 cm deep, and farmers fought it](https://euro.sites.umassd.edu/files/2017/02/waterfortificationsofthedutchrepublic.pdf). It stopped the French in 1672.

## Our guesses

- Every number, on the gauges and in battle.
- Which towns can be flooded, and for how long. The list follows low ground, not a source.
- The words of command, except that "En avant" and "À la baïonnette" are ordinary French orders.
- The text of the instructions from The Hague and of the new events. The game does not present them as quotations.

## Balance

With the computer on both sides, 240 wars each: France led by the player's stand-in won 97. Austria won 104. The Republic won 163. The Dutch war is the easiest of the three.
