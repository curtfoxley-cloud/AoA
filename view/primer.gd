class_name Primer
extends RefCounted
## What each paper on the desk is for. In helper mode the page comes up once, before the paper itself opens.

const PAGES := {
	"camp": ["Your camp", "Here you look after one army. Share out recruits, give a regiment a new colonel, and read who has fought well.",
		"New men fill the ranks, but they know little. A regiment full of recruits fights worse for a while."],
	"siege": ["A siege", "You have closed in on a fortress. Each week you choose: keep digging, offer terms, or storm the walls.",
		"Waiting costs time. A storm costs men. Terms cost least, but the garrison must want them."],
	"orders": ["Orders from above", "Your ruler sends goals. Each goal has a reward that lasts, and opens the next goal.",
		"You set the date yourself. A short promise earns more. A broken one costs your country will to fight."],
	"reforms": ["Reforms", "A reform changes how your regiments fight. Each one has a gain and a price.",
		"First you sign it. Then each army must stay a week in a town with supplies to drill it."],
	"courts": ["The courts", "Other rulers lend you their troops, or lend them to your enemy. This page shows what each one thinks and why.",
		"A ruler who trusts his ally sends his men. One who does not keeps them at home, or changes sides."],
	"purse": ["Money", "This page shows your money: what comes in each week and what must go out.",
		"Hired regiments and loans must be paid. Look at the weekly balance before you sign anything."],
	"nation": ["Your nation's own way", "Every nation fights a war in its own way. This page shows the mood of yours, and what makes it rise or fall.",
		"The three acts below use that mood. They are open to no other nation."],
	"fight": ["A battle", "Two armies meet. You can lead your men yourself, or leave the battle to your general.",
		"The odds show how your general would do. If you lead, you can do better or worse. Losses are real either way."],
	"event": ["A decision", "Things happen in a war that no plan foresaw. Each answer shows its price below it.",
		"No answer is simply right. Will is your country's wish to go on. At 0 the war is lost."],
}


static func page(what: String, c: Campaign) -> Array:
	if what == "purse" and c and c.lead == "ff":
		return ["Your bank", "You lend to all sides. Silver keeps their armies in the field, so your money helps decide the war.",
			"Do not let one side win outright. A beaten side does not pay its debts, and a strong one takes your freedom."]
	if what == "purse" and c and not c.kassel.is_empty():
		return ["Your contracts", "Your regiments are your wealth. Here you rent them out, and see who pays and who is late.",
			"Every dead man brings money, but costs patience at home."]
	return PAGES.get(what, [])
