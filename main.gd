extends Node3D
const PORT := 47770
const BEACON := 47771
const NAMES := ["راننده‌ی کامیونِ جامونده","مسافرِ اتوبوس","چوپانِ پیر","پرستارِ شیفت شب","سربازِ مرخصی","دست‌فروشِ جاده"]
const HINT := {"door":"کرکره / بازجویی","stove":"هیزم بریز","gen":"ژنراتور را راه بینداز","bed":"بخواب","radio":"رادیو"}

var world: Node3D
var player: CharacterBody3D
var cam: Camera3D
var ui: CanvasLayer
var menu: Control
var hud: Control
var panel: PanelContainer
var stats: Label
var sub: Label
var prompt: Button
var ip_edit: LineEdit
var found: Button
var udp := PacketPeerUDP.new()
var avatars := {}
var near := ""
var playing := false
var beacon_t := 0.0
var send_t := 0.0
var stick := Vector2.ZERO
var move_id := -1
var move_from := Vector2.ZERO
var look_id := -1
# وضعیت بازی (فقط میزبان تغییرش می‌دهد)
var S := {"day":1,"left":2,"heat":80,"power":100,"gens":2,"test":"","val":0.0,"n":0,"fakes":0,"open":false,"guest":false,"over":false,"code":0}
var fake := false
var gauge: Control
var seen := 0
var wave := 0
var sfx: Node
var was_open := false
var walked := 0.0
var trauma := 0.0
var shake_on := true
var view: Control
var dot: Label

func _ready() -> void:
	world = preload("res://world.gd").new()
	add_child(world)
	player = CharacterBody3D.new()
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.7
	cs.shape = cap
	cs.position.y = 0.85
	player.add_child(cs)
	cam = Camera3D.new()
	cam.position.y = 1.6
	cam.fov = 70
	player.add_child(cam)
	add_child(player)
	player.position = Vector3(0,0,1.5)
	sfx = preload("res://sfx.gd").new()
	add_child(sfx)
	build_ui()
	udp.bind(BEACON)
	multiplayer.peer_disconnected.connect(func(id):
		if avatars.has(id):
			avatars[id].queue_free()
			avatars.erase(id))
	multiplayer.peer_connected.connect(func(id):
		if multiplayer.is_server(): sync.rpc_id(id, S, "به دکه خوش آمدی."))
	multiplayer.connected_to_server.connect(start)
	multiplayer.connection_failed.connect(func(): found.text = "وصل نشد؛ IP را بررسی کن")
	multiplayer.server_disconnected.connect(func(): get_tree().reload_current_scene())

# ---------- رابط کاربری ----------
func style(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = Color("c9a227")
	s.set_border_width_all(2)
	s.set_corner_radius_all(12)
	s.set_content_margin_all(14)
	return s

func button(t: String, f: Callable, parent: Node) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(260,64)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_stylebox_override("normal", style(Color(0.07,0.09,0.13,0.85)))
	b.add_theme_stylebox_override("hover", style(Color(0.18,0.2,0.27,0.95)))
	b.add_theme_stylebox_override("pressed", style(Color(0.4,0.3,0.1,0.95)))
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	parent.add_child(b)
	return b

func label(t: String, size: int, parent: Node) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

func place(c: Control, preset: int, rect: Rect2) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = rect.position.x
	c.offset_top = rect.position.y
	c.offset_right = rect.end.x
	c.offset_bottom = rect.end.y

func build_ui() -> void:
	var fx := CanvasLayer.new()
	fx.layer = 0
	add_child(fx)
	var rect := ColorRect.new()
	fx.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://retro.gdshader")
	rect.material = sm
	ui = CanvasLayer.new()
	add_child(ui)
	var dim := ColorRect.new()
	dim.color = Color(0.02,0.04,0.09,0.72)
	ui.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu = VBoxContainer.new()
	menu.visibility_changed.connect(func(): dim.visible = menu.visible)
	ui.add_child(menu)
	place(menu, Control.PRESET_CENTER, Rect2(-280,-320,560,640))
	menu.add_theme_constant_override("separation", 14)
	label("Human or Not?", 64, menu)
	label("دکه‌ی گردنه. بیرون یخ می‌زند. هر که در می‌زند آدم نیست.", 22, menu)
	button("ساخت اتاق (میزبان)", host, menu)
	found = button("در حال جست‌وجوی اتاق…", func(): if found.has_meta("ip"): join(found.get_meta("ip")), menu)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "IP میزبان، مثلاً 192.168.1.5"
	ip_edit.custom_minimum_size.y = 56
	menu.add_child(ip_edit)
	button("ورود با IP", func(): join(ip_edit.text.strip_edges()), menu)
	var sh := button("لرزش و سوسو: روشن", func(): shake_on = not shake_on, menu)
	sh.pressed.connect(func(): sh.text = "لرزش و سوسو: " + ("روشن" if shake_on else "خاموش"))
	var logo := TextureRect.new()
	logo.texture = load("res://icon.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui.add_child(logo)
	place(logo, Control.PRESET_CENTER_LEFT, Rect2(60,-140,280,280))
	menu.visibility_changed.connect(func(): logo.visible = menu.visible)
	var by := label("ساخته‌ی TheROMZ52  •  مدل‌ها: KayKit", 18, menu)
	by.modulate = Color(1,1,1,0.6)
	hud = Control.new()
	ui.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	stats = label("", 24, hud)
	place(stats, Control.PRESET_TOP_WIDE, Rect2(20,14,-40,70))
	dot = label("•", 30, hud)
	place(dot, Control.PRESET_CENTER, Rect2(-10,-22,20,44))
	sub = label("", 26, hud)
	place(sub, Control.PRESET_BOTTOM_WIDE, Rect2(330,-150,-660,130))
	prompt = button("", interact, hud)
	place(prompt, Control.PRESET_BOTTOM_RIGHT, Rect2(-310,-240,280,80))
	view = preload("res://face.gd").new()
	var back := CanvasLayer.new()
	back.layer = -1
	add_child(back)
	back.add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gauge = preload("res://gauge.gd").new()
	hud.add_child(gauge)
	place(gauge, Control.PRESET_CENTER_LEFT, Rect2(30,-180,260,330))
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(Color(0.05,0.06,0.09,0.94)))
	hud.add_child(panel)
	place(panel, Control.PRESET_CENTER_RIGHT, Rect2(-330,-290,310,580))
	var v := VBoxContainer.new()
	panel.add_child(v)
	label("پشت در کسی ایستاده…", 28, v)
	button("دماسنج (برق ۸)", func(): act("thermo"), v)
	button("شیشه‌ی سرد (برق ۵)", func(): act("breath"), v)
	button("دست‌هایت را ببینم", func(): act("hands"), v)
	button("از کجا آمدی؟", func(): act("ask"), v)
	button("بیا تو", func(): act("admit"); close_panel(), v)
	button("برو!", func(): act("reject"); close_panel(), v)
	button("بستن", close_panel, v)
	panel.visible = false

func close_panel() -> void:
	panel.visible = false
	capture(true)

func capture(on: bool) -> void:
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE

# ---------- شبکه ----------
func host() -> void:
	var p := ENetMultiplayerPeer.new()
	if p.create_server(PORT, 4) != OK:
		found.text = "پورت در دسترس نیست"
		return
	multiplayer.multiplayer_peer = p
	udp.close()
	udp.set_broadcast_enabled(true)
	udp.set_dest_address("255.255.255.255", BEACON)
	start()
	var ips := Array(IP.get_local_addresses()).filter(func(a): return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))
	say("اتاق ساخته شد. IP: " + " | ".join(ips))
	schedule(25.0)

func join(ip: String) -> void:
	if not ip.is_valid_ip_address():
		ip_edit.placeholder_text = "IP درست نیست"
		return
	var p := ENetMultiplayerPeer.new()
	p.create_client(ip, PORT)
	multiplayer.multiplayer_peer = p

func start() -> void:
	playing = true
	menu.visible = false
	hud.visible = true
	player.position.x = randf_range(-1.5,1.5)
	capture(true)
	refresh()

@rpc("any_peer","unreliable_ordered")
func moved(pos: Vector3, yaw: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not avatars.has(id):
		var a := Node3D.new()
		add_child(a)
		world.figure(a, Color.from_hsv(fmod(id*0.137,1.0),0.5,0.6))
		avatars[id] = a
	avatars[id].position = pos
	avatars[id].rotation.y = yaw + PI

func act(a: String) -> void:
	request.rpc_id(1, a)

# ---------- قوانین (میزبان) ----------
@rpc("any_peer","call_local","reliable")
func request(a: String) -> void:
	if not multiplayer.is_server() or S.over: return
	var id := multiplayer.get_remote_sender_id()
	var at: Vector3 = player.position
	if id > 1:
		if not avatars.has(id): return
		at = avatars[id].position
	var spot: String = a if world.SPOTS.has(a) else "door"
	if Vector2(at.x-world.SPOTS[spot].x, at.z-world.SPOTS[spot].z).length() > 3.0: return
	var msg := ""
	match a:
		"door":
			S.open = not S.open
			msg = "کرکره بالا رفت." if S.open else "کرکره پایین آمد."
		"thermo","breath":
			var cost := 8 if a == "thermo" else 5
			if not (S.guest and S.open) or S.power < cost:
				msg = "برق کافی نیست." if S.power < cost else "الان نمی‌شود."
			else:
				S.power -= cost
				var odd := fake and randf() < 0.8
				S.test = a
				S.n += 1
				if a == "thermo":
					S.val = randf_range(30.5,34.5) if odd else randf_range(34.2,37.2)
					msg = "دماسنج را روی پیشانی‌اش گرفتی…"
				else:
					S.val = randf_range(0.0,0.3) if odd else randf_range(0.45,1.0)
					msg = "شیشه را جلوی دهانش گرفتی…"
		"hands":
			if S.guest and S.open:
				S.hands = true
				msg = "دست‌هایش را جلوی دریچه می‌گیرد."
		"ask":
			if S.guest and S.open:
				var human := ["«ماشینم تو پیچِ دوم گیر کرد.»","«از روستای پایین. بچه‌م منتظره.»","«اتوبوس خراب شد، پیاده اومدم.»"]
				var cold := ["«اتوبوس… هنوز منتظریم.»","«سی‌امِ دی راه افتادم… امروز چندمه؟»","«دفعه‌ی قبل هم همین‌جا در زدم.»"]
				var odd := fake and randf() < 0.7
				msg = NAMES[S.code] + ": " + (cold if odd else human)[randi()%3]
		"admit","reject":
			if S.guest and S.open:
				S.guest = false
				S.open = false
				S.left -= 1
				if a == "admit":
					if fake: S.fakes += 1
					msg = "مهمان وارد شد."
				else: msg = "در را به رویش بستید."
				if S.fakes >= 2:
					S.over = true
					msg = "دو رایم‌وَنت داخل دکه بودند… کسی صبح را ندید."
				elif S.left > 0:
					schedule(randf_range(30,55))
				else: msg += " امروز کسی نمانده؛ بخوابید."
		"stove":
			S.heat = min(100, S.heat+25)
			msg = "آتش جان گرفت."
		"gen":
			if S.gens <= 0: msg = "گازوئیلِ امروز تمام شده."
			else:
				S.gens -= 1
				S.power = min(100, S.power+30)
				msg = "ژنراتور دوباره غرید."
		"radio":
			msg = "…خِش‌خِش… «رایم‌وَنت‌ها سردند. به نفسشان نگاه کنید.»"
		"bed":
			if S.left > 0: msg = "هنوز مهمان در راه است."
			else:
				S.day += 1
				S.heat -= 30
				S.power -= 35
				S.left = randi_range(1,3)
				if S.day > 7:
					S.over = true
					msg = "روز هفتم: برف‌روب رسید. زنده ماندید!"
				elif S.heat <= 0 or S.power <= 0:
					S.over = true
					msg = "دکه در سرما و تاریکی یخ زد."
				else:
					S.gens = 2
					msg = "صبح روز %d. بخاری رو به خاموشی است. بیرون فقط صدای باد می‌آید." % S.day
					schedule(randf_range(45,80))
	sync.rpc(S, msg)

func schedule(delay: float) -> void:
	wave += 1
	var id := wave
	var signs := ["نور چراغی از دور، پشت برف، سوسو می‌زند…", "صدای قدم روی برف… نزدیک می‌شود."]
	await get_tree().create_timer(delay-12).timeout
	for t in signs:
		if id != wave or S.over: return
		sync.rpc(S, t)
		await get_tree().create_timer(6).timeout
	if id == wave: new_guest()

func new_guest() -> void:
	if S.over or S.guest or S.left <= 0: return
	S.guest = true
	fake = randf() < 0.35
	S.code = randi() % NAMES.size()
	S.seed = randi()
	S.hands = false
	for sign in ["red","teeth","frost","nails"]:
		S[sign] = randf() < (0.55 if fake else 0.08)
	sync.rpc(S, "تق… تق… تق! کسی پشت کرکره است.")

@rpc("authority","call_local","reliable")
func sync(state: Dictionary, msg: String) -> void:
	S = state
	if S.open and S.guest and msg.begins_with("کرکره"):
		msg = NAMES[S.code] + ": «تو رو خدا باز کنین، یخ زدم!»"
	if not (S.guest and S.open) and panel.visible: close_panel()
	if S.n != seen:
		seen = S.n
		gauge.show_test(S.test, S.val)
	if not S.guest: gauge.visible = false
	if msg.begins_with("تق"):
		sfx.play("knock", 4)
		scare()
	elif msg.begins_with("صدای قدم"): sfx.play("steps")
	if S.open != was_open:
		was_open = S.open
		sfx.play("shutter", -4)
	say(msg)
	refresh()

func say(t: String) -> void:
	sub.text = t

func scare() -> void:
	trauma = 1.0
	if not shake_on: return
	for l in world.lamps:
		var full: float = 1.3*clampf(S.power/100.0, 0.15, 1.0)
		var t := create_tween()
		for i in 4:
			t.tween_property(l, "light_energy", full*0.15, 0.05)
			t.tween_property(l, "light_energy", full, 0.08)

func _process(d: float) -> void:
	trauma = maxf(0.0, trauma-d*1.2)
	view.visible = panel.visible and S.guest
	view.S = S
	if dot: dot.visible = not view.visible
	var k := trauma*trauma*0.05 if shake_on else 0.0
	cam.h_offset = randf_range(-k,k)
	cam.v_offset = randf_range(-k,k)

func refresh() -> void:
	stats.text = "روز %d از ۷    |    گرما %d    |    برق %d    |    گازوئیل %d" % [S.day, max(S.heat,0), max(S.power,0), S.gens]
	world.guest.visible = S.guest
	create_tween().tween_property(world.shutter, "position:y", 3.9 if S.open else 1.3, 0.7)
	for l in world.lamps:
		l.light_energy = 1.3 * clampf(S.power/100.0, 0.15, 1.0)

# ---------- ورودی و حرکت ----------
func interact() -> void:
	if near == "" or panel.visible: return
	if near == "door" and S.guest:
		if not S.open: act("door")
		panel.visible = true
		capture(false)
	else: act(near)

func look(rel: Vector2) -> void:
	player.rotate_y(-rel.x*0.004)
	cam.rotation.x = clampf(cam.rotation.x - rel.y*0.004, -1.2, 1.2)

func _unhandled_input(e: InputEvent) -> void:
	if not playing or panel.visible: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(e.relative)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E: interact()
		elif e.keycode == KEY_ESCAPE: capture(false)
	elif e is InputEventMouseButton and e.pressed: capture(true)

func _input(e: InputEvent) -> void:
	if not playing: return
	var half := get_viewport().get_visible_rect().size.x/2
	if e is InputEventScreenTouch:
		if e.pressed and e.position.x < half and move_id < 0:
			move_id = e.index
			move_from = e.position
		elif e.pressed and e.position.x >= half and look_id < 0: look_id = e.index
		elif not e.pressed and e.index == move_id:
			move_id = -1
			stick = Vector2.ZERO
		elif not e.pressed and e.index == look_id: look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == move_id: stick = ((e.position-move_from)/90).limit_length(1)
		elif e.index == look_id and not panel.visible: look(e.relative)

func _physics_process(d: float) -> void:
	if not playing:
		while udp.get_available_packet_count() > 0:
			if udp.get_packet().get_string_from_utf8() == "KOOLAK":
				var ip := udp.get_packet_ip()
				found.set_meta("ip", ip)
				found.text = "ورود به اتاق " + ip
		return
	var k := Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)), int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	var m := Vector2.ZERO if panel.visible else (k+stick).limit_length(1)
	var dir := player.basis * Vector3(m.x,0,m.y)
	player.velocity = dir*3.5
	player.move_and_slide()
	player.position.y = 0
	walked += player.velocity.length()*d
	if walked > 1.5:
		walked = 0
		sfx.play("step", -6)
	near = ""
	for n in world.SPOTS:
		var to: Vector3 = world.SPOTS[n] - cam.global_position
		if Vector2(to.x,to.z).length() < 2.2 and (-cam.global_basis.z).dot(to.normalized()) > 0.6:
			near = n
	prompt.visible = near != "" and not panel.visible
	if near != "": prompt.text = "" + HINT[near]
	send_t += d
	if send_t > 0.05:
		send_t = 0
		moved.rpc(player.position, player.rotation.y)
	beacon_t += d
	if beacon_t > 1 and multiplayer.is_server():
		beacon_t = 0
		udp.put_packet("KOOLAK".to_utf8_buffer())
