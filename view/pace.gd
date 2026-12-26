class_name Pace
extends Node
## Watches the time each frame takes. If the machine cannot keep up, the field is drawn with fewer points.
## Letters, buttons and the campaign map stay sharp. It never goes back up in a session, so the picture does not flicker.

const SLOW := 1.0 / 42.0      # a frame longer than this is too slow
const SPAN := 90              # frames in one judgment
const SCALES := [1.0, 0.85, 0.7, 0.55]

var step := 0
var _n := 0
var _sum := 0.0


## dt: the true length of the last frame.
func watch(dt: float) -> void:
	if Settings.picture != 0 or dt > 0.5:      # a pause to load is not a slow machine
		return
	_n += 1
	_sum += dt
	if _n < SPAN:
		return
	if _sum / _n > SLOW and step < SCALES.size() - 1:
		step += 1
		apply()
	_n = 0
	_sum = 0.0


func apply() -> void:
	var s: float = [SCALES[step], 1.0, 0.7][Settings.picture]
	get_viewport().scaling_3d_scale = s
	get_viewport().msaa_3d = Viewport.MSAA_2X if s >= 0.85 else Viewport.MSAA_DISABLED
