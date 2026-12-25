# Playing Austria

A campaign has a `player`: 0 for France, 1 for Austria. So has a battle. The rules are the same for both sides. The view asks `campaign.player` and `battle.player`, and never assumes France.

## What changes when you lead Austria

- **Austria moves first.** Then `MapCommander` moves the French and the German divisions.
- **Five corps, one commander.** You choose Archduke Charles, Archduke John or an invented general. His two traits touch every corps, so they are small (`Leaders.CHIEFS`). Your regiments get invented colonels.
- **The field turns round.** You look south from the Austrian line. The colors stay: France is blue, Austria is gold.
- **Orders.** The Emperor Francis has a tree of twelve orders of his own, on three roads: Germany, Italy and the Tyrol, and the army.
- **Reforms.** Austria has nine. Four are new. The computer leaves those four alone when it leads Austria.
- **Events.** Austria has 21 of its own.
- **Courts.** You work against France. You can offer land, send silver or speak to a king's people. Each lowers trust in Napoleon, and each has a price. The French computer writes, promises and threatens to hold the kings (`Courts.paris()`). A king who signs with you brings his division.
- **The end.** You win if France's will breaks, or if you hold Vienna at the truce with a will of 40 or more.

## Balance

Two rules exist only in this campaign:
- **Napoleon arrives** in the second week (`ARRIVES`). France gains 10 will, and each French army gains 900 recruits.
- **A blow counts for less** (`STEADY`). A lost battle or town costs France 45% of the usual will, and Austria 75%. Without this, five corps that move first ended most campaigns within six weeks.

Computer against computer, 240 campaigns each:

| Player's side | Won by the player's side |
|---|---|
| Austria, with orders, reforms and courts | 126 |
| Austria, with none of them | 131 |
| France, with orders, reforms and courts | 140 |

The computer picks reforms and dates at random, so orders and reforms do not help it. A player who thinks should gain from them.

## On record

| In the game | Source |
|---|---|
| Austria crossed the border on 10 April 1809. Charles had doubted the war. | [War of the Fifth Coalition](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition) |
| Napoleon took over on 17 April. | See `history.md`, Augsburg |
| Archduke John was 27. He had helped to organize the Tyrol's Landwehr, and he won at Sacile. | [Fondation Napoléon](https://www.napoleon.org/en/history-of-the-two-empires/biographies/habsburg-johann-baptist-joseph-sebastian-erzherzog-of-austria/) |
| Aspern was the first Austrian victory over Napoleon. | [The World of the Habsburgs](https://www.habsburger.net/en/chapter/victor-aspern) |
| Charles's address of April 1809. It was meant for the army, and was later read as a call to the Germans. Some allied rulers disliked it. | [Age of the Sage](https://age-of-the-sage.org/history/address_1809.html) |
| Austria hoped that Germany would rise. | [War of the Fifth Coalition](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition) |
| Hungarian militia fought at Raab. Its hussars soon fled. | [Battle of Raab](https://en.wikipedia.org/wiki/Battle_of_Raab) |
| Shells fell on Vienna, and it gave up on 13 May. | [Siege of Vienna](https://www.historyofwar.org/articles/siege_vienna_1809.html) |
| Haydn told his household not to be frightened. | [Classical Music](https://www.classical-music.com/features/articles/how-napoleon-honoured-haydn-during-his-invasion-of-vienna/) |
| The Russians entered Galicia on 3 June and barely fought. | [War of the Fifth Coalition](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition), [Mark's Russian Military History](https://marksrussianmilitaryhistory.info/Austria1809.html) |
| The Pope's bull of 10 June. | [Napoleon & Empire](https://napoleon-empire.org/en/chronology/chronology-1809.php) |
| The British landed on 30 July. | [War of the Fifth Coalition](https://en.wikipedia.org/wiki/War_of_the_Fifth_Coalition) |
| Schill's ride from Berlin. | [Ferdinand von Schill](https://en.wikipedia.org/wiki/Ferdinand_von_Schill) |
| The third rank could skirmish, but rarely did. | [Napoleon Guide](https://napoleonguide.com/infantry_austria.htm) |
| Charles with the flag of the Zach regiment at Aspern. | [A painting of 1812](https://www.habsburger.net/en/chapter/victor-aspern) shows it. We have not checked whether it happened, so the game treats it as a story the army tells. |

## Our guesses

- Every number.
- The words of the Emperor Francis, all letters and every answer in the events.
- That Austria offered Bavaria the Tyrol, Württemberg Ulm, or Saxony safety for Dresden. No talks of that kind are on record that we know of.
- Bribes of British silver to German ministers. The silver itself is real.
- The traits of the two archdukes. They follow what is known of their work and views.
- The boats on the Danube, the shorter trains and the horses from Hungary, as reforms of 1809.
- The packed court, the peace offer and the monastery.
