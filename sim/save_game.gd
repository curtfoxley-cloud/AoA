class_name SaveGame
extends RefCounted
## Writes and reads saves. A save holds a battle, a war or a campaign, and the battle that goes with it.
## A save goes to a temporary file first. The last good save is kept as a backup.
## A crash or a dead battery in the middle of a write cannot lose both.

const PATH := "user://battle.sav"
const WAR_PATH := "user://war.sav"
const CAMPAIGN_PATH := "user://campaign.sav"
const VERSION := 1


static func write(b: Battle, path := PATH, war: War = null, campaign: Campaign = null) -> bool:
	var bytes := var_to_bytes({"version": VERSION, "battle": b.to_dict() if b else {}, "war": war.to_dict() if war else {},
		"campaign": campaign.to_dict() if campaign else {}})
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_32(bytes.size())
	f.store_buffer(bytes.duplicate())
	f.store_string(bytes.hex_encode().md5_text())
	f.close()
	if _load(path + ".tmp").is_empty():
		return false
	if FileAccess.file_exists(path) and not _load(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


static func read(path := PATH) -> Battle:
	for p in [path, path + ".bak"]:
		var d := _load(p)
		if not d.is_empty():
			return Battle.from_dict(d.battle) if d.battle else null
	return null


## The war in a save, or null.
static func read_war(path := WAR_PATH) -> War:
	for p in [path, path + ".bak"]:
		var d := _load(p)
		if not d.is_empty():
			return War.from_dict(d.war) if d.get("war", {}) else null
	return null


static func read_campaign(path := CAMPAIGN_PATH) -> Campaign:
	for p in [path, path + ".bak"]:
		var d := _load(p)
		if not d.is_empty():
			return Campaign.from_dict(d.campaign) if d.get("campaign", {}) else null
	return null


static func exists(path := PATH) -> bool:
	return not _load(path).is_empty() or not _load(path + ".bak").is_empty()


static func clear(path := PATH) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


static func _load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 36:
		return {}
	var n := f.get_32()
	if f.get_length() != n + 36:
		return {}
	var bytes := f.get_buffer(n)
	if f.get_buffer(32).get_string_from_ascii() != bytes.hex_encode().md5_text():
		return {}
	var d = bytes_to_var(bytes)
	return d if d is Dictionary and d.get("version") == VERSION else {}
