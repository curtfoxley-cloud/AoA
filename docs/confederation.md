# The Confederation of the Rhine

`sim/courts.gd` holds three German courts: Bavaria, Württemberg and Saxony. Each lends France one division on the campaign map. The Courts screen is `view/court_card.gd` and `Hud.open_courts()`.

## How it works

- Each court has **trust**, from 0 to 100. `Courts.reasons()` lists what the court has cause to think, with points. The sum is where trust is heading. Trust moves 22% of the way each week.
- The reasons are the treaty, the two sides' will to fight, the levy, promises, towns lost to Austria, recent events, fear and old grudges. The screen shows every one.
- Trust sets what the division does. At 45 or more it obeys. From 28 to 44 it stays on friendly ground and half its recruits stay home. Below 28 it does not march and sends no recruits.
- Below 15 the court talks to Vienna. After two weeks of talks it signs. Its division changes sides where it stands. Bavaria takes Munich with it, unless a French army holds the city.
- A court comes back if France is well ahead, or if a French army holds its capital. That costs will.

What the player can do:
- **Promise land.** Bavaria wants Salzburg. Saxony wants Budweis taken, to shield Dresden. Each promise has a date. Württemberg wants Ulm, which can be given at once, but Ulm belongs to Bavaria.
- **Set the levy.** Light, by treaty or heavy.
- **Ask the Emperor to write.** It costs 4 will.
- **Threaten.** Trust rises for three weeks. After that a grudge stays.

An army with the court's own coats keeps its own character (`sim/nations.gd`), whichever side it fights for. French reforms, orders and recruits do not reach it.

## Balance

Computer against computer, 48 campaigns each:
- A France that talks to the courts won 25. No court left.
- A France that never talks to them, never reforms and answers no orders won 23. A court changed sides in 9 of those campaigns.

## On record

- [Napoleon was protector of the Confederation. Bavaria owed 30,000 men, Saxony 20,000 and Württemberg 12,000](https://en.wikipedia.org/wiki/Confederation_of_the_Rhine).
- [The Bavarian and Württemberg brigades and regiments of April 1809](https://ipfs.aleph.im/ipfs/QmXoypizjW3WknFiJnKLwHCnL72vedxjQkDDP1mXWo6uco/wiki/Abensberg_1809_Order_of_Battle.html).
- [The Saxon corps at Wagram](https://www.wtj.com/games/republique/ob_wagram_fr.htm). Saxon foot wore [white coats and two-cornered hats](https://blundersonthedanube.blogspot.com/2014/09/saxon-napoleonic-line-infantry.html).
- [Austrians took Dresden in 1809](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition). The event builds on this. Its details are ours.
- [Bavaria did change sides, by the Treaty of Ried in October 1813](https://en.wikipedia.org/wiki/Treaty_of_Ried). So a court that leaves in 1809 is invented, but the way it leaves is not.
- [Bavaria gave Ulm to Württemberg in 1810](https://de.wikisource.org/wiki/Grenzvertrag_zwischen_Bayern_und_W%C3%BCrttemberg_von_1810), and [gained land near Salzburg](https://www.muenchenwiki.de/wiki/Pariser_Vertrag_(1810)).

## Our guesses

- Every number: trust, points, dates and levies.
- That the Saxon king asked for Budweis, and all talks with Vienna in 1809.
- The uniforms of Württemberg, the horse and the guns. The Bavarian [blue-grey gun carriages](https://www.baccus6mm.com/_paintingguides/NAP_Bavaria.pdf) have a source. The coat colors of the horses do not.
- The flags are simple versions of state arms, not copies of regimental colors.
- The regiments of the corps of Kolowrat and Bellegarde. We wrote those lists from memory and have not checked them.
