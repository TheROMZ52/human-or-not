extends Node3D
# دکه‌ی بین‌راهی: ۱۶×۱۰ متر، در رو به شمال (-Z)
const SPOTS = {"door":Vector3(0,1.3,-4.8),"stove":Vector3(4,1,1),"gen":Vector3(6.8,0.8,-3.5),"bed":Vector3(-6.6,0.6,2.8),"radio":Vector3(-4,1.35,-0.4)}
var shutter: Node3D
var guest: Node3D
var lamps: Array = []
var fire: OmniLight3D
var grain: NoiseTexture2D

func mat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	if grain == null:
		grain = NoiseTexture2D.new()
		grain.seamless = true
		var nz := FastNoiseLite.new()
		nz.frequency = 0.03
		nz.fractal_octaves = 5
		grain.noise = nz
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.8,0.8,0.8))
		ramp.set_color(1, Color(1.08,1.08,1.08))
		grain.color_ramp = ramp
	if glow == 0:
		m.albedo_texture = grain
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.6,0.6,0.6)
	if glow > 0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

func box(p: Vector3, s: Vector3, c: Color, solid := true, parent: Node3D = self, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = s
	mi.mesh = b
	mi.material_override = mat(c, glow)
	mi.position = p
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = s
		cs.shape = sh
		body.add_child(cs)
		mi.add_child(body)
	return mi

func text(t: String, p: Vector3, size := 64, c := Color("ffd27a"), yaw := 0.0) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://font.ttf")
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = c
	l.position = p
	l.rotation.y = yaw
	add_child(l)

func light(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e
	l.omni_range = r
	add_child(l)
	return l

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101a2b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6a88")
	env.ambient_light_energy = 0.28
	env.fog_enabled = true
	env.fog_light_color = Color("24344f")
	env.fog_density = 0.025
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	we.environment = env
	add_child(we)
	var wood := Color("5b4330")
	var wall := Color("6e675c")
	var metal := Color("4a5058")
	box(Vector3(0,-0.1,0), Vector3(16,0.2,10), Color("3d3129"))
	box(Vector3(0,-0.25,-12), Vector3(40,0.2,14), Color("cfd9e6"))
	box(Vector3(0,3.6,0), Vector3(16,0.2,10), Color("2b2622"), false)
	for x in [-8.0, 8.0]:
		box(Vector3(x,1.75,0), Vector3(0.3,3.5,10), wall)
	box(Vector3(0,1.75,5), Vector3(16,3.5,0.3), wall)
	for x in [-4.6, 4.6]:
		box(Vector3(x,1.75,-5), Vector3(6.8,3.5,0.3), wall)
	box(Vector3(0,3.05,-5), Vector3(2.4,0.9,0.3), wall)
	var stop := box(Vector3(0,1.3,-5.25), Vector3(2.4,2.6,0.05), Color.BLACK) # مانع خروج
	stop.visible = false
	shutter = box(Vector3(0,1.3,-4.95), Vector3(2.4,2.6,0.1), metal)
	for i in 8:
		box(Vector3(0,-1.1+i*0.32,0.07), Vector3(2.4,0.04,0.03), Color("2d3238"), false, shutter)
	for x in [-1.3, 1.3]:
		box(Vector3(x,1.35,-4.8), Vector3(0.18,2.7,0.15), Color("c9a227"), false)
	text("چای‌خانه و سوپریِ گردنه", Vector3(0,3.1,-4.8), 72)
	# پیشخوان، رادیو، فانوس
	box(Vector3(-4,0.55,0), Vector3(1,1.1,3.6), wood)
	box(Vector3(-4,1.13,0), Vector3(1.2,0.07,3.8), Color("8a6a48"), false)
	box(Vector3(-4,1.33,-0.4), Vector3(0.3,0.32,0.55), Color("222222"), false)
	box(Vector3(-3.84,1.37,-0.4), Vector3(0.02,0.1,0.3), Color("59ff9a"), false, self, 1.5)
	box(Vector3(-4,1.3,1.1), Vector3(0.18,0.28,0.18), Color("ffb347"), false, self, 2.0)
	# قفسه‌های خالی با چند کنسرو
	for x in [-4.5,-1.5,1.5,4.5]:
		for y in [0.5,1.2,1.9]:
			box(Vector3(x,y,4.5), Vector3(2.4,0.07,0.6), wood)
		for dx in [-1.2,1.2]:
			box(Vector3(x+dx,1.05,4.5), Vector3(0.08,2.1,0.6), wood)
	for p in [Vector3(-5,0.66,4.5),Vector3(-4.7,0.66,4.5),Vector3(1,1.36,4.5),Vector3(4.9,2.06,4.5)]:
		box(p, Vector3(0.18,0.26,0.18), Color("a33b2f"), false)
	# بخاری
	box(Vector3(4,0.5,1), Vector3(0.9,1,0.7), Color("26211f"))
	box(Vector3(4,0.45,0.63), Vector3(0.5,0.35,0.04), Color("ff6a1a"), false, self, 3.0)
	box(Vector3(4,2.25,1), Vector3(0.22,2.5,0.22), Color("26211f"), false)
	fire = light(Vector3(4,0.8,0.2), Color("ff7b2e"), 2.0, 7)
	# ژنراتور، تخت، میز
	box(Vector3(6.8,0.45,-3.5), Vector3(1.4,0.9,1), Color("b58a1f"))
	box(Vector3(6.3,0.98,-3.5), Vector3(0.2,0.16,0.2), metal, false)
	text("ژنراتور", Vector3(6.8,1.5,-3.5), 48)
	model("bed_single_A", Vector3(-6.8,0,3.1), 2.4, PI, true)
	solid(Vector3(-6.8,0.35,3.1), Vector3(1.5,0.7,2.4))
	shop()
	text("قانون دکه:\nاول امتحان، بعد در", Vector3(-7.83,2.1,-1), 56, Color.WHITE, PI/2)
	for x in [-4.0, 3.0]:
		box(Vector3(x,3.35,0), Vector3(0.5,0.12,0.5), Color("ffe3b0"), false, self, 2.0)
		var lamp := light(Vector3(x,2.9,0), Color("ffd29a"), 1.3, 9)
		lamp.shadow_enabled = true
		lamps.append(lamp)
		box(Vector3(x,3.45,0), Vector3(0.03,0.15,0.03), Color.BLACK, false)
	light(Vector3(0,3,-6.5), Color("7fa8ff"), 1.5, 6)
	guest = Node3D.new()
	guest.position = Vector3(0,0,-5.8)
	add_child(guest)
	figure(guest, Color("46566b"))
	for i in 9: # تیرهای سقف
		box(Vector3(i*2-8,3.42,0), Vector3(0.18,0.2,10), Color("3a2a1c"), false)
	for z in [-4.82,4.82]: # ازاره‌ی چوبی
		for x in [-4.6,4.6]: box(Vector3(x,0.45,z), Vector3(6.7,0.9,0.05), Color("4a3322"), false)
	for i in 14: # تپه‌ی برف و تیر چراغ
		ball(Vector3(randf_range(-10,10),-0.3,randf_range(-13,-7.5)), randf_range(0.4,1.1), Color("dbe6f2"), self, 0.45)
	box(Vector3(3,1.5,-9), Vector3(0.12,3,0.12), Color("222831"), false)
	light(Vector3(3,3,-9), Color("ffc46b"), 2.0, 6)
	# کولاک بیرون
	var snow := CPUParticles3D.new()
	var flake := QuadMesh.new()
	flake.size = Vector2(0.05,0.05)
	var fm := mat(Color.WHITE, 0.6)
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	flake.material = fm
	snow.mesh = flake
	snow.amount = 700
	snow.lifetime = 2.5
	snow.preprocess = 3
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(8,0.2,3)
	snow.position = Vector3(0,4,-9)
	snow.direction = Vector3(1,-0.6,0.2)
	snow.spread = 15
	snow.initial_velocity_min = 2
	snow.initial_velocity_max = 5
	add_child(snow)

# مدل را به اندازه‌ی خواسته می‌رساند و کفش را دقیقاً روی نقطه می‌گذارد
func model(n: String, p: Vector3, size: float, yaw := 0.0, by_width := false) -> void:
	var m: Node3D = load("res://models/%s.gltf" % n).instantiate()
	var bb := AABB()
	var first := true
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = c.transform
		var up: Node = c.get_parent()
		while up != m:
			t = up.transform * t
			up = up.get_parent()
		var a: AABB = t * c.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	var k := size / (maxf(bb.size.x, bb.size.z) if by_width else bb.size.y)
	var holder := Node3D.new()
	holder.position = p
	holder.rotation.y = yaw
	m.scale = Vector3.ONE*k
	m.position = -Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)*k
	holder.add_child(m)
	add_child(holder)

func solid(p: Vector3, s: Vector3) -> void:
	box(p, s, Color.BLACK).visible = false

func shop() -> void:
	var wood := Color("6b4a2f")
	for x in 16: # کف شطرنجی
		for z in 10:
			if (x+z)%2 == 0: box(Vector3(x-7.5,0.005,z-4.5), Vector3(1,0.01,1), Color("52443a"), false)
	var goods := [Color("c8382e"),Color("e0a526"),Color("2f7d4f"),Color("2e66a8"),Color("d9d2c0")]
	for x in [-4.5,-1.5,1.5,4.5]: # جنس روی قفسه‌ها
		for y in [0.5,1.2,1.9]:
			for i in 6:
				if randi()%4 > 0: box(Vector3(x-0.9+i*0.36,y+0.19,4.4), Vector3(0.24,0.2+randf()*0.14,0.2), goods[randi()%5], false)
	for t in [Vector3(2.8,0,-2.6), Vector3(5.2,0,-0.9)]:
		model("table_medium", t, 0.78)
		solid(t+Vector3(0,0.4,0), Vector3(1.1,0.8,1.1))
		model("plate_dirty", t+Vector3(0.2,0.78,0.1), 0.3, 0.0, true)
		for dx in [-0.85,0.85]:
			model("chair_A_wood", t+Vector3(dx,0,0), 0.95, -signf(dx)*PI/2)
	model("rug_rectangle_stripes_A", Vector3(0,0.012,-3), 2.2, 0.0, true)
	for c in [["crate_potatoes",Vector3(7.3,0,4.3)],["crate_onions",Vector3(6.5,0,4.45)]]:
		model(c[0], c[1], 0.7, 0.0, true)
		solid(c[1]+Vector3(0,0.3,0), Vector3(0.7,0.6,0.6))
	model("oven", Vector3(-7.3,0,-3.8), 1.1, PI/2)
	solid(Vector3(-7.3,0.55,-3.8), Vector3(0.9,1.1,1.0))
	model("stew_pot", Vector3(-7.3,1.1,-3.8), 0.3)
	model("pictureframe_large_A", Vector3(-7.8,1.6,1), 0.7, PI/2)
	for x in [-2.2,-0.8,2.4,3.8]: model("jar_A_large" if x < 0 else "jar_B_medium", Vector3(x,2.14,4.45), 0.3)
	box(Vector3(7.5,1.1,2), Vector3(0.6,2.2,2), Color("b9c4cc")) # یخچال نوشابه
	box(Vector3(7.18,1.15,2), Vector3(0.02,1.8,1.7), Color("1c3a4a"), false, self, 0.6)
	for y in [0.55,1.05,1.55]:
		for i in 7: box(Vector3(7.14,y,1.35+i*0.22), Vector3(0.05,0.3,0.09), goods[i%4], false, self, 0.3)
	box(Vector3(-4,1.45,0.35), Vector3(0.36,0.55,0.36), Color("c9a227"), false) # سماور
	box(Vector3(-4,1.82,0.35), Vector3(0.18,0.16,0.18), Color("eae4d6"), false)
	box(Vector3(-4,1.28,-1.4), Vector3(0.4,0.22,0.45), Color("3a3f46"), false) # دخل
	for x in [-4.6,4.6]: # پنجره‌های یخ‌زده
		box(Vector3(x,1.8,-4.83), Vector3(2.6,1.3,0.03), Color("2c4468"), false, self, 0.5)
		for dx in [-1.3,0.0,1.3]: box(Vector3(x+dx,1.8,-4.8), Vector3(0.08,1.34,0.05), wood, false)
		box(Vector3(x,1.13,-4.77), Vector3(2.7,0.1,0.14), Color("e8eef5"), false)
	text("چای        ۱۰\nنیمرو     ۴۰\nآش داغ   ۵۰", Vector3(-7.83,2.1,-3.2), 48, Color("f3e9c6"), PI/2)

func ball(p: Vector3, r: float, c: Color, parent: Node3D, squash := 1.0) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r*2
	mi.mesh = sm
	mi.material_override = mat(c)
	mi.position = p
	mi.scale.y = squash
	parent.add_child(mi)

func limb(p: Vector3, r: float, h: float, c: Color, root: Node3D, tilt := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	mi.mesh = cm
	mi.material_override = mat(c)
	mi.position = p
	mi.rotation.z = tilt
	root.add_child(mi)

func figure(root: Node3D, coat: Color) -> void:
	var skin := Color("c99b7d")
	for x in [-1.0,1.0]:
		limb(Vector3(x*0.13,0.45,0), 0.11, 0.9, Color("23262d"), root)
		limb(Vector3(x*0.37,1.12,0), 0.085, 0.75, coat, root, x*0.14)
		ball(Vector3(x*0.43,0.76,0), 0.065, Color("3b2a22"), root)
		ball(Vector3(x*0.065,1.72,0.15), 0.022, Color("141414"), root)
	limb(Vector3(0,1.17,0), 0.27, 0.85, coat, root)
	ball(Vector3(0,1.68,0), 0.175, skin, root, 1.15)
	ball(Vector3(0,1.67,0.175), 0.035, skin.darkened(0.1), root)
	ball(Vector3(0,1.83,-0.02), 0.19, Color("5e2b2b"), root, 0.65)
	limb(Vector3(0,1.5,0), 0.09, 0.42, Color("8a7a55"), root, PI/2)

func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	fire.light_energy = 2.0 + sin(t*11)*0.25 + sin(t*27)*0.15
