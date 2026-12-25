# Orders from the Emperor

This page covers Napoleon's orders. The Emperor Francis has twelve of his own. See `austria.md`.

`sim/orders.gd` holds twelve orders on three roads. `Campaign.check_orders()` settles them after each march, battle and week. `view/order_card.gd` draws one order on the tree.

## The shape of it

- Each order opens the next one on its road, and each earns a named reward that lasts for the campaign.
- The player answers an open order: obey by the Emperor's date, promise it sooner, or refuse.
- The deed always earns the reward, promised or not. The promise is a separate stake of will to fight.
- Refusing costs 4 will and earns nothing, but it opens the next order.

This is the twist on a mission tree. The goals are given, but the player decides how much to risk on them.

Reforms got a smaller piece of the same idea. When an army first drills a reform, a soldier writes home. All letters are invented.

## What the orders rest on

The Emperor's words are invented, except the name of one order. Rewards are invented unless the table says so.

| Order | Basis |
|---|---|
| The keys of Vienna | Record: [Vienna fell on 13 May 1809](https://www.historyofwar.org/articles/siege_vienna_1809.html). That the arsenal fell with its guns is from general knowledge, not checked. |
| Through the passes, A harbor for the Emperor | [Eugène's army had taken Udine, Tarvis and Graz by the end of May](https://www.napoleon.org/en/history-of-the-two-empires/articles/1809-austrian-campaign-eugene-de-beauharnais-campaign-in-italy-and-the-battle-of-raab). The game asks for Villach, Laibach and Trieste. |
| The two armies meet | Record: Eugène [joined Napoleon for Wagram](https://www.napoleon.org/en/history-of-the-two-empires/articles/1809-austrian-campaign-eugene-de-beauharnais-campaign-in-italy-and-the-battle-of-raab). |
| A granddaughter of Marengo | Record: Eugène won at Raab on 14 June. [Napoleon called the battle "a granddaughter of Marengo and Friedland"](https://www.napoleon.org/en/history-of-the-two-empires/articles/1809-austrian-campaign-eugene-de-beauharnais-campaign-in-italy-and-the-battle-of-raab). |
| All others | Invented, from the shape of the war. |
