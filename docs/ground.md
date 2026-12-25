# Ground

`sim/ground.gd` holds the ground at all 25 towns and builds the battlefield from it.

## How it works

- A town has one of four kinds of ground: open fields, heights, a river line or a mountain valley.
- A road that crosses a river or a pass just before the town has its own entry. An army that holds Regensburg fights on the heights against an attack from the west, and behind the Danube against an attack from Budweis.
- The map shows the ground as signs, in the panel, and on each attack arrow.
- `Campaign.odds()` multiplies the holder's power by `worth`.
- The battle uses the same ground. The holder starts in place on it, with two of the three pieces of key ground.
- A battlefield is a short text, `ground:KIND:REGION:HOLDER:SEED`. The same text always builds the same field, so a save holds only the text.

## What the height does in battle

- Musket fire gains 3% for each meter above the target, and loses the same below it. The limit is 25%.
- Close combat gains 5% for each meter, with the same limit.
- Guns gain up to 10%.
- Foot that climbs a slope gets tired and loses order.
- Deep water can be crossed only at a bridge or a ford.

## How the numbers were set

`tools/campaign_odds.gd` fights battles with the computer on both sides, and compares the winners with the odds. Each kind of ground had 36 battles. Heights, river lines and mountain valleys each fit a worth of about 1.20. Open fields are 1.00 by definition.

The same battles show that French regiments beat Austrian ones of equal campaign strength more often than chance. The best fit is about 1.3. `Campaign.SKILL` uses only 1.10, because a higher number let France win most test campaigns. So the odds on the map are a little cautious for France.

36 battles is a small sample. Treat these numbers as rough.

## Record and guess

The rivers, passes and named heights are real places. The shape of each battlefield is invented. Hills, woods, villages and fords are placed by a seed to fit the kind of ground. They are not maps of the real fields.
