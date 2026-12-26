class_name Sound
extends Node
## Small synthesized effects. There are no audio files yet.

const RATE := 22050
var _clips := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	_clips.volley = _make(1.1, func(t, n): return _crackle(t) * n)
	_clips.cannon = _make(1.6, func(t, n): return (n * exp(-t * 9.0) * 0.7 + sin(TAU * 52.0 * t * exp(-t * 0.6)) * exp(-t * 3.2)) * 0.9)
	_clips.clash = _make(0.9, func(t, n): return (n * 0.25 + sin(TAU * 1900.0 * t) * 0.12 * float(int(t * 14.0) % 3 == 0)) * exp(-t * 3.0))
	_clips.order = _make(0.09, func(t, _n): return sin(TAU * 520.0 * t) * exp(-t * 45.0) * 0.5)
	_clips.pick = _make(0.06, func(t, _n): return sin(TAU * 880.0 * t) * exp(-t * 70.0) * 0.45)
	_clips.tap = _make(0.04, func(t, n): return (n * 0.5 + sin(TAU * 300.0 * t)) * exp(-t * 110.0) * 0.5)
	_clips.drop = _make(0.10, func(t, _n): return sin(TAU * 260.0 * t) * exp(-t * 40.0) * 0.45)
	_clips.alarm = _make(0.5, func(t, _n): return sin(TAU * (392.0 if t < 0.22 else 523.0) * t) * 0.3 * exp(-fmod(t, 0.22) * 9.0))
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)


func _crackle(t: float) -> float:
	var v := 0.0
	for i in 9:
		var s := 0.055 * i + 0.03 * sin(i * 9.1)
		if t > s:
			v += exp(-(t - s) * 55.0) * 0.55
	return v


func _make(seconds: float, f: Callable) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	var n := int(seconds * RATE)
	bytes.resize(n * 2)
	var low := 0.0
	for i in n:
		low = lerpf(low, randf_range(-1.0, 1.0), 0.45)
		bytes.encode_s16(i * 2, int(clampf(f.call(i / float(RATE), low * 1.6), -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = bytes
	return w


## distance in metres from the camera's focus. Far sounds are quieter.
func play(clip: String, distance := 0.0) -> void:
	if Settings.sounds == 0:
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _clips[clip]
	p.volume_db = -8.0 - distance * 0.022 + linear_to_db(Settings.LOUD[Settings.sounds])
	p.pitch_scale = randf_range(0.92, 1.08) if clip in ["volley", "cannon", "clash"] else 1.0
	p.play()
