class_name Settings
extends RefCounted
## What the player chose for help, sound and picture. Kept in its own file, apart from the saves.

const PATH := "user://settings.cfg"
const LEVELS := ["off", "low", "medium", "high"]
const LOUD := [0.0, 0.3, 0.6, 1.0]
const PICTURE := ["automatic", "sharp", "fast"]

static var music := 2
static var sounds := 3
static var picture := 0
static var helper := true
static var told: Array = []       # pages of Primer that were shown
static var taught := false        # the player has been in a lesson, or has left it alone


static func read() -> void:
	var f := ConfigFile.new()
	if f.load(PATH) == OK:
		music = clampi(int(f.get_value("sound", "music", music)), 0, 3)
		sounds = clampi(int(f.get_value("sound", "sounds", sounds)), 0, 3)
		picture = clampi(int(f.get_value("picture", "picture", picture)), 0, 2)
		helper = bool(f.get_value("help", "helper", helper))
		told = f.get_value("help", "told", [])
		taught = bool(f.get_value("help", "taught", false))


static func write() -> void:
	var f := ConfigFile.new()
	f.set_value("sound", "music", music)
	f.set_value("sound", "sounds", sounds)
	f.set_value("picture", "picture", picture)
	f.set_value("help", "helper", helper)
	f.set_value("help", "told", told)
	f.set_value("help", "taught", taught)
	f.save(PATH)


static func turn(what: String) -> void:
	match what:
		"music":
			music = (music + 1) % 4
		"sounds":
			sounds = (sounds + 1) % 4
		"picture":
			picture = (picture + 1) % 3
		"helper":
			helper = not helper
			told = []             # turned on again, it explains everything again
	write()
