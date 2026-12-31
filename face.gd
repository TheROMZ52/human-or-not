extends Control
# نمای نزدیک از دریچه؛ چهره‌ها با کد نقاشی می‌شوند و هر مهمان شکل خودش را دارد
var S := {}

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false

func _process(_d: float) -> void:
	if visible: queue_redraw()

func oval(c: Vector2, r: Vector2, col: Color) -> void:
	draw_set_transform(c, 0, r)
	draw_circle(Vector2.ZERO, 1.0, col)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	if not S.has("seed"): return
	var rng := RandomNumberGenerator.new()
	rng.seed = S.seed
	var t := Time.get_ticks_msec()/1000.0
	draw_rect(Rect2(Vector2.ZERO,size), Color("070a10"))
	var u := size.y/720.0
	var c := Vector2(size.x*0.46, size.y*0.45 + sin(t*1.3)*3*u)
	draw_rect(Rect2(c.x-330*u,0,660*u,size.y), Color("131d2e"))
	var skin: Color = [Color("b89a86"),Color("9c7c68"),Color("c4ab98")][rng.randi()%3]
	if S.frost: skin = skin.lerp(Color("93a7b5"),0.45)
	var w := rng.randf_range(130,170)*u
	oval(c+Vector2(0,420*u), Vector2(310,250)*u, Color("1c1a1d"))
	draw_rect(Rect2(c.x-55*u,c.y+130*u,110*u,100*u), skin.darkened(0.35))
	oval(c, Vector2(w*1.22,235*u), Color("241f20")) # کلاه و یقه
	oval(c+Vector2(0,20*u), Vector2(w,205*u), skin)
	oval(c+Vector2(w*0.45,40*u), Vector2(w*0.5,160*u), Color(0,0,0,0.18))
	draw_rect(Rect2(c.x-w*1.1,c.y-215*u,w*2.2,80*u), Color("3a2226"))
	var blink: bool = fmod(t+rng.randf()*3, 5.0) < 0.13 and not S.red
	var gap := rng.randf_range(58,75)*u
	for side in [-1.0,1.0]:
		var e := c+Vector2(side*gap,-35*u+side*rng.randf_range(-4,4)*u)
		oval(e, Vector2(44,30)*u, Color(0.1,0.05,0.07,0.45))
		if blink: draw_line(e-Vector2(30*u,0), e+Vector2(30*u,0), Color("2a1b18"), 4*u)
		else:
			oval(e, Vector2(30,15)*u, Color("d8d4cc"))
			if S.red:
				for i in 5: draw_line(e+Vector2(side*30*u,rng.randf_range(-8,8)*u), e+Vector2(side*rng.randf_range(5,16)*u,rng.randf_range(-6,6)*u), Color("a2221d"), 1.5*u)
			draw_circle(e, 10*u, Color("33251c"))
			draw_circle(e, 4.5*u, Color.BLACK)
			draw_circle(e+Vector2(-3,-3)*u, 2*u, Color.WHITE)
		draw_line(e+Vector2(-36,-30+side*6)*u, e+Vector2(36,-30-side*6)*u, Color("2b1f1a"), 7*u)
		if S.frost:
			for i in 9: draw_line(e+Vector2(-28+i*7,-13)*u, e+Vector2(-30+i*7,-24-rng.randf()*7)*u, Color(0.92,0.96,1,0.85), 2*u)
	draw_polyline(PackedVector2Array([c+Vector2(-6,-20)*u,c+Vector2(-18,55)*u,c+Vector2(10,62)*u]), skin.darkened(0.4), 4*u)
	var mw: float = (105.0 if S.teeth else rng.randf_range(45,62))*u
	var m := c+Vector2(0,115*u)
	if S.teeth:
		oval(m, Vector2(mw,28*u), Color("20090b"))
		for i in 10:
			var x := m.x-mw*0.85+i*mw*0.171
			draw_rect(Rect2(x,m.y-19*u,mw*0.12,17*u), Color("ecebe2"))
			draw_rect(Rect2(x,m.y+1*u,mw*0.12,15*u), Color("dcdacb"))
	else: draw_line(m-Vector2(mw,0), m+Vector2(mw,rng.randf_range(-8,8)*u), Color("4a2522"), 6*u)
	for i in 240: draw_circle(c+Vector2(rng.randf_range(-w,w)*0.7, rng.randf_range(-100,190)*u), rng.randf()*2*u, Color(0,0,0,0.12))
	if S.hands:
		var h := Vector2(c.x-190*u, size.y-110*u)
		oval(h, Vector2(75,90)*u, skin.darkened(0.1))
		for i in 4:
			var tip := h+Vector2(-51+i*34,-165+absf(i-1.5)*20)*u
			draw_line(h+Vector2(-51+i*34,-40)*u, tip, skin, 28*u)
			oval(tip, Vector2(12,18)*u, Color("15120f") if S.nails else Color("b9837a"))
	# قاب دریچه و برف
	for x in [c.x-335*u, c.x+305*u]: draw_rect(Rect2(x,0,30*u,size.y), Color("4a3a1c"))
	for i in 130:
		var p := Vector2(fposmod(i*137.0+t*(90+i%50), size.x), fposmod(i*71.0+t*(40+i%30), size.y))
		draw_circle(p, (1+i%3)*u, Color(1,1,1,0.35))
