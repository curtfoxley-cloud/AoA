# The purse: hired regiments and loans

`sim/purse.gd` holds the rules. `docs/dutch_war.md` describes the war that uses them.

## One number

The game has no economy, and the brief asks for none. The Dutch Republic has one number: thousands of guilders. Towns and provinces add to it each week. A lost town takes its share with it. The provinces pay the Dutch army and the allies pay their own, so neither shows up in the bills.

The purse buys regiments, recruits and time. It has no sliders.

## Contracts with Hesse-Kassel

- Five regiments are for hire. Each has a price at once (the levy) and a weekly pay. A contract runs for 8 weeks.
- A hired regiment needs a week on the road. An army can take in two.
- Each dead man costs 50 guilders. For every second one the landgrave sends a new man.
- If the pay does not come, the regiment loses heart: losses shake it 18% more. After two unpaid weeks it goes home. The landgrave adds the unpaid sum to his next price.
- A regiment that went home keeps its name, men and experience. It can be hired again.

On record: about 6,000 Hessians served Britain in this war, 6,000 more were rented to Bavaria in 1744, a secret clause kept the two groups apart, and a dead man cost 36 florins ([Hessian troops in 18th-century wars](https://warhistory.org/article/hessen-troops-in-mid-18th-century-wars?amp=0)).

Our guess: the prices, and that the Republic hires Hessians directly. In 1747 most of them were in British pay.

## Loans from Frankfurt

- The bankers trust the Republic from 0 to 100. Trust sets the interest (10, 15 or 25 in 100) and the limit.
- A loan comes back in ten weekly parts. Paying on time raises trust. A missed payment costs 15 trust and 2 will, and the debt grows.
- They do not lend below 35 trust, or when the will of the Republic is below 30.

Our guess: all of it. The Republic borrowed most of its money at home. The loans stand for the part that Frankfurt will play when it can be led.

## Why no tax slider

A war tax brings 90,000 guilders at once and costs 6 will. It can be signed every fourth week. That is a decision, and a slider is not.

## How much it matters

`tools/campaign_balance.gd -- FIRST COUNT dutch` plays whole wars with the computer on both sides. With a sensible paymaster the Republic won 146 of 240. With no hired regiments it won 5 of 240 (`poor`). So the purse decides the war. If that feels too strong, `Army1747.SIZE` and `Purse.HOSTED` are the numbers to change.
