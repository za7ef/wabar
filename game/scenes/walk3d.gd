extends Node3D
## معاينة ٢.٥D: شخصية ثلاثية الأبعاد بتظليل كرتوني تمشي فوق طبقات مرسومة،
## والفانوس مصدر ضوء حقيقي بظلال، مع ضباب وحبيبات فيلم.

const WALK_TIME := 9.0

var hero: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var lantern: Node3D
var lan_light: OmniLight3D
var halo: Sprite3D
var cam: Camera3D
var speed := 1.2
var gutter_goal := 0.0
const STEP_FPS := 12.0  # جرّب 8 أو 12 أو 15
var step_acc := 0.0
var t := 0.0
var lan_ang := 0.0
var lan_vel := 0.0
var prev_hand := Vector3.ZERO
var prev_hv := Vector3.ZERO
var noise := FastNoiseLite.new()
var gutter := 0.0
var gutter_t := 1.0
var foot_down := {"LeftFoot": false, "RightFoot": false}
var hand_bone := -1
var blob: MeshInstance3D

# ---- اللعب: الحركة والسلاح ----
const STAB_TIME := 0.42
const BOLT_TIME := 1.15
const RELOAD_TIME := 2.6
var controlled := true      # false = معاينة تمشي لحالها
var move_dir := 0.0
var facing := 1.0
var state := "walk"         # walk / aim / stab / reload
var ammo := 5               # أم خمس: خمس طلقات
var bolt_t := 0.0
var stab_t := 0.0
var reload_t := 0.0
var recoil := 0.0
var rifle: Node3D
var khanjar: Node3D
var muzzle_light: OmniLight3D
var muzzle_flash: Sprite3D
var sfx := {}
var step_i := 0
var hud: CanvasLayer
var ammo_label: Label

func tex(p: String) -> Texture2D:
	return load(p)

func plane(texp: String, normp: String, size: Vector2, pos: Vector3, lit := true, mod := Color.WHITE, cast := false) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex(texp)
	mat.albedo_color = mod
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 1.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if not lit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
	if normp != "":
		mat.normal_enabled = true
		mat.normal_texture = tex(normp)
		mat.normal_scale = 0.8
	m.material_override = mat
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m

func radial(size: int, k: float) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size * 0.5
	for y in size:
		for x in size:
			var r := Vector2(x - c + 0.5, y - c + 0.5).length() / c
			var i := 1.0 / (1.0 + pow(r * k, 2.0)) * pow(clampf(1.0 - r, 0.0, 1.0), 1.5)
			img.set_pixel(x, y, Color(1, 1, 1, i))
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	noise.frequency = 1.0
	# البيئة: ضباب، توهج، ضوء محيط أزرق خافت
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.015, 0.016, 0.025)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.20, 0.23, 0.34)
	e.ambient_light_energy = 0.08
	e.fog_enabled = true
	e.fog_light_color = Color(0.16, 0.18, 0.22)
	e.fog_density = 0.012
	e.glow_enabled = true
	e.glow_intensity = 0.9
	e.glow_bloom = 0.08
	e.glow_hdr_threshold = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.55, 0.65, 1.0)
	moon.light_energy = 1.7
	moon.rotation_degrees = Vector3(-20, -130, 0)
	moon.directional_shadow_max_distance = 40.0
	moon.shadow_enabled = true
	add_child(moon)
	# ضوء تعبئة خافت من جهة الكاميرا عشان الوجه يُقرأ
	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.6, 0.66, 0.85)
	fill.light_energy = 0.06
	fill.rotation_degrees = Vector3(-15, 25, 0)
	fill.light_cull_mask = 2
	add_child(fill)

	# الطبقات المرسومة (بعيد / متوسط / أرض المشي / مقدمة)
	for i in range(-1, 9):
		_layer_quad("res://art/mid.jpg", "res://art/mid_n.png", Vector2(22, 8.05), Vector3(i * 22, 2.9, -7.5), 0.35, 1.45, false)
	# القمر: يسار فوق، نفس جهة الضوء
	var mn := Sprite3D.new(); mn.texture = tex("res://art/moon.png"); mn.pixel_size = 0.03
	mn.shaded = false; mn.name = "Moon"; mn.position = Vector3(-6.0, 9.0, -30.0)
	add_child(mn)
	# أرض المشي: رمل مرسوم بحصى
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(160, 22); g.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_texture = tex("res://art/ground.jpg")
	gm.normal_enabled = true; gm.normal_texture = tex("res://art/ground_n.png"); gm.normal_scale = 0.6
	gm.emission_enabled = true; gm.emission_texture = tex("res://art/ground.jpg"); gm.emission_energy_multiplier = 0.12
	gm.uv1_scale = Vector3(40, 4, 1); gm.roughness = 1.0; gm.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	gm.albedo_color = Color(1.0, 1.0, 1.0)
	g.material_override = gm
	g.position = Vector3(60, 0, 1)
	add_child(g)
	# ضباب ممدود على الأرض: الأرض تذوب تدريجيًا في لون الضباب قبل الخلفية (بدون خط أفق)
	var fs := MeshInstance3D.new(); var fpm := PlaneMesh.new(); fpm.size = Vector2(200, 7.0); fs.mesh = fpm
	var fsm := ShaderMaterial.new(); var fsh := Shader.new()
	fsh.code = "shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled; void fragment(){ ALBEDO = vec3(0.12, 0.115, 0.115); ALPHA = smoothstep(1.0, 0.15, UV.y); }"
	fsm.shader = fsh; fs.material_override = fsm; fs.position = Vector3(60, 0.02, -6.0)
	add_child(fs)
	# ضباب أرضي متحرك على طبقات: يخفي خط الأفق ويغطي الأقدام شوي
	_fog_band(Vector3(60, 0.2, -5.5), Vector2(200, 3.4), 1.0, 0.02)
	_fog_band(Vector3(60, 0.2, -2.2), Vector2(200, 1.4), 0.35, 0.035)
	_fog_band(Vector3(60, 0.0, 1.6), Vector2(200, 0.8), 0.25, 0.05)
		# أعمدة قريبة من مسار المشي (ترمي ظل الفانوس)
	for px in [5.0, 13.0]:
		var pl := plane("res://art/pillar.png", "res://art/pillar_n.png", Vector2(2.9, 3.2), Vector3(px, 1.5, -1.6), true, Color(0.8, 0.8, 0.85), true)
	# مقدمة المشهد: ظلال سوداء قريبة تمر قدام الكاميرا
	var fgx := 1.0
	for i in 8:
		var k: int = [0, 1, 2, 3, 4, 1, 0, 2][i]
		var img: Texture2D = tex("res://art/fg_%d.png" % k)
		var h: float = img.get_height() / 581.0 * 2.2
		var w := h * img.get_width() / img.get_height()
		var fq := plane("res://art/fg_%d.png" % k, "", Vector2(w, h), Vector3(fgx, h * 0.5 - 0.08, 5.0), false, Color(1, 1, 1))
		fgx += randf_range(10.0, 15.0)

	# البطل
	hero = load("res://hero3d/walk.glb").instantiate()
	add_child(hero)
	hero.rotation_degrees.y = 70
	skel = hero.find_child("Skeleton3D", true, false)
	anim = hero.find_child("AnimationPlayer", true, false)
	var aname: String = anim.get_animation_list()[0]
	var a := anim.get_animation(aname)
	a.loop_mode = Animation.LOOP_LINEAR
	speed = _strip_root_motion(a)
	anim.play(aname)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.speed_scale = 0.8
	speed *= 0.8
	controlled = not OS.get_cmdline_user_args().has("--preview") and not OS.get_cmdline_args().has("--write-movie")
	_toonify(hero)
	_layer(hero)
	hand_bone = skel.find_bone("RightHand")

	# ظل التلامس
	blob = MeshInstance3D.new()
	var bq := QuadMesh.new(); bq.size = Vector2(1.0, 0.5); blob.mesh = bq
	var bm := StandardMaterial3D.new(); bm.albedo_texture = radial(128, 2.0); bm.albedo_color = Color(0, 0, 0, 0.6)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blob.material_override = bm; blob.rotation_degrees.x = -90
	add_child(blob)

	# الفانوس
	lantern = Node3D.new(); add_child(lantern)
	var ls := Sprite3D.new()
	ls.texture = tex("res://art/lantern.png")
	ls.pixel_size = 0.30 / 98.0
	ls.centered = false
	ls.offset = Vector2(-22.6, -98)          # المقبض فوق عند نقطة التعليق
	ls.shaded = true
	ls.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	lantern.add_child(ls)
	ls.position = Vector3(0, 0, 0.06)
	lan_light = OmniLight3D.new()
	lan_light.position = Vector3(0, -0.19, 0.12)
	lan_light.omni_range = 7.0
	lan_light.omni_attenuation = 2.0
	lan_light.light_color = Color(1.0, 0.62, 0.3)
	lan_light.light_energy = 2.4
	lan_light.shadow_enabled = true
	lan_light.shadow_blur = 2.5
	lantern.add_child(lan_light)
	halo = Sprite3D.new()
	halo.texture = radial(128, 3.0)
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.pixel_size = 0.9 / 128.0
	halo.position = lan_light.position + Vector3(0, 0, 0.05)
	halo.modulate = Color(1.0, 0.7, 0.35, 0.5)
	halo.shaded = false
	halo.no_depth_test = false
	var hm := StandardMaterial3D.new()
	lantern.add_child(halo)
	var flame := Sprite3D.new()
	flame.texture = radial(64, 3.0)
	flame.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flame.pixel_size = 0.10 / 64.0
	flame.position = lan_light.position + Vector3(0, 0, 0.06)
	flame.modulate = Color(1.6, 1.1, 0.6, 1)
	lantern.add_child(flame)

	cam = Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(1.0, 1.35, 9.8)
	var mnn: Node3D = get_node("Moon"); remove_child(mnn); cam.add_child(mnn); mnn.position = Vector3(-6.2, 3.3, -18.0); (mnn as Sprite3D).no_depth_test = true; (mnn as Sprite3D).render_priority = 10; (mnn as Sprite3D).pixel_size = 0.0065
	var gl := Sprite3D.new(); gl.texture = tex("res://art/moonglow.png"); gl.pixel_size = 0.04; gl.shaded = false; gl.no_depth_test = true; gl.render_priority = 9; gl.modulate = Color(1,1,1,0.8)
	cam.add_child(gl); gl.position = mnn.position + Vector3(0, 0, 0.1)
	cam.rotation_degrees.x = -2
	add_child(cam)
	cam.make_current()

	var cl := CanvasLayer.new(); add_child(cl)
	var post := ColorRect.new()
	post.size = Vector2(1280, 720)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new(); sm.shader = load("res://fx/grade.gdshader"); post.material = sm
	cl.add_child(post)

func _layer_quad(texp: String, normp: String, size: Vector2, pos: Vector3, lit_amt: float, emit: float, mirror := false) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = size; m.mesh = q
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex(texp)
	mat.roughness = 1.0; mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	if lit_amt <= 0.0:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(emit, emit, emit)
	else:
		mat.albedo_color = Color(lit_amt, lit_amt, lit_amt)
		mat.emission_enabled = true; mat.emission_texture = tex(texp); mat.emission_energy_multiplier = emit
		if normp != "":
			mat.normal_enabled = true; mat.normal_texture = tex(normp)
	# نقص الجزء السفلي من اللوحة، ونعكس كل لوحة ثانية عشان ما يبان خط التكرار
	mat.uv1_scale = Vector3(-1.0 if mirror else 1.0, 580.0 / 672.0, 1)
	mat.uv1_offset = Vector3(1.0 if mirror else 0.0, 0, 0)
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position = pos
	add_child(m)

func _fog_band(pos: Vector3, size: Vector2, alpha: float, spd: float) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = size; m.mesh = q
	var sm := ShaderMaterial.new(); var sh := Shader.new()
	sh.code = """shader_type spatial; render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform float a = 0.5; uniform float spd = 0.02;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
 return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
void fragment(){
 vec2 uv = UV * vec2(40.0, 2.0);
 float f = n(uv + vec2(TIME*spd*20.0, 0.0))*0.5 + n(uv*2.3 - vec2(TIME*spd*31.0, 0.0))*0.3 + n(uv*5.1 + vec2(TIME*spd*45.0,0.0))*0.2;
 float v = pow(sin(UV.y * 3.14159), 1.5);
 ALBEDO = vec3(0.12, 0.115, 0.115);
 ALPHA = clamp(a * v * (0.6 + f * 0.55), 0.0, 1.0);
}"""
	sm.shader = sh
	sm.set_shader_parameter("a", alpha); sm.set_shader_parameter("spd", spd)
	m.material_override = sm
	m.position = pos
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

# مشية حذرة: انحناء للأمام، الرأس ثابت، والفانوس مرفوع قدام الصدر بثبات
var hold_t := Vector3.ZERO
func _rot_bone_global(b: int, q: Quaternion) -> void:
	var gp := skel.get_bone_global_pose(b)
	gp.basis = Basis(q) * gp.basis
	skel.set_bone_global_pose(b, gp)

func _aim_bone(b: int, child: int, to: Vector3, w := 1.0) -> void:
	var gp := skel.get_bone_global_pose(b)
	var cur := (skel.get_bone_global_pose(child).origin - gp.origin).normalized()
	var want := (to - gp.origin).normalized()
	if cur.dot(want) > 0.9999: return
	gp.basis = Basis(Quaternion.IDENTITY.slerp(Quaternion(cur, want), w)) * gp.basis
	skel.set_bone_global_pose(b, gp)

func _ik(up: String, fo: String, hn: String, target: Vector3, pole: Vector3, w: float) -> void:
	var ua := skel.find_bone(up); var fa := skel.find_bone(fo); var hd := skel.find_bone(hn)
	var sh := skel.get_bone_global_pose(ua).origin
	var a := sh.distance_to(skel.get_bone_global_pose(fa).origin)
	var bl := skel.get_bone_global_pose(fa).origin.distance_to(skel.get_bone_global_pose(hd).origin)
	var d := clampf(sh.distance_to(target), 1.0, a + bl - 0.5)
	var dir := (target - sh).normalized()
	var ca := clampf((a * a + d * d - bl * bl) / (2.0 * a * d), -1.0, 1.0)
	var pn := pole.normalized()
	var side := (pn - dir * pn.dot(dir)).normalized()
	var elbow := sh + dir * a * ca + side * a * sqrt(1.0 - ca * ca)
	_aim_bone(ua, fa, elbow, w)
	_aim_bone(fa, hd, target, w)

func _pose_cautious(delta: float) -> void:
	var sp := skel.find_bone("Spine01")
	_rot_bone_global(sp, Quaternion(Vector3.RIGHT, deg_to_rad(6.0 - recoil * 7.0)))
	_rot_bone_global(skel.find_bone("neck"), Quaternion(Vector3.RIGHT, deg_to_rad(-4.0)))
	var chest := skel.get_bone_global_pose(skel.find_bone("Spine")).origin
	var rpole := Vector3(-0.6, -1.0, -0.2); var lpole := Vector3(0.6, -1.0, -0.2)
	if state == "aim":
		# التصويب: الأخمص على الكتف اليمين، اليد اليسار تحت السبطانة
		_ik("RightArm", "RightForeArm", "RightHand", chest + Vector3(-10.0, 2.0, 16.0 - recoil * 6.0), rpole, 1.0)
		_ik("LeftArm", "LeftForeArm", "LeftHand", chest + Vector3(-4.0, 0.0, 46.0 - recoil * 6.0), lpole, 1.0)
		return
	if state == "stab":
		var k := stab_t / STAB_TIME          # ١ ← ٠
		var thrust := sin((1.0 - k) * PI)    # يطلع ويرجع
		_ik("RightArm", "RightForeArm", "RightHand", chest + Vector3(-6.0, -6.0, 14.0 + thrust * 44.0), rpole, 1.0)
		_ik("LeftArm", "LeftForeArm", "LeftHand", chest + Vector3(26.0, -40.0, -14.0), lpole, 0.8)
		return
	# المشي: الفانوس مرفوع قدام الصدر يتبع الجسم بتأخير بسيط
	var goal := Vector3(chest.x - 9.0, chest.y - 10.0, chest.z + 34.0)
	if hold_t == Vector3.ZERO: hold_t = goal
	hold_t = hold_t.lerp(goal, 1.0 - exp(-delta * 5.0))
	# الفانوس باليد البعيدة عن الكاميرا: يمين لما يمشي يمين، ويسار لما يمشي يسار
	var mir := facing < 0.0
	if mir:
		_ik("LeftArm", "LeftForeArm", "LeftHand", Vector3(-hold_t.x + 2.0 * chest.x, hold_t.y, hold_t.z), lpole, 0.75)
	else:
		_ik("RightArm", "RightForeArm", "RightHand", hold_t, rpole, 0.75)
	var o := "Right" if mir else "Left"
	var sg := -1.0 if mir else 1.0
	var la := skel.find_bone(o + "Arm"); var lf := skel.find_bone(o + "ForeArm"); var lh := skel.find_bone(o + "Hand")
	var lsh := skel.get_bone_global_pose(la).origin
	_aim_bone(la, lf, lsh + Vector3(3.0 * sg, -24.0, 2.0), 0.45)
	_aim_bone(lf, lh, skel.get_bone_global_pose(lf).origin + Vector3(-2.0 * sg, -18.0, 8.0), 0.4)

func _strip_root_motion(a: Animation) -> float:
	# نشيل حركة الورك للأمام من المقطع ونرجعها كسرعة ثابتة للشخصية
	for tr in a.get_track_count():
		if a.track_get_type(tr) == Animation.TYPE_POSITION_3D and str(a.track_get_path(tr)).ends_with(":Hips"):
			var k := a.track_get_key_count(tr)
			if k < 2: return 1.2
			var p0: Vector3 = a.track_get_key_value(tr, 0)
			var p1: Vector3 = a.track_get_key_value(tr, k - 1)
			var drift := p1 - p0
			var hor := Vector3(drift.x, 0, drift.z)
			for i in k:
				var tt := a.track_get_key_time(tr, i) / a.length
				var v: Vector3 = a.track_get_key_value(tr, i)
				a.track_set_key_value(tr, i, v - hor * tt)
			return hor.length() / a.length if hor.length() > 0.05 else -1.0
	return -1.0

func _toonify(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var src = mi.mesh.surface_get_material(s)
			var sm := ShaderMaterial.new()
			sm.shader = load("res://fx/toon.gdshader")
			if src is StandardMaterial3D:
				sm.set_shader_parameter("albedo_tex", src.albedo_texture)
			var ol := ShaderMaterial.new()
			ol.shader = load("res://fx/outline.gdshader")
			sm.next_pass = ol
			mi.set_surface_override_material(s, sm)
	for c in n.get_children():
		_toonify(c)

func _process(delta: float) -> void:
	t += delta
	if rifle == null:
		_setup_play()
	_update_combat(delta)
	if speed < 0.0:
		speed = 1.25 * 0.8
	# رسم على اثنين: البطل يتحرك بلقطات ثابتة (STEP_FPS) والباقي بكامل الإطارات
	step_acc += delta
	if step_acc >= 1.0 / STEP_FPS:
		var dt := step_acc
		step_acc = 0.0
		var mv := 1.0
		if controlled:
			mv = move_dir if state == "walk" else 0.0
			if mv != 0.0: facing = signf(mv)
			hero.rotation_degrees.y = 70.0 if facing > 0.0 else -70.0
		hero.position.x += speed * dt * mv
		if mv != 0.0:
			anim.advance(dt)
		else:
			anim.seek(0.0, true)
		_pose_cautious(dt)
		_place_weapons()
	# الفانوس: بندول معلّق في اليد
	hand_bone = skel.find_bone("RightHand" if (state == "walk" and facing > 0.0) else "LeftHand")
	if hand_bone >= 0:
		var hp := skel.global_transform * skel.get_bone_global_pose(hand_bone).origin
		hp += Vector3(0.0, -0.06, 0.05)
		var v: Vector3 = (hp - prev_hand) / maxf(delta, 0.001)
		var acc: Vector3 = (v - prev_hv) / maxf(delta, 0.001)
		if t < 0.1: acc = Vector3.ZERO; v = Vector3.ZERO
		prev_hand = hp; prev_hv = v
		var L := 0.22
		var aa: float = -(9.8 / L) * sin(lan_ang) - (acc.x / L) * cos(lan_ang) * 0.12 - lan_vel * 6.0
		lan_vel += clampf(aa, -80.0, 80.0) * delta
		lan_ang = clampf(lan_ang + lan_vel * delta, -0.7, 0.7)
		lantern.global_position = hp
		lantern.rotation = Vector3(0, 0, lan_ang)
	# رجفة اللهب
	var turb := 0.5
	var f := noise.get_noise_1d(t * 0.9) * 0.6 + noise.get_noise_1d(t * 2.3 + 100) * 0.4
	gutter_t -= delta
	if gutter_t <= 0.0:
		gutter_t = randf_range(1.5, 4.0)
		if randf() < 0.4: gutter_goal = randf_range(0.12, 0.25)
	gutter = lerpf(gutter, gutter_goal, 1.0 - exp(-delta * 4.0)); gutter_goal = move_toward(gutter_goal, 0.0, delta * 0.3)
	var amt := 1.0 + f * 0.25 - gutter
	var warm := clampf(0.5 + f * 0.7, 0.0, 1.0)
	var col := Color(1.0, 0.5, 0.2).lerp(Color(1.0, 0.75, 0.42), warm)
	lan_light.light_energy = 3.4 * amt
	lan_light.light_color = col
	lan_light.omni_range = 7.0 * (0.98 + f * 0.02)
	lan_light.position = Vector3(0, -0.19, 0.12) + Vector3(noise.get_noise_1d(t * 9 + 50), noise.get_noise_1d(t * 9 + 80), 0) * 0.0
	halo.modulate = Color(col.r, col.g, col.b, 0.35 * amt)
	# ظل التلامس وأثر الأقدام
	blob.global_position = Vector3(hero.global_position.x, 0.005, hero.global_position.z)
	for fb in ["LeftFoot", "RightFoot"]:
		var bi := skel.find_bone(fb)
		var fp := skel.global_transform * skel.get_bone_global_pose(bi).origin
		var down := fp.y < 0.11
		if down and not foot_down[fb] and t > 0.2:
			_print_at(fp)
			if sfx.size() > 0:
				step_i = (step_i + 1) % 3
				sfx["step_sand_%d" % step_i].play()
		foot_down[fb] = down
	# الكاميرا تلحق بنعومة
	var target := Vector3(hero.position.x + 0.9 * facing, 1.35, 9.8)
	cam.position = cam.position.lerp(target, 1.0 - exp(-delta * 3.0))

func _print_at(fp: Vector3) -> void:
	var m := MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(0.26, 0.11); m.mesh = q
	var mat := StandardMaterial3D.new(); mat.albedo_texture = radial(64, 1.5)
	mat.albedo_color = Color(0.13, 0.09, 0.06, 0.6); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.rotation_degrees.x = -90
	m.position = Vector3(fp.x + 0.05, 0.004, fp.z)
	add_child(m)
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 8.0)
	tw.tween_callback(m.queue_free)
	var p := CPUParticles3D.new()
	p.position = Vector3(fp.x + 0.08, 0.03, fp.z)
	p.one_shot = true; p.emitting = true; p.amount = 16; p.lifetime = 0.9; p.explosiveness = 0.95
	p.direction = Vector3(-0.3, 1, 0); p.spread = 50
	p.initial_velocity_min = 0.2; p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, -1.2, 0); p.damping_min = 0.4; p.damping_max = 0.8
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.4
	var pm := QuadMesh.new(); pm.size = Vector2(0.03, 0.03)
	var pmat := StandardMaterial3D.new(); pmat.albedo_texture = radial(32, 2.0); pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pmat.vertex_color_use_as_albedo = true
	pm.material = pmat; p.mesh = pm
	var cr := Gradient.new(); cr.colors = PackedColorArray([Color(0.7, 0.58, 0.42, 0.6), Color(0.7, 0.58, 0.42, 0.0)]); p.color_ramp = cr
	add_child(p)
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)

func _layer(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers = 1 | 2
	for c in n.get_children():
		_layer(c)


# =================== اللعب ===================

func _mat(c: Color) -> Material:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://fx/toon.gdshader")
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8); img.fill(c)
	sm.set_shader_parameter("albedo_tex", ImageTexture.create_from_image(img))
	var ol := ShaderMaterial.new(); ol.shader = load("res://fx/outline.gdshader"); sm.next_pass = ol
	return sm

func _box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b
	m.material_override = _mat(c); m.position = pos; m.layers = 1 | 2
	parent.add_child(m)

func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = r; cy.bottom_radius = r; cy.height = h; cy.radial_segments = 8
	m.mesh = cy; m.material_override = _mat(c); m.position = pos; m.rotation_degrees.x = 90; m.layers = 1 | 2
	parent.add_child(m)

func _setup_play() -> void:
	# البندقية (أم خمس، مغلاق): الأصل عند قبضة اليد، والسبطانة باتجاه -Z
	rifle = Node3D.new(); add_child(rifle)
	var wood := Color(0.33, 0.2, 0.11); var steel := Color(0.16, 0.16, 0.17)
	_box(rifle, Vector3(0.045, 0.11, 0.30), Vector3(0, -0.03, 0.2), wood)        # الأخمص
	_box(rifle, Vector3(0.04, 0.06, 0.52), Vector3(0, -0.005, -0.27), wood)     # الخشب الأمامي
	_cyl(rifle, 0.011, 0.78, Vector3(0, 0.025, -0.36), steel)                  # السبطانة
	_box(rifle, Vector3(0.04, 0.045, 0.16), Vector3(0, 0.025, 0.0), steel)      # جسم المغلاق
	_box(rifle, Vector3(0.07, 0.012, 0.012), Vector3(0.045, 0.04, 0.03), steel) # ذراع المغلاق
	muzzle_light = OmniLight3D.new(); muzzle_light.light_color = Color(1.0, 0.75, 0.4); muzzle_light.light_energy = 0.0
	muzzle_light.omni_range = 9.0; muzzle_light.shadow_enabled = true; muzzle_light.position = Vector3(0, 0.03, -0.8)
	rifle.add_child(muzzle_light)
	muzzle_flash = Sprite3D.new(); muzzle_flash.texture = radial(64, 2.5); muzzle_flash.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	muzzle_flash.pixel_size = 0.5 / 64.0; muzzle_flash.shaded = false; muzzle_flash.modulate = Color(1.8, 1.3, 0.7, 0.0)
	muzzle_flash.position = Vector3(0, 0.03, -0.85); rifle.add_child(muzzle_flash)
	# الخنجر: نصل معقوف قصير ومقبض
	khanjar = Node3D.new(); add_child(khanjar)
	_box(khanjar, Vector3(0.03, 0.03, 0.11), Vector3(0, 0, 0.05), Color(0.25, 0.17, 0.1))
	_box(khanjar, Vector3(0.008, 0.035, 0.19), Vector3(0, 0.01, -0.09), Color(0.62, 0.6, 0.58))
	_box(khanjar, Vector3(0.008, 0.03, 0.07), Vector3(0, 0.04, -0.2), Color(0.62, 0.6, 0.58))
	# الأصوات
	for n in ["rifle_fire", "rifle_reload", "rifle_empty", "khanjar", "step_sand_0", "step_sand_1", "step_sand_2"]:
		var pl := AudioStreamPlayer.new(); pl.stream = load("res://audio/%s.wav" % n); add_child(pl); sfx[n] = pl
	var amb := AudioStreamPlayer.new(); amb.stream = load("res://audio/amb_desert.wav"); amb.volume_db = -8.0; add_child(amb)
	(amb.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
	(amb.stream as AudioStreamWAV).loop_end = (amb.stream as AudioStreamWAV).data.size() / 4
	amb.play()
	if controlled:
		hud = load("res://ui/hud.gd").new(); add_child(hud)
		hud.world = self
	_place_weapons()

func _bone_xf(n: String) -> Transform3D:
	var xf := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))
	xf.basis = xf.basis.orthonormalized()
	return xf

func _place_weapons() -> void:
	if rifle == null: return
	var rh := _bone_xf("RightHand"); var lh := _bone_xf("LeftHand")
	if state == "aim":
		var fwd := (lh.origin - rh.origin).normalized()
		rifle.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), rh.origin + Vector3(0, 0.02, 0))
	else:
		# على الظهر بالمائل
		var sp := _bone_xf("Spine")
		var back := -sp.basis.z
		var b := sp.basis * Basis(Vector3.BACK, deg_to_rad(-35.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
		rifle.global_transform = Transform3D(b, sp.origin + back * 0.17 + Vector3(0, -0.05, 0))
	if state == "stab":
		var dirf := rh.basis.y.normalized()
		var hf := hero.global_transform.basis.z.normalized()
		khanjar.global_transform = Transform3D(Basis.looking_at(hf, Vector3.UP), rh.origin + hf * 0.05)
	else:
		var hp := _bone_xf("Hips")
		khanjar.global_transform = Transform3D(hp.basis * Basis(Vector3.RIGHT, deg_to_rad(-70.0)), hp.origin + hp.basis.z * 0.14 + Vector3(0, -0.02, 0))

func _unhandled_input(e: InputEvent) -> void:
	if not controlled: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_J: toggle_aim()
			KEY_K: fire()
			KEY_L: stab()
			KEY_R: reload()

func set_move(d: float) -> void:
	move_dir = d

func toggle_aim() -> void:
	if state == "walk": state = "aim"
	elif state == "aim": state = "walk"

func fire() -> void:
	if state != "aim" or bolt_t > 0.0: return
	if ammo <= 0:
		sfx["rifle_empty"].play(); return
	ammo -= 1
	bolt_t = BOLT_TIME
	recoil = 1.0
	sfx["rifle_fire"].play()
	muzzle_light.light_energy = 9.0
	muzzle_flash.modulate.a = 1.0
	# غبار حيث تضرب الرصاصة الرمل قدام
	var hit := Vector3(hero.position.x + facing * randf_range(6.0, 9.0), 0.02, hero.position.z)
	_puff(hit, 40, 1.6)
	get_tree().create_timer(0.45).timeout.connect(func(): sfx["rifle_reload"].play())

func stab() -> void:
	if state == "stab" or state == "reload": return
	state = "stab"; stab_t = STAB_TIME
	sfx["khanjar"].play()

func reload() -> void:
	if ammo >= 5 or state == "stab" or state == "reload": return
	state = "reload"; reload_t = RELOAD_TIME
	sfx["rifle_reload"].play()

func _update_combat(delta: float) -> void:
	if not controlled:
		return
	move_dir = Input.get_axis("ui_left", "ui_right") if hud == null or hud.touch_dir == 0.0 else hud.touch_dir
	bolt_t = maxf(bolt_t - delta, 0.0)
	recoil = move_toward(recoil, 0.0, delta * 5.0)
	if muzzle_light:
		muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, delta * 120.0)
		muzzle_flash.modulate.a = move_toward(muzzle_flash.modulate.a, 0.0, delta * 14.0)
	if state == "stab":
		stab_t -= delta
		if stab_t <= 0.0: state = "walk"
	if state == "reload":
		reload_t -= delta
		if reload_t <= 0.0:
			ammo = 5; state = "walk"
	if hud: hud.update_status(ammo, state)

func _puff(at: Vector3, n: int, sz: float) -> void:
	var p := CPUParticles3D.new()
	p.position = at
	p.one_shot = true; p.emitting = true; p.amount = n; p.lifetime = 1.2; p.explosiveness = 0.95
	p.direction = Vector3(0, 1, 0); p.spread = 40
	p.initial_velocity_min = 0.4 * sz; p.initial_velocity_max = 1.0 * sz
	p.gravity = Vector3(0, -1.5, 0); p.damping_min = 0.5; p.damping_max = 1.0
	var pm := QuadMesh.new(); pm.size = Vector2(0.06, 0.06)
	var pmat := StandardMaterial3D.new(); pmat.albedo_texture = radial(32, 2.0); pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pmat.vertex_color_use_as_albedo = true
	pm.material = pmat; p.mesh = pm
	var cr := Gradient.new(); cr.colors = PackedColorArray([Color(0.45, 0.38, 0.3, 0.7), Color(0.45, 0.38, 0.3, 0.0)]); p.color_ramp = cr
	add_child(p)
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)
