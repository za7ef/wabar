extends "res://scenes/walk3d.gd"
## الفصل الأول: الهفوف، يناير ١٩٣٢.
## قبل الفجر: الدليل يمشي في سكك الهفوف الطينية، يشعل الفانوس في الساباط المظلم،
## ويحمّل القرب وأكياس التمر على الذلول، والدليل الشايب يقول جملته لفيلبي، وتطلع القافلة من البوابة.
## الحوار الوحيد في الفصل جملة الدليل الشايب (معتمدة من القصة)، وفيلبي ما يرد.

const SABAT0 := 18.0      # بداية الساباط (ممر مسقوف مظلم)
const SABAT1 := 25.0
const CAMEL_X := 40.0
const PHILBY_X := 43.6
const OLD_X := 37.2
const YOUNG_X := 33.2
const GATE_X := 50.0
const END_X := 56.5
const CAM_Y := 2.1
const CAM_Z := 12.8
const LINE_OLD := "يا طويل العمر، الرمل ما يرحم، اللي يتعدّى الماي ما يرجع له."

var phase := "intro"       # intro, walk, dark, load, line, depart, end
var lantern_on := false
var items: Array = []      # [{node, kind, state: ground/carried/loaded}]
var carried = null
var loaded := 0
var npcs := {}
var npc_walk := {}         # الاسم -> سرعة المشي الحالية (٠ = واقف)
var npc_goal := {}
var ui: CanvasLayer
var hint: Label
var sub: RichTextLabel
var card: ColorRect
var card_lbl: Label
var phase_t := 0.0
var moon_light: DirectionalLight3D
var env: Environment
var limit_x := 1000.0
var camel_t := 6.0

# =================== الديكور ===================

func _mud_tex(c: Color, seed: int) -> ImageTexture:
	# لياسة طين/جص: بقع خفيفة وتشققات بسيطة، تُرسم بإسقاط ثلاثي حتى ما تتمطط على الأوجه
	var n := FastNoiseLite.new(); n.seed = seed; n.frequency = 0.05; n.fractal_octaves = 4
	var img := Image.create(128, 128, false, Image.FORMAT_RGB8)
	for y in 128:
		for x in 128:
			var v := n.get_noise_2d(x, y) * 0.5 + n.get_noise_2d(x * 4.0, y * 4.0) * 0.18
			img.set_pixel(x, y, Color(c.r * (1.0 + v * 0.35), c.g * (1.0 + v * 0.35), c.b * (1.0 + v * 0.32)))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

var _mud_cache := {}
func _mud(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if _mud_cache.has(k): return _mud_cache[k]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _mud_tex(c, _mud_cache.size() * 7 + 3)
	m.uv1_triplanar = true; m.uv1_scale = Vector3(0.35, 0.35, 0.35)
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	_mud_cache[k] = m
	return m

var _flat_cache := {}
func _flat(c: Color) -> StandardMaterial3D:
	var k := c.to_html()
	if _flat_cache.has(k): return _flat_cache[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.roughness = 1.0
	_flat_cache[k] = m
	return m

func _piece(mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = pos; m.rotation_degrees = rot
	m.material_override = mat
	m.set_meta("set", true)
	(parent if parent else self).add_child(m)
	return m

## دمج قطع الديكور الثابتة: مجسّم واحد لكل مادة في كل قطعة ١٢ متر من السكة
## (حوالي ١٥٠٠ قطعة تصير عشرات بس، أخف على الجوال، وتبقى تنقص خارج الكاميرا)
func _merge_static() -> void:
	var groups := {}
	for mi in find_children("*", "MeshInstance3D", true, false):
		if not mi.has_meta("set"): continue
		var gx: Vector3 = mi.global_position
		var key := "%d_%d" % [mi.material_override.get_instance_id(), int(floor(gx.x / 12.0))]
		if not groups.has(key): groups[key] = [mi.material_override, []]
		groups[key][1].append(mi)
	for key in groups:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi in groups[key][1]:
			st.append_from(mi.mesh, 0, mi.global_transform)
		var out := MeshInstance3D.new()
		out.mesh = st.commit()
		out.material_override = groups[key][0]
		add_child(out)
	var roots := []
	for key in groups:
		for mi in groups[key][1]:
			var top: Node = mi
			while top.get_parent() != self: top = top.get_parent()
			if not roots.has(top): roots.append(top)
	for r in roots: r.queue_free()

func _bx(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size
	return _piece(b, pos, mat, rot)

const MUD := Color(0.60, 0.47, 0.33)
const MUD_DARK := Color(0.50, 0.38, 0.27)
const GYPSUM := Color(0.74, 0.68, 0.58)   # بيوت الهفوف كانت تُلبّس بالجص (لوريمر ١٩٠٨)
const WOOD := Color(0.26, 0.17, 0.10)
const HOLE := Color(0.03, 0.025, 0.02)

## بيت حساوي من طين وحجر: سطح مستوٍ، شُرَف مثلثة على الحافة، أطراف جذوع نخل بارزة،
## مرزام خشب للمطر، فتحات تهوية مثلثة، وباب خشب بمسامير.
func _house(x: float, z: float, w: float, h: float, d: float, tone: Color, door := true, win := true) -> void:
	var fz := z + d * 0.5
	_bx(Vector3(w, h, d), Vector3(x, h * 0.5, z), _mud(tone))
	# حزام علوي خفيف وطوق القاعدة
	_bx(Vector3(w + 0.08, 0.16, d + 0.08), Vector3(x, h - 0.45, z), _mud(tone.darkened(0.08)))
	_bx(Vector3(w + 0.06, 0.35, d + 0.06), Vector3(x, 0.17, z), _mud(tone.darkened(0.15)))
	# الشُرَف المثلثة على حافة السطح
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	var n := int(w / 0.55)
	for i in n:
		var px := x - w * 0.5 + (i + 0.5) * w / n
		_piece(pr, Vector3(px, h + 0.19, fz - 0.08), _mud(tone))
	# أطراف الجذوع (الخشب اللي يحمل السقف)
	var cy := CylinderMesh.new(); cy.top_radius = 0.06; cy.bottom_radius = 0.06; cy.height = 0.3; cy.radial_segments = 6
	var bn := int(w / 0.7)
	for i in bn:
		_piece(cy, Vector3(x - w * 0.5 + (i + 0.5) * w / bn, h - 0.75, fz + 0.1), _flat(WOOD), Vector3(90, 0, 0))
	# مرزام
	_bx(Vector3(0.14, 0.12, 0.7), Vector3(x + w * 0.3, h - 0.15, fz + 0.3), _flat(WOOD))
	# فتحات تهوية مثلثة
	var tri := PrismMesh.new(); tri.size = Vector3(0.22, 0.24, 0.04)
	for i in 3:
		_piece(tri, Vector3(x - 0.35 + i * 0.35, h - 1.15, fz + 0.005), _flat(HOLE))
	if door:
		var dx := x - w * 0.22
		_bx(Vector3(1.05, 2.05, 0.08), Vector3(dx, 1.02, fz + 0.02), _flat(WOOD))
		_bx(Vector3(1.4, 0.2, 0.16), Vector3(dx, 2.15, fz + 0.06), _flat(WOOD.darkened(0.2)))   # عتبة خشب فوق الباب
		var st := SphereMesh.new(); st.radius = 0.025; st.height = 0.05; st.radial_segments = 6; st.rings = 3
		for r in 4:
			for c2 in 3:
				_piece(st, Vector3(dx - 0.3 + c2 * 0.3, 0.45 + r * 0.42, fz + 0.07), _flat(Color(0.12, 0.1, 0.08)))
	if win and h > 4.2:
		var wx := x + w * 0.2
		_bx(Vector3(0.6, 0.75, 0.06), Vector3(wx, h - 1.9, fz + 0.01), _flat(HOLE))
		_bx(Vector3(0.7, 0.1, 0.12), Vector3(wx, h - 1.47, fz + 0.04), _flat(WOOD))
		for k in 3:
			_bx(Vector3(0.04, 0.75, 0.05), Vector3(wx - 0.2 + k * 0.2, h - 1.9, fz + 0.05), _flat(WOOD))

## نخلة ثلاثية الأبعاد: جذع بحلقات وتاج سعف متدلّي
func _palm(x: float, z: float, h: float, lean: float) -> void:
	var root := Node3D.new(); root.position = Vector3(x, 0, z); root.rotation_degrees.z = lean; add_child(root)
	var segs := 7
	for i in segs:
		var c := CylinderMesh.new(); c.top_radius = 0.17 - i * 0.008; c.bottom_radius = 0.2 - i * 0.008
		c.height = h / segs; c.radial_segments = 7; c.rings = 1
		_piece(c, Vector3(0, (i + 0.5) * h / segs, 0), _mud(Color(0.33, 0.25, 0.17)), Vector3.ZERO, root)
	var fr := BoxMesh.new(); fr.size = Vector3(2.0, 0.03, 0.34)
	for i in 11:
		var a := i * 360.0 / 11.0
		var pivot := Node3D.new(); pivot.position = Vector3(0, h, 0); pivot.rotation_degrees = Vector3(0, a, -20.0 - (i % 3) * 14.0); root.add_child(pivot)
		_piece(fr, Vector3(0.95, 0, 0), _flat(Color(0.16, 0.22, 0.12)), Vector3(0, 0, -12), pivot)

func _build_set() -> void:
	# الصف الأول: بيوت دور واحد على السكة (السطوح والشُرَف ظاهرة فوق)
	var xs := -10.0
	var tones := [MUD, GYPSUM, MUD_DARK, MUD, GYPSUM]
	var i := 0
	while xs < SABAT0 - 0.5:
		var w := randf_range(3.6, 5.6)
		_house(xs + w * 0.5, -2.6, w, randf_range(3.5, 4.3), 3.0, tones[i % tones.size()], i % 2 == 0, false)
		xs += w; i += 1
	# الساباط: بيت مبني فوق السكة، والسكة تمشي تحته في ظلام
	_bx(Vector3(SABAT1 - SABAT0 + 1.6, 6.0, 3.0), Vector3((SABAT0 + SABAT1) * 0.5, 3.0, -2.6), _mud(MUD_DARK))
	_bx(Vector3(SABAT1 - SABAT0 + 1.6, 2.2, 5.6), Vector3((SABAT0 + SABAT1) * 0.5, 3.9, 0.1), _mud(MUD_DARK))
	var cy := CylinderMesh.new(); cy.top_radius = 0.09; cy.bottom_radius = 0.09; cy.height = 5.4; cy.radial_segments = 6
	var bx := SABAT0 - 0.6
	while bx < SABAT1 + 0.7:
		_piece(cy, Vector3(bx, 2.77, 0.1), _flat(WOOD), Vector3(90, 0, 0))   # جذوع السقف من تحت
		bx += 0.55
	for px in [SABAT0 - 0.4, SABAT1 + 0.4]:
		_bx(Vector3(0.5, 2.8, 0.5), Vector3(px, 1.4, 2.6), _mud(MUD_DARK))   # دعامتين من قدّام
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	for k in int((SABAT1 - SABAT0 + 1.6) / 0.55):
		_piece(pr, Vector3(SABAT0 - 0.8 + (k + 0.5) * 0.55, 5.19, 2.82), _mud(MUD_DARK))
	# بعد الساباط: ساحة تجمع القافلة، بيوت أعلى ونخل
	xs = SABAT1 + 0.8; i = 0
	while xs < GATE_X - 3.0:
		var w2 := randf_range(4.0, 6.0)
		_house(xs + w2 * 0.5, -3.6, w2, randf_range(3.6, 4.6), 3.0, tones[(i + 2) % tones.size()], i % 2 == 1, false)
		xs += w2 + randf_range(0.0, 1.2); i += 1
	for px in [29.0, 36.0, 45.5]:
		_palm(px, -5.6 + randf_range(-0.3, 0.3), randf_range(5.6, 6.8), randf_range(-6, 6))
	# الصف الثاني: بيوت دورين خلف، يذوبون في الضباب
	xs = -12.0; i = 0
	while xs < GATE_X + 4.0:
		var w3 := randf_range(4.5, 7.0)
		_house(xs + w3 * 0.5, -13.0, w3, randf_range(5.0, 6.4), 4.0, tones[(i + 1) % tones.size()], false, true)
		xs += w3 + randf_range(0.3, 2.5); i += 1
	# سور البلد والبوابة: سور طين بأبراج دائرية، والبوابة بعتبة خشب مستوية (بدون أقواس)
	var wall_h := 5.6
	_bx(Vector3(4.0, wall_h, 1.2), Vector3(GATE_X - 3.5, wall_h * 0.5, -1.9), _mud(MUD))
	_bx(Vector3(8.0, wall_h, 1.2), Vector3(GATE_X + 5.5, wall_h * 0.5, -1.9), _mud(MUD))
	for k in int(13.0 / 0.55):
		_piece(pr, Vector3(GATE_X - 5.4 + k * 0.55, wall_h + 0.19, -1.3), _mud(MUD))
	_tower(GATE_X - 2.4, -2.4, 1.5, 7.4)
	_tower(GATE_X + 2.4, -2.4, 1.5, 7.4)
	_bx(Vector3(6.4, 1.6, 3.4), Vector3(GATE_X, 5.0, -0.9), _mud(MUD_DARK))   # الجسر فوق البوابة
	var lc := CylinderMesh.new(); lc.top_radius = 0.1; lc.bottom_radius = 0.1; lc.height = 3.4; lc.radial_segments = 6
	for k in 9:
		_piece(lc, Vector3(GATE_X - 1.6 + k * 0.4, 4.15, -0.9), _flat(WOOD), Vector3(90, 0, 0))
	# مصراع البوابة مفتوح على الجدار
	_bx(Vector3(0.14, 3.6, 1.6), Vector3(GATE_X - 1.5, 1.8, -1.2), _flat(WOOD), Vector3(0, -12, 0))
	# بعيد: الكوت (القلعة) بأبراجها، وقبة ومنارة مستوحاة من قصر إبراهيم، وغابة نخل الأحساء
	_bx(Vector3(40.0, 8.0, 2.0), Vector3(10.0, 4.0, -28.0), _mud(MUD_DARK))
	for tx in [-9.0, 4.0, 18.0, 29.0]:
		_tower(tx, -27.5, 2.4, 11.0)
	var dome := SphereMesh.new(); dome.radius = 4.2; dome.height = 5.2; dome.is_hemisphere = true
	_piece(dome, Vector3(14.0, 8.0, -31.0), _mud(GYPSUM))
	_bx(Vector3(9.0, 8.0, 9.0), Vector3(14.0, 4.0, -31.0), _mud(GYPSUM))
	var mn := CylinderMesh.new(); mn.top_radius = 0.9; mn.bottom_radius = 1.3; mn.height = 17.0; mn.radial_segments = 10
	_piece(mn, Vector3(21.0, 8.5, -30.0), _mud(GYPSUM))
	for k in 26:
		_palm(-14.0 + k * 3.4 + randf_range(-1.0, 1.0), randf_range(-16.0, -22.0), randf_range(7.0, 10.0), randf_range(-8, 8))
	for k in 10:
		_palm(GATE_X + 6.0 + k * 3.0 + randf_range(-1.0, 1.0), randf_range(-5.0, -12.0), randf_range(6.0, 9.0), randf_range(-8, 8))
	# مقدمة المشهد: ظلال نخل وزوايا بيوت قريبة من الكاميرا
	for fgx in [3.5, 13.0, 27.5, 47.0, 58.0]:
		var img: Texture2D = tex("res://art/fg_0.png")
		var h: float = img.get_height() / 581.0 * 2.6
		plane("res://art/fg_0.png", "", Vector2(h * img.get_width() / img.get_height(), h), Vector3(fgx, h * 0.5 - 0.08, 5.0), false, Color(1, 1, 1))

func _tower(x: float, z: float, r: float, h: float) -> void:
	var c := CylinderMesh.new(); c.top_radius = r * 0.88; c.bottom_radius = r; c.height = h; c.radial_segments = 14
	_piece(c, Vector3(x, h * 0.5, z), _mud(MUD))
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.4, 0.16)
	for k in 10:
		var a := deg_to_rad(k * 36.0)
		_piece(pr, Vector3(x + cos(a) * r * 0.85, h + 0.2, z + sin(a) * r * 0.85), _mud(MUD), Vector3(0, -rad_to_deg(a) + 90.0, 0))
	var tri := PrismMesh.new(); tri.size = Vector3(0.2, 0.24, 0.06)
	for k in 3:
		_piece(tri, Vector3(x - 0.4 + k * 0.4, h - 1.4, z + r * 0.95), _flat(HOLE))

# =================== الشخصيات ===================

func _npc(key: String, path: String, height: float, x: float, z: float, face: float) -> Node3D:
	var n: Node3D = load(path).instantiate()
	add_child(n)
	n.scale = Vector3.ONE * height
	n.position = Vector3(x, 0, z)
	n.rotation_degrees.y = 90.0 * face
	_toonify(n)
	for vi in n.find_children("*", "VisualInstance3D", true, false):
		(vi as VisualInstance3D).layers = 3
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	for an in ap.get_animation_list():
		ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	npcs[key] = n
	npc_walk[key] = 0.0
	_npc_anim(key, false)
	return n

func _npc_anim(key: String, walking: bool) -> void:
	var ap: AnimationPlayer = npcs[key].find_child("AnimationPlayer", true, false)
	var list := ap.get_animation_list()
	var want := ""
	for an in list:
		if walking and "walk" in an: want = an
		if not walking and "idle" in an: want = an
	if want == "":
		want = list[0]
		ap.play(want)
		if not walking: ap.pause()   # الذلول ما لها حركة وقوف: تثبت على أول لقطة
		return
	ap.play(want, 0.3)

func _npc_go(key: String, goal: float, spd := 1.05) -> void:
	npc_goal[key] = goal
	npc_walk[key] = spd
	npcs[key].rotation_degrees.y = 90.0 if goal > npcs[key].position.x else -90.0
	_npc_anim(key, true)

func _update_npcs(delta: float) -> void:
	for k in npcs:
		var spd: float = npc_walk[k]
		if spd <= 0.0: continue
		var n: Node3D = npcs[k]
		var g: float = npc_goal[k]
		n.position.x = move_toward(n.position.x, g, spd * delta)
		if absf(n.position.x - g) < 0.01:
			npc_walk[k] = 0.0
			_npc_anim(k, false)

# =================== الأحمال ===================

func _qirba() -> Node3D:
	# قربة ماء من جلد ماعز: منتفخة، بعنق مربوط
	var r := Node3D.new()
	var s := SphereMesh.new(); s.radius = 0.24; s.height = 0.4; s.radial_segments = 10; s.rings = 6
	_piece(s, Vector3(0, 0.2, 0), _flat(Color(0.30, 0.20, 0.12)), Vector3(0, 0, 90), r).scale = Vector3(1.0, 1.25, 0.85)
	var c := CylinderMesh.new(); c.top_radius = 0.04; c.bottom_radius = 0.06; c.height = 0.16; c.radial_segments = 6
	_piece(c, Vector3(0.33, 0.24, 0), _flat(Color(0.25, 0.16, 0.1)), Vector3(0, 0, -70), r)
	return r

func _sack() -> Node3D:
	# كيس تمر من خيش، مربوط من فوق
	var r := Node3D.new()
	var b := CapsuleMesh.new(); b.radius = 0.2; b.height = 0.62; b.radial_segments = 10; b.rings = 4
	_piece(b, Vector3(0, 0.27, 0), _mud(Color(0.66, 0.58, 0.44)), Vector3.ZERO, r).scale = Vector3(1.05, 0.8, 0.75)
	var t := CylinderMesh.new(); t.top_radius = 0.07; t.bottom_radius = 0.04; t.height = 0.1; t.radial_segments = 6
	_piece(t, Vector3(0, 0.58, 0), _mud(Color(0.5, 0.4, 0.26)), Vector3.ZERO, r)
	return r

const ITEM_DEF := [["qirba", 29.5], ["sack", 31.2], ["qirba", 34.6], ["sack", 35.6]]
const LOAD_SLOTS := [Vector3(0.0, 0.62, 0.12), Vector3(0.0, 0.62, -0.08), Vector3(0.0, 0.70, 0.02), Vector3(0.0, 0.55, 0.22)]

func _spawn_items() -> void:
	for d in ITEM_DEF:
		var n: Node3D = _qirba() if d[0] == "qirba" else _sack()
		add_child(n)
		n.position = Vector3(d[1], 0.0, -0.45)
		items.append({"node": n, "kind": d[0], "state": "ground"})

func near_item():
	if carried != null: return null
	var best = null
	var bd := 0.8
	for it in items:
		if it["state"] != "ground": continue
		var dd := absf((it["node"] as Node3D).position.x - hero.position.x)
		if dd < bd: bd = dd; best = it
	return best

func near_camel() -> bool:
	return carried != null and absf(npcs["camel"].position.x - hero.position.x) < 1.7

func act() -> void:
	if phase != "load": return
	if near_camel():
		_load_on_camel(carried); carried = null
		return
	var it = near_item()
	if it != null:
		it["state"] = "carried"; carried = it
		_play_rand("cloth_", 4, -10.0, -6.0)
		if it["kind"] == "qirba": _sfx_once("water_slosh_0", -8.0)

func _load_on_camel(it) -> void:
	var n: Node3D = it["node"]
	var cam_n: Node3D = npcs["camel"]
	n.reparent(cam_n, false)
	n.scale = Vector3.ONE / cam_n.scale.x * 1.0
	n.position = LOAD_SLOTS[loaded]
	n.rotation_degrees = Vector3(0, 90, 0)
	it["state"] = "loaded"
	loaded += 1
	_sfx_once("sack_drop_%d" % (loaded % 3), -6.0)
	if it["kind"] == "qirba": _sfx_once("water_slosh_0", -10.0)
	if loaded >= ITEM_DEF.size():
		_set_phase("line")
	else:
		_hint("تحمّل %d من %d" % [loaded, ITEM_DEF.size()])

func _update_carried() -> void:
	if carried == null: return
	var n: Node3D = carried["node"]
	# على الكتف من ورا، عكس جهة الفانوس
	var sp := _bone_xf("Spine02").origin if skel.find_bone("Spine02") >= 0 else hero.global_position + Vector3(0, 1.35, 0)
	n.global_position = sp + Vector3(-0.16 * facing, 0.02, -0.08)
	n.rotation_degrees = Vector3(0, 0 if facing > 0.0 else 180, -35 if carried["kind"] == "qirba" else -15)

# =================== الواجهة ===================

func _sfx_once(name: String, db: float) -> void:
	var p := AudioStreamPlayer.new(); p.stream = load("res://audio/%s.wav" % name); p.volume_db = db
	add_child(p); p.play(); p.finished.connect(p.queue_free)

func _build_ui() -> void:
	ui = CanvasLayer.new(); ui.layer = 5; add_child(ui)
	hint = Label.new()
	hint.set_anchors_preset(Control.PRESET_CENTER_TOP); hint.position = Vector2(-500, 28); hint.size = Vector2(1000, 50)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 24)
	hint.add_theme_color_override("font_color", Color(0.92, 0.86, 0.74))
	hint.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); hint.add_theme_constant_override("outline_size", 6)
	hint.modulate.a = 0.0
	ui.add_child(hint)
	sub = RichTextLabel.new(); sub.bbcode_enabled = true; sub.fit_content = true; sub.scroll_active = false
	sub.set_anchors_preset(Control.PRESET_CENTER_BOTTOM); sub.position = Vector2(-560, -150); sub.size = Vector2(1120, 110)
	sub.add_theme_font_size_override("normal_font_size", 32)
	sub.add_theme_color_override("default_color", Color(0.96, 0.93, 0.86))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); sub.add_theme_constant_override("outline_size", 8)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.modulate.a = 0.0
	ui.add_child(sub)
	card = ColorRect.new(); card.color = Color(0, 0, 0, 1); card.set_anchors_preset(Control.PRESET_FULL_RECT); card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(card)
	card_lbl = Label.new(); card_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; card_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	card_lbl.add_theme_font_size_override("font_size", 44); card_lbl.add_theme_color_override("font_color", Color(0.9, 0.84, 0.72))
	card_lbl.text = "الفصل الأول\nالهفوف، يناير ١٩٣٢"
	card.add_child(card_lbl)

func _hint(t: String, hold := 5.0) -> void:
	hint.text = t
	var tw := create_tween()
	tw.tween_property(hint, "modulate:a", 1.0, 0.5)
	if hold > 0.0:
		tw.tween_interval(hold); tw.tween_property(hint, "modulate:a", 0.0, 0.8)

func _say(who: String, line: String, hold: float) -> void:
	sub.text = "[center][color=#d8a45e]%s:[/color] %s[/center]" % [who, line]
	var tw := create_tween()
	tw.tween_property(sub, "modulate:a", 1.0, 0.4); tw.tween_interval(hold); tw.tween_property(sub, "modulate:a", 0.0, 0.6)

func toggle_lantern() -> void:
	lantern_on = not lantern_on
	_play_rand("lantern_clink_", 4, -12.0, -8.0)
	if lantern_on and phase == "dark":
		_set_phase("walk_lit")

func _hud_buttons() -> void:
	if hud == null or hud.has_meta("ch1"): return
	hud.set_meta("ch1", true)
	hud._btn("lamp", "الفانوس", 54, toggle_lantern)
	hud._btn("act", "احمل", 60, act)
	hud._b["lamp"].visible = false
	hud._b["act"].visible = false
	hud.layout()

# =================== سير الفصل ===================

func _set_phase(p: String) -> void:
	phase = p; phase_t = 0.0
	match p:
		"walk":
			_hint("امشِ بأزرار الاتجاه")
		"dark":
			hud._b["lamp"].visible = true
			_hint("الساباط ظلام… أشعل الفانوس", 0.0)
		"walk_lit":
			_hint("الفانوس يطفى ويشتعل من نفس الزر")
			phase = "walk2"
		"load":
			_hint("احمل القِرب وأكياس التمر للذلول، واحد واحد", 6.0)
		"line":
			hud._b["act"].visible = false
			_hint("", 0.01)
			_npc_go("old", PHILBY_X - 1.1, 0.9)
		"depart":
			for k in ["camel", "philby", "old", "young"]:
				var off := {"camel": 0.0, "philby": 2.0, "old": -1.5, "young": -3.2}[k] as float
				_npc_go(k, END_X + 12.0 + off, 0.95)
			_hint("الحق القافلة")
		"end":
			hud._b["act"].visible = false
			var tw := create_tween()
			card_lbl.text = "نهاية الفصل الأول"
			card.modulate.a = 0.0; card.visible = true
			tw.tween_property(card, "modulate:a", 1.0, 2.0)
			tw.tween_interval(3.5)
			tw.tween_callback(func(): if not OS.get_cmdline_args().has("--write-movie"): get_tree().change_scene_to_file("res://main.tscn"))

func _ready() -> void:
	super._ready()
	controlled = not OS.get_cmdline_user_args().has("--preview")
	for c in get_children():
		if c is WorldEnvironment: env = (c as WorldEnvironment).environment
		if c is DirectionalLight3D and moon_light == null: moon_light = c
	# قبل الفجر: فيلبي طلع من الهفوف في ضباب ثقيل (٧ يناير ١٩٣٢)
	env.fog_density = 0.035
	env.fog_light_color = Color(0.17, 0.19, 0.24)
	# القمر من قدّام يسار، عشان واجهات البيوت على السكة تنضاء
	moon_light.rotation_degrees = Vector3(-32, -28, 0)
	moon_light.light_energy = 1.0
	moon_light.light_color = Color(0.52, 0.62, 1.0)
	moon_light.shadow_bias = 0.08; moon_light.shadow_normal_bias = 2.5
	cam.rotation_degrees.x = 1.0
	hero.position.x = 0.5
	cam.position.x = hero.position.x + 0.9
	_npc("camel", "res://npc/camel.glb", 2.7, CAMEL_X, -0.6, 1.0)
	_npc("philby", "res://npc/philby.glb", 1.76, PHILBY_X, -0.3, -1.0)
	_npc("old", "res://npc/old_guide.glb", 1.70, OLD_X, -0.9, 1.0)
	_npc("young", "res://npc/young_guide.glb", 1.74, YOUNG_X, -1.0, 1.0)
	_merge_static()
	_spawn_items()
	_build_ui()
	var tw := create_tween()
	tw.tween_interval(2.5); tw.tween_property(card, "modulate:a", 0.0, 1.5)
	tw.tween_callback(func(): card.visible = false; _set_phase("walk"))

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_E: act()
		if e.keycode == KEY_F and hud and hud._b.has("lamp") and hud._b["lamp"].visible: toggle_lantern()

func _update_play(delta: float) -> void:
	super._update_play(delta)
	if not controlled: return
	_hud_buttons()
	if phase == "intro": move_dir = 0.0
	# حدود المشي حسب المرحلة
	limit_x = 1000.0
	if phase in ["intro", "walk", "dark"] and not lantern_on: limit_x = SABAT0 + 1.2
	elif phase in ["walk2", "load", "line"]: limit_x = GATE_X - 3.2
	if hero.position.x >= limit_x and move_dir > 0.0: move_dir = 0.0
	if hero.position.x <= 0.3 and move_dir < 0.0: move_dir = 0.0

func _process(delta: float) -> void:
	super._process(delta)
	phase_t += delta
	_update_npcs(delta)
	_update_carried()
	var hx := hero.position.x
	# الظلام تحت الساباط: ضو القمر ما يوصل
	var inside := clampf(minf(hx - (SABAT0 - 1.0), (SABAT1 + 1.0) - hx), 0.0, 1.5) / 1.5
	if moon_light: moon_light.light_energy = lerpf(0.95, 0.08, inside)
	env.ambient_light_energy = lerpf(0.14, 0.03, inside)
	# كاميرا أبعد وأعلى من مشهد التجربة: تبين السطوح والشُرَف والصف الثاني من البيوت
	cam.position.y = lerpf(cam.position.y, CAM_Y, 1.0 - exp(-delta * 3.0)) if t > 0.2 else CAM_Y
	cam.position.z = CAM_Z
	# الفانوس طافي: لا ضو ولا لهب ولا فحيح
	if not lantern_on:
		lan_light.light_energy = 0.0; hero_light.light_energy = 0.0
		halo.visible = false; lan_flame.visible = false
		(lan_globe.material_override as StandardMaterial3D).emission_energy_multiplier = 0.0
		for c in lantern.get_children():
			if c is Sprite3D: c.visible = false
		if hiss: hiss.volume_db = -80.0
	else:
		halo.visible = true; lan_flame.visible = true
		for c in lantern.get_children():
			if c is Sprite3D: c.visible = true
	if not controlled: return
	match phase:
		"walk":
			if hx > SABAT0 - 0.6 and not lantern_on: _set_phase("dark")
		"walk2":
			if hx > SABAT1 + 2.5: _set_phase("load")
		"load":
			var b = hud._b["act"]
			var lbl: Label = b.get_child(0)
			if near_camel(): b.visible = true; lbl.text = "حمّل"
			elif near_item() != null: b.visible = true; lbl.text = "احمل"
			else: b.visible = false
		"line":
			if npc_walk["old"] == 0.0 and phase_t > 1.0 and not has_meta("said"):
				set_meta("said", true)
				npcs["old"].rotation_degrees.y = 90.0
				_say("الدليل الشايب", LINE_OLD, 5.5)
			if has_meta("said") and phase_t > 9.5: _set_phase("depart")
		"depart":
			if hx > GATE_X + 5.0: _set_phase("end")
	# الذلول ترغي بين حين وحين (تسجيل حقيقي)
	camel_t -= delta
	if camel_t <= 0.0:
		camel_t = randf_range(14.0, 26.0)
		if absf(npcs["camel"].position.x - hx) < 14.0:
			_sfx_once("camel_%d" % (randi() % 2), -14.0)
