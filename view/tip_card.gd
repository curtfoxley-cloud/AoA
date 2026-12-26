class_name TipCard
extends Button
## A small card with a head, a few words and the press that answers it. The helper and the lessons speak through it.
## A finger or the mouse can press the card itself.

const WIDE := 340.0

var head := ""
var say := ""
var why := ""
var foot := ""
var tone := Palette.FRANCE
var _born := 0


func _init() -> void:
	focus_mode = FOCUS_NONE
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	flat = true
	hide()


## Returns the height that the words need.
func put(h: String, s: String, w: String, f: String, col: Color) -> float:
	if s != say or h != head:
		_born = Time.get_ticks_msec()
	head = h
	say = s
	why = w
	foot = f
	tone = col
	custom_minimum_size = Vector2(WIDE, _measure())
	size = custom_minimum_size
	queue_redraw()
	return size.y


func _tall_of(s: String, px: int) -> float:
	return get_theme_default_font().get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 30.0, px).y if s != "" else 0.0


func _measure() -> float:
	return 40.0 + _tall_of(say, 21) + (_tall_of(why, 18) + 4.0 if why != "" else 0.0) + (30.0 if foot != "" else 0.0) + 8.0


func _draw() -> void:
	var f := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(Palette.PAPER, 0.96))
	var glow := maxf(0.0, 1.0 - (Time.get_ticks_msec() - _born) / 700.0)
	draw_rect(Rect2(0, 0, size.x, 28), tone.lerp(Color.WHITE, glow * 0.6))
	draw_rect(Rect2(Vector2.ZERO, size), Palette.INK, false, 2.0)
	draw_string(f, Vector2(14, 21), head, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 28, 18, Color.WHITE)
	var y := 36.0
	draw_multiline_string(f, Vector2(14, y + f.get_ascent(21)), say, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 30.0, 21, -1, Palette.INK)
	y += _tall_of(say, 21) + 4.0
	if why != "":
		draw_multiline_string(f, Vector2(14, y + f.get_ascent(18)), why, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 30.0, 18, -1, Palette.INK_SOFT)
		y += _tall_of(why, 18)
	if foot != "":
		draw_string(f, Vector2(14, size.y - 13), foot, HORIZONTAL_ALIGNMENT_LEFT, WIDE - 28, 19, tone.darkened(0.15))
