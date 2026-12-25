# Reforms and national character

`sim/reforms.gd` holds the reforms. `sim/nations.gd` holds how each state's soldiers fight. `sim/campaign.gd` runs the decrees and the drill. The numbers reach a battle through `Regiment.boon()`, as a leader's boons do.

## The shape of it

- The capital decrees a reform. It costs will to fight, sometimes recruits, and one to two weeks. One decree runs at a time.
- An army then drills it. That takes a week in a town with supplies, without a march.
- Every reform has a gain and a price that stays. Two of them rule each other out.
- For three weeks after a lost battle, a decree costs half the will. Nobody defends the old ways then.
- Austria reforms too, by the same rules. It mostly does so after defeats, as it did after 1805.

## Decisions

- **No tree.** No reform opens another, and none is simply better. The brief warns against a tree that only unlocks stronger units.
- **Time is the real price.** An army that drills does not march, and the truce comes after 16 weeks.
- **A reform changes how a regiment fights.** Skirmish school adds a formation. Closed masses let a column stand against horse. Regimental guns fire with each volley.
- **Old saves load.** Missing fields get their defaults.
- **Battles left to a general** use the `power` number of each reform. It is an estimate, not a measurement.

## How each nation fights

| Nation | In the game | The record |
|---|---|---|
| Austria | A steady column is a closed mass, and throws back horse. | [Archduke Charles used the mass in place of the square.](https://napoleonguide.com/infantry_austria.htm) [In 1809 the masses withstood the French cavalry.](https://napolun.com/mirror/napoleonistyka.atspace.com/infantry_tactics_4.htm) |
| Austria | Foot in skirmish order shoots 15% worse. | [The third rank could skirmish, but rarely did.](https://napoleonguide.com/infantry_austria.htm) |
| France | Foot changes formation 12% faster. | Our reading. The French army of these years was known for quick maneuver. |
| France | Losses shake green regiments 8% more. | [Raw conscripts had replaced many veterans, and hurt some units.](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition) |

## What each reform rests on

| Reform | Basis |
|---|---|
| Guns for the regiments | Record: [removed in 1803, ordered back on 24 May and 9 June 1809, two 3-pounders a regiment.](https://www.napoleon.org/histoire-des-2-empires/articles/lartillerie-francaise-dans-la-campagne-de-1809/) The same page says that few regiments had them before the war ended. The game lets you be faster. |
| Skirmish school | Record for the [voltigeur company of 1804](https://en.wikipedia.org/wiki/Voltigeur). A whole regiment in open order is our step. |
| Assault columns | Record: [Macdonald's formation at Wagram, about 8,000 men.](https://napolun.com/mirror/napoleonistyka.atspace.com/infantry_tactics_4.htm) |
| The wagon train | Record: [created on 26 March 1807, after the hired transport failed.](https://theatrum-belli.com/26-mars-1807-creation-de-larme-du-train/?pdf=376134) Its growth in 1809 is our idea. |
| Fire drill, Better gun teams, Remount depots, Officers from the ranks, March battalions | From general knowledge of the period, not checked. The numbers are ours. |
| Closed masses (from an event) | Invented. |
| Backplates | Record for the need: [Austrian cuirassiers wore only a front plate.](https://www.historyofwar.org/articles/weapons_armour_napoleonic.html) A reform in 1809 is invented. |
| Target practice | Record: [the drill book of 1807 asked each man to hit a target.](https://warhistory.org/%40msw/article/napoleonic-era-austrian-army-reform-ii) |
| Guns under one hand | Record: [batteries since 1808.](https://www.napoleon-series.org/military-info/organization/Austria/ArmyStudy/c_AustrianArmyArtillery.html) The next step is ours. |
| Militia in the line | Record for the [Landwehr, which drilled on Sundays.](https://warhistory.org/%40msw/article/napoleonic-era-austrian-army-reform-ii) |
| Younger officers | Invented. The Emperor's question, "Is he a patriot for me?", [is on record.](https://warhistory.org/2017/01/03/napoleonic-era-austrian-army-reform-i/) |
