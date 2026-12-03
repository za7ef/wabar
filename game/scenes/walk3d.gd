extends Node3D
## معاينة ٢.٥D: شخصية ثلاثية الأبعاد بتظليل كرتوني تمشي فوق طبقات مرسومة،
## والفانوس مصدر ضوء حقيقي بظلال، مع ضباب وحبيبات فيلم.

const WALK_TIME := 9.0

var hero: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var lantern: Node3D
var lan_light: OmniLight3D
var hero_light: OmniLight3D
var foot_min := {}
var hiss: AudioStreamPlayer
var amb: AudioStreamPlayer
var step_count := 0
var was_turning := false
var last_state := "walk"
var _fp_tex: Texture2D
var lan_flame: MeshInstance3D
var lan_globe: MeshInstance3D
var bolt_arm: Node3D
var round_in_hand: Node3D
var cyc_t := 0.0
var snd_done := {}
var gust_t := 6.0
var reload_n := 5
var reload_dur := 3.6
var sky: MeshInstance3D
var moon_spr: Sprite3D
var moon_glow: Sprite3D
var aim_w := 0.0
var back_to := "walk"
var yaw := 70.0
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
		_layer_quad("res://art/mid.png", "res://art/mid_n.png", Vector2(22, 8.05), Vector3(i * 22, 2.9, -7.5), 0.35, 1.45, false)
	# القمر: يسار فوق، نفس جهة الضوء
	# طبقة السماء: أبعد شي، تتبع الكاميرا، وأفتح عند القمر
	sky = MeshInstance3D.new(); var skq := QuadMesh.new(); skq.size = Vector2(140, 50); sky.mesh = skq
	var skm := ShaderMaterial.new(); var sks := Shader.new()
	sks.code = """shader_type spatial; render_mode unshaded, cull_disabled, fog_disabled;
uniform vec2 moon_uv = vec2(0.42, 0.25);
void fragment(){
 vec2 d = (UV - moon_uv) * vec2(2.8, 1.0);
 float glow = exp(-dot(d, d) * 9.0) * 0.55 + exp(-dot(d, d) * 1.6) * 0.35;
 float h = smoothstep(0.0, 0.75, UV.y);
 vec3 top = vec3(0.03, 0.032, 0.045); vec3 hor = vec3(0.075, 0.07, 0.075);
 ALBEDO = mix(top, hor, h) + vec3(0.20, 0.21, 0.25) * glow;
}"""
	skm.shader = sks; sky.material_override = skm; sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.position = Vector3(0, 8.0, -60.0)
	add_child(sky)
	# القمر: في السماء خلف كل المباني، يتحرك ببطء شديد مع الكاميرا (منظور بعيد)
	moon_spr = Sprite3D.new(); moon_spr.texture = tex("res://art/moon.png"); moon_spr.pixel_size = 0.013
	moon_spr.shaded = false; moon_spr.material_override = _nofog(moon_spr.texture, Color(1, 1, 1, 1)); moon_spr.name = "Moon"
	add_child(moon_spr)
	moon_glow = Sprite3D.new(); moon_glow.texture = tex("res://art/moonglow.png"); moon_glow.pixel_size = 0.09
	moon_glow.material_override = _nofog(moon_glow.texture, Color(1, 1, 1, 0.55))
	add_child(moon_glow)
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
	var lo0 := _lowest_foot(a.length)
	_shorten_stride(a, STRIDE)
	hero_y = lo0 - _lowest_foot(a.length)
	hero.position.y = hero_y
	_find_contacts(a.length)
	controlled = not OS.get_cmdline_user_args().has("--preview") and not OS.get_cmdline_args().has("--write-movie")
	_toonify(hero)
	_wind_setup()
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
	_build_lantern()
	lantern.scale = Vector3.ONE * 1.25
	lan_light = OmniLight3D.new()
	lan_light.position = Vector3(0, -0.17, 0.0)
	lan_light.omni_range = 7.0
	lan_light.omni_attenuation = 2.0
	lan_light.light_color = Color(1.0, 0.62, 0.3)
	lan_light.light_energy = 2.4
	# ظل الفانوس من مجسم منخفض التفاصيل يرسم زعانف مضلعة على الرمل، فنكتفي بظل القمر
	lan_light.shadow_enabled = false
	lan_light.light_cull_mask = 1
	lantern.add_child(lan_light)
	# ضوء الفانوس على البطل: مستقل وأخف، ومن جهة الكاميرا حتى لا يحرق الثوب والسروال من الداخل
	hero_light = OmniLight3D.new()
	hero_light.light_cull_mask = 2
	hero_light.omni_range = 1.8
	hero_light.omni_attenuation = 1.5
	hero_light.shadow_enabled = false
	add_child(hero_light)
	halo = Sprite3D.new()
	halo.texture = radial(128, 3.0)
	halo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	halo.pixel_size = 0.55 / 128.0
	halo.position = lan_light.position
	halo.modulate = Color(1.0, 0.7, 0.35, 0.5)
	halo.shaded = false
	halo.no_depth_test = false
	var hm := StandardMaterial3D.new()
	lantern.add_child(halo)
	var flame := Sprite3D.new()
	flame.texture = radial(64, 3.0)
	flame.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	flame.pixel_size = 0.035 / 64.0
	flame.position = lan_light.position + Vector3(0, 0, 0.06)
	flame.modulate = Color(1.6, 1.1, 0.6, 1)
	lantern.add_child(flame)

	cam = Camera3D.new()
	cam.fov = 28
	cam.position = Vector3(1.0, 1.35, 9.8)
	cam.rotation_degrees.x = -2
	add_child(cam)
	cam.make_current()

	var cl := CanvasLayer.new(); add_child(cl)
	var post := ColorRect.new()
	post.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	if texp.ends_with(".png"):
		# السماء في اللوحة شفافة، فيظهر من خلفها طبقة السماء والقمر
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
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
	if aim_w > 0.0 and state != "stab":
		var e := aim_w * aim_w * (3.0 - 2.0 * aim_w)
		var fr := _rifle_frame(chest)
		_ik("LeftArm", "LeftForeArm", "LeftHand", fr[1], lpole, e)
		_ik("RightArm", "RightForeArm", "RightHand", _right_hand_target(chest, fr), rpole, e)
		if e > 0.99: return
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
		speed = 1.375 * 0.8 * STRIDE_SPEED   # مقاسة: القدم المرتكزة تثبت بالأرض (فحص الانزلاق في tests/device_check.gd)
	# رسم على اثنين: البطل يتحرك بلقطات ثابتة (STEP_FPS) والباقي بكامل الإطارات
	step_acc += delta
	if step_acc >= 1.0 / STEP_FPS:
		var dt := step_acc
		step_acc = 0.0
		var mv := 1.0
		if controlled:
			mv = move_dir if state == "walk" else 0.0
			if mv != 0.0: facing = signf(mv)
		var goal_yaw := 70.0 if facing > 0.0 else -70.0
		# يلتف عبر الجهة اللي تواجه الكاميرا بدل القفز (حوالي ثلث ثانية)
		yaw = move_toward(yaw, goal_yaw, 420.0 * dt)
		hero.rotation_degrees.y = yaw
		if absf(yaw - goal_yaw) > 30.0: mv = 0.0
		hero.position.x += speed * dt * mv
		if mv != 0.0:
			var p0 := anim.current_animation_position
			anim.advance(dt)
			_check_contacts(p0, anim.current_animation_position)
		else:
			anim.seek(0.0, true)
		var aim_goal := 1.0 if state == "aim" or state == "reload" else 0.0
		aim_w = move_toward(aim_w, aim_goal, dt / 0.28)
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
		aa += wind_vec.x * (6.0 + 4.0 * noise.get_noise_1d(t * 3.0 + 400.0))   # دفعة الريح على الفانوس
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
	hero_light.light_energy = 0.55 * amt
	hero_light.light_color = col
	hero_light.global_position = lantern.global_position + Vector3(0, 0.15, 0.7)
	lan_light.omni_range = 7.0 * (0.98 + f * 0.02)
	lan_light.position = Vector3(0, -0.19, 0.12) + Vector3(noise.get_noise_1d(t * 9 + 50), noise.get_noise_1d(t * 9 + 80), 0) * 0.0
	halo.modulate = Color(col.r, col.g, col.b, 0.16 * amt)
	if hiss: hiss.volume_db = -31.0 + f * 5.0 - gutter * 10.0
	lan_flame.scale = Vector3(1.0, 1.0 + f * 0.25 - wind * 0.15, 1.0) * (0.85 + amt * 0.15)
	# اللهب ينحني مع الريح ويرجف أكثر في الهبّات
	lan_flame.rotation.z = -lantern.rotation.z - wind_vec.x * (0.35 + 0.25 * noise.get_noise_1d(t * 14.0 + 7.0))
	_update_wind(delta)
	_update_crickets(delta)
	(lan_globe.material_override as StandardMaterial3D).emission_energy_multiplier = 0.35 * amt
	# ظل التلامس وأثر الأقدام
	blob.global_position = Vector3(hero.global_position.x, 0.005, hero.global_position.z)
	for fb in ["LeftFoot", "RightFoot"]:
		var bi := skel.find_bone(fb)
		var fp := skel.global_transform * skel.get_bone_global_pose(bi).origin
		foot_min[fb] = minf(float(foot_min.get(fb, 9.0)) + 0.0005, fp.y)
		foot_down[fb] = fp.y < foot_min[fb] + 0.035
	# الكاميرا تلحق بنعومة
	var target := Vector3(hero.position.x + 0.9 * facing, 1.35, 9.8)
	cam.position = cam.position.lerp(target, 1.0 - exp(-delta * 3.0))
	_place_sky()

func _print_at(fp: Vector3) -> void:
	var m := MeshInstance3D.new()
	# أثر القدم: حفرة بيضاوية (كعب ومقدمة) داكنة بحافة رمل فاتحة، مضاءة بالفانوس
	var q := QuadMesh.new(); q.size = Vector2(0.24, 0.10); m.mesh = q
	var mat := StandardMaterial3D.new(); mat.albedo_texture = footprint_tex()
	mat.albedo_color = Color(1, 1, 1, 0.9); mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 1.0; mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.render_priority = 1
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation_degrees = Vector3(-90, 0 if facing > 0.0 else 180, 0)
	# مرفوعة ١٫٥ سم عن الأرض عشان ما تختفي بسبب دقة العمق في الجوال
	m.position = Vector3(fp.x + 0.04 * facing, 0.015, fp.z)
	add_child(m)
	var tw := create_tween()
	tw.tween_interval(8.0)
	tw.tween_property(mat, "albedo_color:a", 0.0, 12.0)
	tw.tween_callback(m.queue_free)
	var p := CPUParticles3D.new()
	p.position = Vector3(fp.x + 0.08, 0.03, fp.z)
	p.one_shot = true; p.emitting = true; p.amount = 26; p.lifetime = 1.0; p.explosiveness = 0.95
	p.direction = Vector3(-0.5 * facing, 1, 0); p.spread = 45
	p.initial_velocity_min = 0.2; p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, -1.2, 0); p.damping_min = 0.4; p.damping_max = 0.8
	p.scale_amount_min = 0.5; p.scale_amount_max = 1.4
	var pm := QuadMesh.new(); pm.size = Vector2(0.06, 0.06)
	var pmat := StandardMaterial3D.new(); pmat.albedo_texture = radial(32, 2.0); pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; pmat.vertex_color_use_as_albedo = true
	pmat.roughness = 1.0
	pm.material = pmat; p.mesh = pm
	var cr := Gradient.new(); cr.colors = PackedColorArray([Color(0.85, 0.7, 0.5, 0.85), Color(0.85, 0.7, 0.5, 0.0)]); p.color_ramp = cr
	add_child(p)
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)

func _layer(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers = 2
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
	m.material_override = _mat(c); m.position = pos; m.layers = 2
	parent.add_child(m)

func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = r; cy.bottom_radius = r; cy.height = h; cy.radial_segments = 8
	m.mesh = cy; m.material_override = _mat(c); m.position = pos; m.rotation_degrees.x = 90; m.layers = 2
	parent.add_child(m)

func _setup_play() -> void:
	# البندقية (أم خمس، مغلاق): الأصل عند قبضة اليد، والسبطانة باتجاه -Z
	rifle = Node3D.new(); add_child(rifle)
	var wood := Color(0.33, 0.2, 0.11); var steel := Color(0.16, 0.16, 0.17)
	_box(rifle, Vector3(0.045, 0.11, 0.30), Vector3(0, -0.03, 0.2), wood)        # الأخمص
	_box(rifle, Vector3(0.04, 0.06, 0.52), Vector3(0, -0.005, -0.27), wood)     # الخشب الأمامي
	_cyl(rifle, 0.011, 0.78, Vector3(0, 0.025, -0.36), steel)                  # السبطانة
	_box(rifle, Vector3(0.04, 0.045, 0.16), Vector3(0, 0.025, 0.0), steel)      # جسم المغلاق
	bolt_arm = Node3D.new(); rifle.add_child(bolt_arm); bolt_arm.position = Vector3(0.0, 0.04, 0.03)
	_box(bolt_arm, Vector3(0.07, 0.012, 0.012), Vector3(0.045, 0.0, 0.0), steel) # ذراع المغلاق
	_box(bolt_arm, Vector3(0.022, 0.022, 0.022), Vector3(0.08, 0.0, 0.0), steel)
	round_in_hand = Node3D.new(); add_child(round_in_hand); round_in_hand.visible = false
	_box(round_in_hand, Vector3(0.011, 0.011, 0.07), Vector3.ZERO, Color(0.62, 0.48, 0.2))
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
	for n in ["rifle_fire", "rifle_empty", "khanjar", "sand_step_0", "sand_step_1", "sand_step_2", "sand_step_3", "sand_step_4", "sand_step_5", "cloth_0", "cloth_1", "cloth_2", "cloth_3", "lantern_clink_0", "lantern_clink_1", "lantern_clink_2", "lantern_clink_3", "bolt_open", "bolt_close", "round_in", "gust_0", "gust_1", "gust_2"]:
		var pl := AudioStreamPlayer.new(); pl.stream = load("res://audio/%s.wav" % n); add_child(pl); sfx[n] = pl
	# الريح: طبقة طويلة (٧٦ ث) أطرافها ممزوجة فما يبان مكان التكرار، وهبّات منفردة عشوائية فوقها
	amb = AudioStreamPlayer.new(); amb.stream = load("res://audio/wind_bed.wav"); amb.volume_db = -6.0; add_child(amb)
	# التكرار مضبوط في ملف الاستيراد (بدون ضغط QOA): حساب نهاية الحلقة من حجم البيانات كان يقصّها
	# لأن البيانات مضغوطة، فيبدأ التشغيل بعد نهاية الحلقة ويسكت على الجهاز.
	amb.play(randf() * 60.0)
	# فحيح لهب الفانوس: خافت جدًا، ويتبع رجفة اللهب
	hiss = AudioStreamPlayer.new(); hiss.stream = load("res://audio/flame_hiss.wav"); hiss.volume_db = -30.0; add_child(hiss)
	hiss.play(randf() * 20.0)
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
	# على الظهر بالمائل
	var sp := _bone_xf("Spine")
	var back := -sp.basis.z
	var b := sp.basis * Basis(Vector3.BACK, deg_to_rad(-35.0)) * Basis(Vector3.RIGHT, deg_to_rad(90.0))
	var on_back := Transform3D(b, sp.origin + back * 0.17 + Vector3(0, -0.05, 0))
	var chest := skel.get_bone_global_pose(skel.find_bone("Spine")).origin
	var fr := _rifle_frame(chest)
	var g := skel.global_transform * (fr[0] as Vector3); var fo := skel.global_transform * (fr[1] as Vector3)
	var fwd := (fo - g).normalized()
	var in_hands := Transform3D(Basis.looking_at(fwd, Vector3.UP).orthonormalized(), g + Vector3(0, 0.02, 0))
	var e := aim_w * aim_w * (3.0 - 2.0 * aim_w)
	rifle.global_transform = on_back.interpolate_with(in_hands, e)
	_update_bolt_and_round()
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
	if state != "aim" or aim_w < 0.95 or bolt_t > 0.0: return
	if ammo <= 0:
		sfx["rifle_empty"].play(); return
	ammo -= 1
	bolt_t = BOLT_TIME
	recoil = 1.0
	sfx["rifle_fire"].play()
	cyc_t = CYCLE_LEN
	snd_done.clear()
	muzzle_light.light_energy = 9.0
	muzzle_flash.modulate.a = 1.0
	# غبار حيث تضرب الرصاصة الرمل قدام
	var hit := Vector3(hero.position.x + facing * randf_range(6.0, 9.0), 0.02, hero.position.z)
	_puff(hit, 40, 1.6)


func stab() -> void:
	if state == "stab" or state == "reload": return
	state = "stab"; stab_t = STAB_TIME
	sfx["khanjar"].play()

func reload() -> void:
	if ammo >= 5 or state == "stab" or state == "reload": return
	back_to = state
	reload_n = 5 - ammo
	reload_dur = 1.0 + reload_n * ROUND_T + 1.05
	reload_t = reload_dur
	snd_done.clear()
	state = "reload"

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
	if cyc_t > 0.0:
		var k0 := CYCLE_LEN - cyc_t
		if k0 >= 0.3 and not snd_done.has("co"): snd_done["co"] = true; sfx["bolt_open"].play()
		if k0 >= 0.5 and not snd_done.has("cc"): snd_done["cc"] = true; sfx["bolt_close"].play()
		cyc_t = maxf(cyc_t - delta, 0.0)
	if state == "reload":
		var k := _reload_k()
		for ev in _reload_events():
			var key := "r%.2f" % ev[0]
			if k >= ev[0] and not snd_done.has(key):
				snd_done[key] = true; sfx[ev[1]].play()
		reload_t -= delta
		if reload_t <= 0.0:
			ammo = 5; state = back_to
	if hud: hud.update_status(ammo, state)
	_cloth_events()
	# هبّة ريح أو فحيح رمل كل فترة عشوائية، بصوت وطبقة مختلفين
	gust_t -= delta
	if gust_t <= 0.0 and sfx.has("gust_0"):
		gust_t = randf_range(9.0, 22.0)
		var gp: AudioStreamPlayer = sfx["gust_%d" % (randi() % 3)]
		gp.volume_db = randf_range(-14.0, -9.0); gp.pitch_scale = randf_range(0.9, 1.1); gp.play()
		gust_start = t; gust_len = gp.stream.get_length() / gp.pitch_scale; gust_gain = db_to_linear(gp.volume_db + 9.0)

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


const MOON_Y := 13.6
func _place_sky() -> void:
	# السماء تمشي مع الكاميرا بالكامل؛ القمر يتأخر عنها شوي (بارالاكس بطيء جدًا)
	sky.position.x = cam.position.x
	var mx := cam.position.x * 0.94 - 13.0
	moon_spr.position = Vector3(mx, MOON_Y, -58.0)
	moon_glow.position = Vector3(mx, MOON_Y, -58.5)
	(sky.material_override as ShaderMaterial).set_shader_parameter("moon_uv", Vector2(0.5 + (mx - cam.position.x) / 140.0, 0.5 - (MOON_Y - sky.position.y) / 50.0))


# =================== الفانوس ===================
# فانوس كيروسين (هريكين) من الثلاثينات: قاعدة خزان، زجاجة منتفخة، قفص أسلاك، غطاء علوي، ومقبض.
# الأصل عند أعلى المقبض (نقطة التعليق في اليد)، والارتفاع الكلي حوالي ٣٠ سم.
func _lan_part(mesh: Mesh, pos: Vector3, c: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.position = pos; m.rotation_degrees = rot
	m.material_override = _mat(c); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = 2
	lantern.add_child(m)
	return m

func _cylm(r1: float, r2: float, h: float, seg := 14) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r2; c.height = h; c.radial_segments = seg; c.rings = 1
	return c

func _build_lantern() -> void:
	var metal := Color(0.13, 0.12, 0.11); var brass := Color(0.22, 0.17, 0.09)
	# المقبض: قوس من قطع صغيرة
	for i in 9:
		var a := lerpf(-PI * 0.5, PI * 0.5, i / 8.0)
		var b := BoxMesh.new(); b.size = Vector3(0.024, 0.006, 0.006)
		_lan_part(b, Vector3(sin(a) * 0.065, -0.045 + cos(a) * 0.045, 0), metal, Vector3(0, 0, -rad_to_deg(a)))
	# الغطاء العلوي (مخروط) والمدخنة
	_lan_part(_cylm(0.016, 0.02, 0.02), Vector3(0, -0.055, 0), metal)
	_lan_part(_cylm(0.02, 0.06, 0.035), Vector3(0, -0.08, 0), metal)
	_lan_part(_cylm(0.062, 0.062, 0.008), Vector3(0, -0.1, 0), metal)
	# الزجاجة: منتفخة في الوسط
	lan_globe = MeshInstance3D.new()
	var sp := SphereMesh.new(); sp.radius = 0.052; sp.height = 0.13; sp.radial_segments = 16; sp.rings = 8
	lan_globe.mesh = sp; lan_globe.position = Vector3(0, -0.17, 0)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.9, 0.55, 0.25, 0.3); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.emission_enabled = true; gm.emission = Color(1.0, 0.55, 0.22); gm.emission_energy_multiplier = 0.35
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	lan_globe.material_override = gm; lan_globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lan_globe.layers = 2
	lantern.add_child(lan_globe)
	# قفص الأسلاك: ٤ أسلاك عمودية وحلقة بالوسط
	for i in 4:
		var a := i * PI * 0.5 + PI * 0.25
		var w := BoxMesh.new(); w.size = Vector3(0.005, 0.13, 0.005)
		_lan_part(w, Vector3(cos(a) * 0.056, -0.17, sin(a) * 0.056), metal)
	var tor := TorusMesh.new(); tor.inner_radius = 0.053; tor.outer_radius = 0.059; tor.rings = 16; tor.ring_segments = 4
	_lan_part(tor, Vector3(0, -0.17, 0), metal)
	# الفتيل واللهب الصغير داخل الزجاجة
	_lan_part(_cylm(0.012, 0.016, 0.014), Vector3(0, -0.218, 0), brass)
	lan_flame = MeshInstance3D.new()
	var fm := SphereMesh.new(); fm.radius = 0.009; fm.height = 0.034; fm.radial_segments = 8; fm.rings = 4
	lan_flame.mesh = fm; lan_flame.position = Vector3(0, -0.195, 0)
	var flm := StandardMaterial3D.new(); flm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flm.albedo_color = Color(1.0, 0.85, 0.55); flm.emission_enabled = true; flm.emission = Color(1.0, 0.7, 0.35); flm.emission_energy_multiplier = 1.6
	lan_flame.material_override = flm; lan_flame.layers = 2; lan_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lantern.add_child(lan_flame)
	# الخزان: قاعدة أعرض
	_lan_part(_cylm(0.05, 0.05, 0.012), Vector3(0, -0.232, 0), metal)
	_lan_part(_cylm(0.058, 0.066, 0.045), Vector3(0, -0.26, 0), brass)
	_lan_part(_cylm(0.066, 0.064, 0.008), Vector3(0, -0.286, 0), metal)


# =================== المغلاق والتلقيم ===================
# كل الأهداف بإحداثيات الهيكل (سم تقريبًا): +Z قدام، +Y فوق، −X يمين البطل.
const CYCLE_LEN := 0.75
const ROUND_T := 0.52

func _reload_k() -> float:
	return reload_dur - reload_t

func _rifle_frame(chest: Vector3) -> Array:
	## يرجّع [القبضة، الخشب الأمامي]: في التصويب على الكتف، وفي التلقيم منزّلة شوي ومائلة لتحت
	var g_aim := chest + Vector3(-10.0, 2.0, 16.0 - recoil * 6.0)
	var f_aim := chest + Vector3(-4.0, 0.0, 46.0 - recoil * 6.0)
	var low := 0.0
	if state == "reload":
		var k := _reload_k()
		low = smoothstep(0.0, 0.35, k) * (1.0 - smoothstep(reload_dur - 0.4, reload_dur, k))
	var g_low := chest + Vector3(-9.0, -16.0, 18.0)
	var f_low := chest + Vector3(-3.0, -24.0, 46.0)
	return [g_aim.lerp(g_low, low), f_aim.lerp(f_low, low)]

func _seq(k: float, keys: Array) -> Vector3:
	## مسار بين نقاط مفتاحية [[زمن، نقطة]…] بتنعيم
	for i in keys.size() - 1:
		var a: Array = keys[i]; var b: Array = keys[i + 1]
		if k <= b[0]:
			var u := clampf((k - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			return (a[1] as Vector3).lerp(b[1], u)
	return keys[-1][1]

func _bolt_points(fr: Array) -> Dictionary:
	var g: Vector3 = fr[0]; var f: Vector3 = fr[1]
	var d := (f - g).normalized()
	var side := Vector3(-1, 0, 0)
	var handle := g + Vector3(0, 4.0, 0) + side * 7.0 + d * 3.0
	return {"grip": g, "handle": handle, "lift": handle + Vector3(0, 6.0, 0) + side * 1.0,
		"back": handle + Vector3(0, 6.0, 0) + side * 1.0 - d * 9.0, "port": g + d * 9.0 + Vector3(0, 7.0, 0)}

func _right_hand_target(chest: Vector3, fr: Array) -> Vector3:
	var p := _bolt_points(fr)
	if state == "reload":
		var belt := chest + Vector3(-6.0, -2.0, 9.0)
		var keys := [[0.0, p.grip], [0.45, p.grip], [0.6, p.handle], [0.75, p.lift], [0.95, p.back]]
		var tt := 1.0
		for i in reload_n:
			keys.append([tt + 0.1, belt]); keys.append([tt + 0.22, belt + Vector3(0, 2.0, 0)])
			keys.append([tt + 0.42, p.port + Vector3(0, 4.0, 0)]); keys.append([tt + 0.5, p.port])
			tt += ROUND_T
		keys.append([tt + 0.12, p.back]); keys.append([tt + 0.32, p.lift]); keys.append([tt + 0.45, p.handle])
		keys.append([tt + 0.6, p.grip])
		return _seq(_reload_k(), keys)
	if cyc_t > 0.0:
		var k := CYCLE_LEN - cyc_t
		return _seq(k, [[0.0, p.grip], [0.12, p.handle], [0.22, p.lift], [0.34, p.back], [0.46, p.lift], [0.56, p.handle], [0.7, p.grip]])
	return p.grip

func _reload_events() -> Array:
	## [زمن، صوت] متزامنة مع الحركة فوق
	var ev := [[0.9, "bolt_open"]]
	var tt := 1.0
	for i in reload_n:
		ev.append([tt + 0.48, "round_in"]); tt += ROUND_T
	ev.append([tt + 0.4, "bolt_close"])
	return ev

func _update_bolt_and_round() -> void:
	if bolt_arm == null: return
	# ذراع المغلاق: يرتفع ويرجع مع اليد
	var open := 0.0
	if state == "reload":
		var k := _reload_k()
		var tt := 1.0 + reload_n * ROUND_T
		open = smoothstep(0.6, 0.95, k) * (1.0 - smoothstep(tt + 0.12, tt + 0.45, k))
	elif cyc_t > 0.0:
		var k := CYCLE_LEN - cyc_t
		open = smoothstep(0.12, 0.34, k) * (1.0 - smoothstep(0.34, 0.56, k))
	bolt_arm.position = Vector3(0.0, 0.04, 0.03 + open * 0.08)
	bolt_arm.rotation_degrees = Vector3(0, 0, open * 80.0)
	# الطلقة في اليد بين الحزام وفتحة التلقيم
	var show := false
	if state == "reload":
		var k := _reload_k()
		var tt := 1.0
		for i in reload_n:
			if k > tt + 0.18 and k < tt + 0.5: show = true
			tt += ROUND_T
	round_in_hand.visible = show
	if show:
		var rh := _bone_xf("RightHand")
		round_in_hand.global_transform = Transform3D(rifle.global_transform.basis, rh.origin + Vector3(0, 0.03, 0))


func footprint_tex() -> Texture2D:
	## نقشة أثر قدم: كعب ومقدمة بيضاوية داكنة وحافة رمل مرتفعة أفتح
	if _fp_tex: return _fp_tex
	var w := 96; var h := 40
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var u := (x + 0.5) / w * 2.0 - 1.0; var v := (y + 0.5) / h * 2.0 - 1.0
			var heel := Vector2((u + 0.55) / 0.36, v / 0.72).length()
			var toe := Vector2((u - 0.3) / 0.6, v / 0.95).length()
			var d := minf(heel, toe)
			var hole := clampf((1.0 - d) * 4.0, 0.0, 1.0)
			var rim := clampf(1.0 - absf(d - 1.08) * 7.0, 0.0, 1.0)
			var c := Color(0.06, 0.04, 0.03, 0.85 * hole)
			if hole < 0.5: c = Color(0.62, 0.5, 0.36, 0.45 * rim)
			img.set_pixel(x, y, c)
	_fp_tex = ImageTexture.create_from_image(img)
	return _fp_tex


func _nofog(t: Texture2D, c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = t; m.albedo_color = c
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	return m


# =================== أصوات الخطوة والقماش ===================
func _play_rand(prefix: String, n: int, vol_lo: float, vol_hi: float, pitch_lo := 0.9, pitch_hi := 1.1) -> void:
	if not sfx.has(prefix + "0"): return
	var pl: AudioStreamPlayer = sfx[prefix + str(randi() % n)]
	if pl.playing:
		pl = sfx[prefix + str(randi() % n)]
	pl.volume_db = randf_range(vol_lo, vol_hi); pl.pitch_scale = randf_range(pitch_lo, pitch_hi)
	pl.play()

func _play_step() -> void:
	# خشخشة رمل لكل خطوة، وفوقها حفيف الثوب والبشت أخف
	_play_rand("sand_step_", 6, -17.5, -13.5, 0.92, 1.08)
	_play_rand("cloth_", 4, -24.0, -19.0, 0.9, 1.1)
	# طقطقة مقبض الفانوس مع بعض الخطوات
	if randf() < 0.85:
		clink_count += 1
		_play_rand("lantern_clink_", 4, -19.0, -15.0, 0.9, 1.1)

func _cloth_events() -> void:
	## حفيف عند الالتفاف وبداية التصويب والتلقيم
	var turning := absf(absf(yaw) - 70.0) > 1.0
	if turning and not was_turning: _play_rand("cloth_", 4, -10.0, -7.0)
	was_turning = turning
	if state != last_state and (state == "aim" or state == "reload" or last_state == "aim"):
		_play_rand("cloth_", 4, -11.0, -8.0)
	last_state = state


# =================== لحظة ملامسة القدم للأرض ===================
## نحسب من حركة المشي نفسها، مرة وحدة، اللحظة اللي توصل فيها كل قدم لأدنى نقطة وتثبت.
## الصوت والأثر ينطلقان في نفس اللقطة (من لقطات 12 بالثانية) اللي تظهر فيها القدم على الأرض.
var contacts: Array = []   # [[الوقت داخل الدورة, اسم العظمة], ...]
func _find_contacts(length: float) -> void:
	var N := 240
	for fb in ["LeftFoot", "RightFoot"]:
		var bi := skel.find_bone(fb)
		var ys: Array[float] = []
		for i in N:
			anim.seek(length * i / N, true)
			ys.append(skel.get_bone_global_pose(bi).origin.y)
		var lo: float = ys.min(); var hi: float = ys.max()
		var on := lo + (hi - lo) * 0.08
		var off := lo + (hi - lo) * 0.3
		for i in N:
			var prev := ys[(i - 1 + N) % N]
			# أول عيّنة تنزل فيها القدم لمستوى الأرض بعد ما كانت مرفوعة
			if ys[i] <= on and prev > on:
				var raised := false
				for k in range(1, N / 2):
					if ys[(i - k + N) % N] > off: raised = true; break
				if raised: contacts.append([length * i / N, fb])
	anim.seek(0.0, true)
	contacts.sort_custom(func(x, y): return x[0] < y[0])
	print("WABAR_CONTACTS ", contacts)

func _check_contacts(p0: float, p1: float) -> void:
	if state != "walk": return
	var L := anim.current_animation_length
	for c in contacts:
		var ct: float = c[0]
		var hit := (p0 < ct and ct <= p1) if p1 >= p0 else (ct > p0 or ct <= p1)
		if hit:
			var bi := skel.find_bone(c[1])
			var fp := skel.global_transform * skel.get_bone_global_pose(bi).origin
			_print_at(fp)
			step_count += 1
			step_times.append(t)
			_play_step()
var step_times: Array = []
var gust_start := -99.0
var gust_len := 1.0
var gust_gain := 1.0
var wind := 0.0
var wind_env: Array = []
var sand_fx: CPUParticles3D
var dust_fx: CPUParticles3D
var sand_mat: StandardMaterial3D
var dust_mat: StandardMaterial3D
var palm_mats: Array = []
var hero_mats: Array = []
var clink_count := 0


# =================== تقصير الخطوة ===================
const STRIDE := 0.78          # الرجلين تتأرجح 78% من الحركة الأصلية (خطوة أقصر بحوالي 22%)
const STRIDE_SPEED := 0.80    # السرعة تنقص بنفس النسبة عشان القدم المرتكزة تثبت بالأرض
var hero_y := 0.0
func _shorten_stride(a: Animation, k: float) -> void:
	for tr in a.get_track_count():
		if a.track_get_type(tr) != Animation.TYPE_ROTATION_3D: continue
		var path := str(a.track_get_path(tr))
		var leg := false
		for b in ["UpLeg", "Leg", "Foot", "Toe"]:
			if path.ends_with(b) or path.ends_with(b + "_End"): leg = true
		if not leg: continue
		var n := a.track_get_key_count(tr)
		if n < 2: continue
		var q0: Quaternion = a.track_get_key_value(tr, 0)
		var sum := Vector4.ZERO
		for i in n:
			var q: Quaternion = a.track_get_key_value(tr, i)
			if q.dot(q0) < 0.0: q = -q
			sum += Vector4(q.x, q.y, q.z, q.w)
		sum = sum.normalized()
		var mean := Quaternion(sum.x, sum.y, sum.z, sum.w)
		for i in n:
			var q: Quaternion = a.track_get_key_value(tr, i)
			a.track_set_key_value(tr, i, mean.slerp(q, k))

func _lowest_foot(length: float) -> float:
	var lo := 99.0
	for i in 60:
		anim.seek(length * i / 60.0, true)
		for fb in ["LeftFoot", "RightFoot"]:
			var p := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(fb)).origin
			lo = minf(lo, p.y)
	return lo


# =================== الريح المرئية ===================
## قوة الريح (0..~1.4) تُقرأ من غلاف صوت الريح نفسه في موضع التشغيل الحالي، وتزيد مع كل هبّة مسموعة،
## فكل ما يتحرك على الشاشة يتبع ما يُسمع.
var WIND_X := 1.0          # اتجاه الريح الحالي (−1 يسار، +1 يمين)، يتغير ببطء
var wind_goal_x := 1.0
var wind_turn_t := 30.0
var wind_vec := Vector3.ZERO  # متجه الريح الموحّد: اتجاه × قوة، يحرّك كل شي
func _wind_setup() -> void:
	wind_env = preload("res://audio/wind_env.gd").ENV
	# مواد البطل: حدود الارتفاع لكل مجسّم
	for mi in hero.find_children("*", "MeshInstance3D", true, false):
		var bb: AABB = (mi as MeshInstance3D).mesh.get_aabb()
		for si in (mi as MeshInstance3D).mesh.get_surface_count():
			var m = (mi as MeshInstance3D).get_surface_override_material(si)
			if m is ShaderMaterial:
				m.set_shader_parameter("y0", bb.position.y); m.set_shader_parameter("y1", bb.end.y)
				m.set_shader_parameter("zc", bb.get_center().z); m.set_shader_parameter("xc", bb.get_center().x)
				hero_mats.append([m, mi])
	# خطوط رمل تجري على الأرض
	sand_fx = CPUParticles3D.new(); add_child(sand_fx)
	sand_fx.amount = 140; sand_fx.lifetime = 1.6; sand_fx.preprocess = 2.0
	sand_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; sand_fx.emission_box_extents = Vector3(9.0, 0.12, 2.2)
	sand_fx.direction = Vector3(WIND_X, 0.05, 0); sand_fx.spread = 4.0
	sand_fx.initial_velocity_min = 3.0; sand_fx.initial_velocity_max = 6.0; sand_fx.gravity = Vector3.ZERO
	var sm := QuadMesh.new(); sm.size = Vector2(0.45, 0.025); sand_fx.mesh = sm
	sand_mat = StandardMaterial3D.new(); sand_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sand_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sand_mat.albedo_color = Color(0.85, 0.7, 0.5, 0.0); sand_mat.albedo_texture = radial(32, 1.5)
	sand_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	sm.material = sand_mat
	sand_fx.scale_amount_min = 0.5; sand_fx.scale_amount_max = 1.4
	# خصلات غبار في الهواء
	dust_fx = CPUParticles3D.new(); add_child(dust_fx)
	dust_fx.amount = 28; dust_fx.lifetime = 4.0; dust_fx.preprocess = 4.0
	dust_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; dust_fx.emission_box_extents = Vector3(10.0, 0.9, 2.5)
	dust_fx.direction = Vector3(WIND_X, 0.15, 0); dust_fx.spread = 10.0
	dust_fx.initial_velocity_min = 1.5; dust_fx.initial_velocity_max = 3.0; dust_fx.gravity = Vector3.ZERO
	var dm := QuadMesh.new(); dm.size = Vector2(1.6, 0.5); dust_fx.mesh = dm
	dust_mat = StandardMaterial3D.new(); dust_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; dust_mat.albedo_texture = radial(64, 2.0)
	dust_mat.albedo_color = Color(0.75, 0.65, 0.55, 0.0); dust_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.material = dust_mat
	dust_fx.scale_amount_min = 0.6; dust_fx.scale_amount_max = 1.6
	# النخل: نبدّل مادته بمادة تتمايل من فوق
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float wind_amt = 0.0;
uniform float seed = 0.0;
void vertex() {
	float k = pow(1.0 - UV.y, 2.2);
	float sway = wind_amt * (0.6 + 0.4 * sin(TIME * 2.3 + seed)) + 0.06 * sin(TIME * 1.1 + seed);
	VERTEX.x += k * sway * 0.35;
	VERTEX.y -= k * abs(sway) * 0.05;
	float fr = smoothstep(0.55, 0.0, UV.y);
	VERTEX.y += fr * sin(TIME * 7.0 + UV.x * 9.0 + seed) * 0.025 * (0.3 + abs(wind_amt));
}
void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5) discard;
	ALBEDO = c.rgb;
}"""
	for c in get_children():
		if c is MeshInstance3D and c.material_override is StandardMaterial3D:
			var mt := c.material_override as StandardMaterial3D
			if mt.albedo_texture and mt.albedo_texture.resource_path.ends_with("fg_0.png"):
				var q := QuadMesh.new(); q.size = (c.mesh as QuadMesh).size; q.subdivide_width = 6; q.subdivide_depth = 12
				c.mesh = q
				var pm := ShaderMaterial.new(); pm.shader = sh; pm.set_shader_parameter("tex", mt.albedo_texture)
				pm.set_shader_parameter("seed", randf() * 10.0)
				c.material_override = pm; palm_mats.append(pm)

func _update_wind(delta: float) -> void:
	var base := 0.3
	if amb and wind_env.size() > 0:
		base = float(wind_env[int(amb.get_playback_position() * 4.0) % wind_env.size()])
	var g := 0.0
	var u := (t - gust_start) / gust_len
	if u >= 0.0 and u <= 1.0: g = pow(sin(PI * u), 1.5) * gust_gain
	var goal := 0.2 + 0.45 * base + 0.9 * g
	wind = lerpf(wind, goal, 1.0 - exp(-delta * 3.0))
	# تغيّر اتجاه الريح أحيانًا وببطء (يمر بالهدوء قبل ما ينقلب)
	wind_turn_t -= delta
	if wind_turn_t <= 0.0:
		wind_turn_t = randf_range(25.0, 50.0)
		wind_goal_x = -wind_goal_x if randf() < 0.6 else wind_goal_x * randf_range(0.6, 1.0)
	WIND_X = move_toward(WIND_X, wind_goal_x, delta * 0.15)
	wind_vec = Vector3(WIND_X * wind, 0.0, 0.0)
	var walk_v := 0.0
	if state == "walk" and controlled: walk_v = move_dir * speed
	elif not controlled: walk_v = facing * speed
	# القماش: الريح + سحب المشي (يتأخر عكس اتجاه الحركة)
	var cloth := wind_vec * 1.3 - Vector3(walk_v * 0.55, 0.0, 0.0)
	sand_fx.direction = Vector3(signf(WIND_X) if absf(WIND_X) > 0.05 else 1.0, 0.05, 0)
	dust_fx.direction = Vector3(sand_fx.direction.x, 0.15, 0)
	var cx := cam.position.x
	var ws := absf(wind_vec.x)
	sand_fx.position = Vector3(cx - 2.0 * sand_fx.direction.x, 0.06, 0.6)
	dust_fx.position = Vector3(cx - 2.0 * sand_fx.direction.x, 1.0, 1.0)
	sand_fx.speed_scale = 0.5 + ws * 0.9
	dust_fx.speed_scale = 0.5 + ws * 0.7
	sand_mat.albedo_color.a = clampf((ws - 0.22) * 0.4, 0.0, 0.32)
	dust_mat.albedo_color.a = clampf((ws - 0.22) * 0.14, 0.0, 0.12)
	for pm in palm_mats: pm.set_shader_parameter("wind_amt", wind_vec.x)
	for e in hero_mats:
		var m: ShaderMaterial = e[0]; var mi: Node3D = e[1]
		m.set_shader_parameter("push", mi.global_transform.basis.inverse() * cloth)


# =================== حشرات الليل ===================
## صرير صراصير الليل (تسجيلات حقيقية): دفعات متقطعة بعدها سكوت عدة ثواني، من جهة ومسافة عشوائية،
## بالأماكن المفتوحة بس، وتخف أثناء هبّات الريح.
var outdoors := true
var cricket_t := 3.0
var crickets: Array = []
func _update_crickets(delta: float) -> void:
	if crickets.is_empty():
		for i in 2:
			var p := AudioStreamPlayer3D.new(); add_child(p)
			p.unit_size = 4.0; p.max_db = -6.0; p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			p.set_meta("base_db", -16.0)
			crickets.append(p)
	for p in crickets:
		if p.playing:
			p.volume_db = float(p.get_meta("base_db")) - absf(wind_vec.x) * 14.0
	cricket_t -= delta
	if cricket_t > 0.0 or not outdoors: return
	cricket_t = randf_range(4.0, 12.0)
	if absf(wind_vec.x) > 0.8: return   # الهبّة قوية: الصراصير ساكتة
	var p: AudioStreamPlayer3D = crickets[0] if not crickets[0].playing else crickets[1]
	if p.playing: return
	p.stream = load("res://audio/cricket_%d.wav" % (randi() % 4))
	var side := -1.0 if randf() < 0.5 else 1.0
	p.position = Vector3(cam.position.x + side * randf_range(3.0, 9.0), 0.1, randf_range(-6.0, 4.0))
	p.set_meta("base_db", randf_range(-22.0, -15.0))
	p.pitch_scale = randf_range(0.94, 1.06)
	p.play(randf() * 1.0)
