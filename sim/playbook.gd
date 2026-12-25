class_name Playbook
extends RefCounted
## The plays each army knows. A play is data. AICommander carries it out, for the computer and for the player.
##
## posture    how the army behaves: attack, or defend. A defending play lets the enemy come.
## focus      where the main effort goes: "weak" (looks for the weakest sector), "left", "right", "centre"
## shift      how far the whole line slides toward the main effort, as a share of the distance
## pin_back   metres that regiments away from the main effort hang back
## columns    the main effort goes in with the bayonet, in column. Otherwise it fires in line.
## reserve    whether one battalion is held back
## horse      "wings" (one on each flank), "mass" (all together behind the main effort), "hold" (waits to countercharge)
## guns       "free" (each battery picks its ground), "mass" (all together, facing the main effort)
## prep       seconds of gunfire before the foot goes in
## horse_wait seconds before the horse may charge on its own account
## heights    the line forms on the best high ground close by
## echelon    half the regiments step back while the other half cover them
## picture    for the play card. Ours are "foot", "column", "horse" and "guns", at x, y on a sheet 100 wide and 60 high.
##            Each arrow is a list of x, y points. The enemy is at the top.

## The words the player sees for these plans. Change them here and the whole game follows.
## The code keeps the short working name "play".
const ONE := "disposition"
const MANY := "Dispositions"

const BASE := {"posture": "attack", "focus": "weak", "shift": 0.35, "pin_back": 0.0, "columns": false, "reserve": true,
	"horse": "wings", "guns": "free", "prep": 0.0, "horse_wait": 0.0, "heights": false, "echelon": false}

const PLAYS := {
	# France: masses of men, guns and horse, thrown at one point.
	"mixed_order": {"name": "Mixed order", "text": "Columns strike the center. Lines fire on each side.",
		"focus": "centre", "shift": 0.0, "columns": true,
		"picture": [[["foot", 22, 40], ["column", 43, 40], ["column", 57, 40], ["foot", 78, 40], ["horse", 8, 50], ["horse", 92, 50]], [[43, 33, 45, 16], [57, 33, 55, 16], [22, 36, 22, 26], [78, 36, 78, 26]]]},
	"grand_battery": {"name": "Grand battery", "text": "All guns pound one spot. Then the columns go in. Needs open ground.",
		"guns": "mass", "prep": 75.0, "columns": true,
		"picture": [[["guns", 42, 32], ["guns", 58, 32], ["column", 38, 49], ["column", 50, 49], ["column", 62, 49]], [[42, 28, 48, 14], [58, 28, 52, 14], [50, 42, 50, 18]]]},
	"turn_left": {"name": "Turn their right", "text": "Hold the center. Mass on our left and roll them up.",
		"focus": "left", "shift": 0.75, "pin_back": 110.0, "horse": "mass",
		"picture": [[["foot", 22, 38], ["foot", 40, 40], ["foot", 62, 48], ["foot", 82, 50], ["horse", 10, 46]], [[22, 34, 16, 16, 34, 12], [40, 36, 40, 20], [10, 41, 6, 10, 26, 6]]]},
	"turn_right": {"name": "Turn their left", "text": "Hold the center. Mass on our right and roll them up.",
		"focus": "right", "shift": 0.75, "pin_back": 110.0, "horse": "mass",
		"picture": [[["foot", 78, 38], ["foot", 60, 40], ["foot", 38, 48], ["foot", 18, 50], ["horse", 90, 46]], [[78, 34, 84, 16, 66, 12], [60, 36, 60, 20], [90, 41, 94, 10, 74, 6]]]},
	"storm": {"name": "Cavalry storm", "text": "The foot fires first. Then all the horse charges one spot.",
		"horse": "mass", "horse_wait": 70.0, "focus": "weak",
		"picture": [[["foot", 24, 36], ["foot", 76, 36], ["guns", 50, 38], ["horse", 40, 52], ["horse", 60, 52]], [[40, 47, 44, 14], [60, 47, 56, 14], [24, 32, 24, 24], [76, 32, 76, 24]]]},
	"hold": {"name": "Hold the high ground", "text": "Form on the best hill close by and let them come.",
		"posture": "defend", "heights": true, "horse": "hold",
		"picture": [[["foot", 26, 36], ["foot", 50, 33], ["foot", 74, 36], ["guns", 50, 44], ["horse", 14, 52], ["horse", 86, 52]], [[26, 8, 26, 24], [74, 8, 74, 24]]]},
	"fall_back": {"name": "Fall back in turns", "text": "Half step back while half cover them. Then they swap.",
		"posture": "defend", "echelon": true, "horse": "hold", "reserve": false,
		"picture": [[["foot", 20, 26], ["foot", 60, 26], ["foot", 40, 40], ["foot", 80, 40]], [[20, 31, 20, 52], [60, 31, 60, 52]]]},
	# Austria: steady lines, long gunfire, strong ground and a sharp countercharge.
	"general_advance": {"name": "General advance", "text": "The whole line goes forward together and fires.",
		"picture": [[["foot", 20, 40], ["foot", 40, 40], ["foot", 60, 40], ["foot", 80, 40], ["horse", 6, 48], ["horse", 94, 48]], [[20, 36, 20, 20], [40, 36, 40, 20], [60, 36, 60, 20], [80, 36, 80, 20]]]},
	"cannonade": {"name": "Long cannonade", "text": "The guns fire for two minutes. Then the line advances.",
		"prep": 120.0,
		"picture": [[["guns", 25, 32], ["guns", 75, 32], ["foot", 30, 46], ["foot", 50, 46], ["foot", 70, 46]], [[25, 28, 28, 12], [75, 28, 72, 12]]]},
	"strike_wing": {"name": "Strike one wing", "text": "One wing attacks. The other hangs back.",
		"focus": "wing", "shift": 0.5, "pin_back": 80.0,
		"picture": [[["foot", 18, 34], ["foot", 38, 38], ["foot", 60, 46], ["foot", 80, 50], ["horse", 6, 42]], [[18, 30, 20, 12], [38, 34, 34, 14]]]},
	"countercharge": {"name": "Stand and countercharge", "text": "Take the attack in line. Then loose the horse on tired men.",
		"posture": "defend", "horse": "hold",
		"picture": [[["foot", 25, 34], ["foot", 50, 34], ["foot", 75, 34], ["horse", 12, 50], ["horse", 88, 50]], [[50, 8, 50, 24], [12, 45, 10, 22, 32, 16], [88, 45, 90, 22, 68, 16]]]},
}

## Which plays each side knows, by nation. A leader could add to a list, or take from it.
const BOOK := {
	"france": ["mixed_order", "grand_battery", "turn_left", "turn_right", "storm", "hold", "fall_back"],
	"austria": ["general_advance", "cannonade", "strike_wing", "countercharge", "hold", "fall_back"],
}


static func of(side: int) -> Array:
	return BOOK.france if side == 0 else BOOK.austria


static func read(id: String) -> Dictionary:
	return BASE.merged(PLAYS.get(id, {}), true)


## The play that suits the moment. The computer calls it. The player sees it as a suggestion.
static func suggest(c: AICommander, posture: int) -> String:
	var best := ""
	var top := -INF
	for id: String in of(c.side):
		var p := read(id)
		if p.echelon != (posture == AICommander.Posture.WITHDRAW):
			continue
		if not p.echelon and (p.posture == "defend") != (posture == AICommander.Posture.DEFEND):
			continue
		var score := _fit(c, p)
		if id == c.play:
			score += 0.35     # do not change the plan for a small gain
		if score > top:
			top = score
			best = id
	return best


static func _fit(c: AICommander, p: Dictionary) -> float:
	var horse := 0.0
	var guns := 0
	for r in c._mine():
		if r.is_cavalry() and r.state == Regiment.State.STEADY and r.fatigue < 0.5:
			horse += c._power(r)
		elif r.is_artillery():
			guns += 1
	# What we know of them: their horse, and how their strength lies from left to right.
	var foe_horse := 0.0
	var total := 0.0
	var wing := {"left": 0.0, "right": 0.0, "centre": 0.0}
	var lat := c.fwd.orthogonal()
	for id in c.contacts:
		var t := c.battle.unit(id)
		var w := c._power(t)
		total += w
		if t.is_cavalry():
			foe_horse += w
		var x: float = (c.contacts[id].pos - c.anchor).dot(lat)
		wing["left" if x > 130.0 else ("right" if x < -130.0 else "centre")] += w
	total = maxf(total, 1.0)
	var score := 0.0
	if p.focus in wing:
		score += 0.55 - wing[p.focus] / total * 1.3
	elif p.focus == "wing":
		score += 0.45 - minf(wing.left, wing.right) / total * 1.3
	if p.prep > 0.0:
		score += 0.18 * guns if c.battle.time < 240.0 else -0.4
	if p.horse_wait > 0.0:
		score += clampf((horse - foe_horse) / 700.0, -0.6, 0.5)
	if p.horse == "hold" and not p.heights:
		score += 0.25 if horse > foe_horse else -0.1
	if p.heights:
		var at := c.high_ground()
		score += clampf((c.battle.terrain.height(at) - 6.0) / 20.0, -0.2, 0.5)
	return score
