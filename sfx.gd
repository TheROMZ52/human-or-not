extends Node
# همه‌ی صداها داخل کد ساخته می‌شوند
const R := 22050
var bank := {}

func make(sec: float, f: Callable, loop := false) -> AudioStreamWAV:
	var n := int(sec*R)
	var data := PackedByteArray()
	data.resize(n*2)
	for i in n:
		data.encode_s16(i*2, int(clampf(f.call(float(i)/R), -1, 1)*32000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = R
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = n
	return w

func _ready() -> void:
	var st := [0.0, 0.0]
	bank.wind = make(8.0, func(t):
		st[0] += (randf_range(-1,1)-st[0])*(0.035+0.025*sin(TAU*t/4.0))
		st[1] += (st[0]-st[1])*0.25
		return st[1]*(1.6+0.8*sin(TAU*t/8.0))*minf(1.0, minf(t,8.0-t)*4), true)
	bank.knock = make(1.6, func(t):
		var out := 0.0
		for h in [0.0,0.45,0.9]:
			var d: float = t-h
			if d >= 0: out += exp(-d*22)*(sin(TAU*95*d)+randf_range(-0.4,0.4))
		return out*0.9)
	bank.steps = make(3.0, func(t):
		var p := fmod(t, 0.6)
		return randf_range(-1,1)*exp(-p*18)*(0.15+t*0.14))
	bank.step = make(0.18, func(t): return randf_range(-1,1)*exp(-t*35)*0.25)
	bank.shutter = make(0.8, func(t): return (signf(sin(TAU*55*t))*0.2+randf_range(-0.3,0.3))*(0.6+0.4*sin(TAU*18*t))*(1.0-t/0.8))
	play("wind", -8)

func play(k: String, db := 0.0) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = bank[k]
	a.volume_db = db
	add_child(a)
	if k != "wind": a.finished.connect(a.queue_free)
	a.play()
