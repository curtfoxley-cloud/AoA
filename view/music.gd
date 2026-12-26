class_name Music
extends Node
## Plays one tune at a time and fades between them. Tunes come from tools/music/score.py.
## Each file repeats its first quarter second at the end, so a loop that starts there has no seam.
## In a browser the page plays the tune (web/index.html). The engine would stop the game to decode it.

const LAP := 0.25
const FADE := 1.6
const TUNES := {"1809": ["malbrough", "haydn"], "1747": ["lilliburlero", "lilliburlero"], "1757": ["sanssouci", "sanssouci"]}

var now := ""
var _decks: Array[AudioStreamPlayer] = []
var _on := 0
var _page = null          # the page's own player, in a browser
var _loud := -1.0


func _ready() -> void:
	if OS.has_feature("web"):
		_page = JavaScriptBridge.get_interface("aoaMusic")
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_linear = 0.0
		add_child(p)
		_decks.append(p)


## The tune for a campaign, or for the title if there is none.
static func of(campaign: Campaign) -> String:
	return TUNES[Wars.id][campaign.player] if campaign else "haydn"


func play(tune: String) -> void:
	if tune == now:
		return
	now = tune
	var path := "res://assets/music/%s.mp3" % tune
	if _page:
		_page.play(tune, "" if _page.has(tune) else Marshalls.raw_to_base64((load(path) as AudioStreamMP3).data))
		return
	_on = 1 - _on
	var s: AudioStreamMP3 = load(path)
	s.loop = true
	s.loop_offset = LAP
	_decks[_on].stream = s
	_decks[_on].play()


func _process(dt: float) -> void:
	# In battle the music stays under the guns.
	var want: float = Settings.LOUD[Settings.music] * (0.45 if now == "field" else 0.6)
	if _page:
		if want != _loud:
			_loud = want
			_page.loud(want)
		return
	for i in 2:
		var p := _decks[i]
		p.volume_linear = move_toward(p.volume_linear, want if i == _on else 0.0, dt / FADE)
		if i != _on and p.playing and p.volume_linear <= 0.0:
			p.stop()
