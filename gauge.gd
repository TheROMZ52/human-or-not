extends Control
# نتیجه‌ی تست بدون متن: ستون دماسنج یا بخار روی شیشه
var kind := ""
var target := 0.0
var shown := 0.0
var tw: Tween

func show_test(k: String, v: float) -> void:
	kind = k
	target = v
	shown = 30.0 if k == "thermo" else 0.0
	visible = true
	if tw: tw.kill()
	tw = create_tween()
	tw.tween_property(self, "shown", target, 2.5).set_trans(Tween.TRANS_SINE)

func _ready() -> void:
	visible = false
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05,0.07,0.1,0.9))
	if kind == "thermo":
		var h := remap(shown, 30, 38, 0, 230)
		draw_rect(Rect2(115,30,30,240), Color("dfe8ee"))
		draw_rect(Rect2(121,265-h,18,h), Color("d93a2b"))
		draw_circle(Vector2(130,282), 28, Color("d93a2b"))
		for t in range(30,39):
			var y := 265 - (t-30)*230.0/8
			draw_line(Vector2(146,y), Vector2(166,y), Color.WHITE, 2)
			draw_string(get_theme_default_font(), Vector2(174,y+7), str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	else:
		draw_rect(Rect2(20,30,220,270), Color("1d3350"))
		var puff := shown * (0.85 + 0.15*sin(Time.get_ticks_msec()/350.0))
		for i in 14:
			var p := Vector2(130,170) + Vector2.from_angle(i*2.4) * (i*5.0*puff)
			draw_circle(p, 34*puff, Color(0.85,0.92,1,0.13))
		draw_line(Vector2(45,60), Vector2(100,45), Color(1,1,1,0.4), 3)
