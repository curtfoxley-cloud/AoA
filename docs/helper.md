# Lessons and the helper

## Lessons

`view/tutor.gd` holds two lessons. A step asks for one thing and goes on only when the game shows that the player did it. The text follows the device in hand.

- **The battle** has ten steps on a small field with no winner (`Battle.drill`). Enemies wait outside until their step. A copy of the battle is kept when a step opens. If the step goes wrong, that copy comes back.
- **The map** has six steps in a real campaign of 1809 with a fixed seed. The player can keep that war at the end.
- A lesson never writes or clears a save until the player keeps the war.

## The helper in battle

`sim/adjutant.gd` extends the computer's own commander, so it sees only what the player's regiments see. It lists what is worth saying, the most pressing first, and shows one tip. It never gives an order by itself.

- Danger comes first: horse that rides at a line, a regiment close to running, guns that stand alone.
- Then come chances: an open flank, a shaken enemy, the nation's command.
- Then comes the plan: which disposition fits, idle guns, flags that nobody guards.
- A tip that nobody takes goes away after 26 seconds of battle and rests for 70.
- Regiments that follow a disposition already have a commander, so the helper speaks only of the plan itself.

## The helper on the map

`sim/staff.gd` asks `MapCommander` what the computer would do with the player's armies, and gives the reason in words. It throws no dice, so asking does not change the campaign. The first press shows a march. The second orders it. Frankfurt has no map advice, because its choices are loans.

## First pages

`view/primer.gd` holds one short page for each paper on the desk. It opens once, before the paper itself. Turning the helper off and on shows the pages again.

## Fair single battles

The Austrians bring one battalion more in a single battle. With the computer on both sides, France won 6 of 48. `Scenarios.FAIR` now thins the Austrian ranks a little. `tools/helper_balance.gd` measures it.
