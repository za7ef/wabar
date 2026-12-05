extends "res://scenes/walk3d.gd"
## الفصل الأول: الهفوف، يناير ١٩٣٢ (القصة: docs/story.md).
## قبل الفجر: الدليل يمشي في سكك الهفوف، يشعل الفانوس في السوابيط المظلمة،
## يمر على ناس يتدفّون على النار، ورايحين لصلاة الفجر، يوصل ساحة القافلة، والدليلين يسلّمون على عبدالله (فيلبي)،
## يحمّل القرب وأكياس التمر والخروج على أربع ذلول، والدليل الشايب يقول جملته،
## وتطلع القافلة من نخل البلد ومن البوابة للضباب.
## الحوار كله: التحية (بطلب محمد ٢٠٢٦-١٢-٠٤) وجملة الشايب (من القصة). ما فيه أي سطر ثاني.

const SABATS := [[40.0, 48.0], [74.0, 86.0], [112.0, 118.0]]   # سوابيط: ممرات مسقوفة مظلمة
const SQUARE0 := 120.0       # ساحة تجمّع القافلة
const MEET_X := 127.0        # عبدالله (فيلبي) ينتظر هنا
const PILE_A := 132.5        # مخزن الأحمال الأول
const PILE_B := 158.5        # مخزن الأحمال الثاني
const CAMEL_XS := [142.0, 145.6, 149.2, 152.8]
const HEAD_X := 168.0
var line_x := 156.6        # عبدالله يوقف هنا (قدّام الذلول الأخيرة) والشايب يكلّمه وجه لوجه        # راس القافلة
const MOSQUE_X := 60.0
const SUQ0 := 88.0           # رواق دكاكين (القيصرية كانت شرق الكوت)
const SUQ1 := 110.0
const GROVE0 := 186.0        # نخل داخل البلد (بين الكوت والنعاثل، لوريمر ١٩٠٨)
const GROVE1 := 208.0
const GATE_X := 214.0
const END_X := 238.0
const CAM_Y := 2.1
const CAM_Z := 12.8
const FIRES := [[14.0, -1.7], [100.0, -1.5]]   # نار تدفئة قدام الأبواب
## النص كما في القصة المعتمدة (docs/story.md) بدون اختصار، والتحية بطلب محمد (2026-12-04)
const GREET_OLD := "السلام عليكم."
const GREET_PHILBY := "وعليكم السلام ورحمة الله."
## الترحيب عند الذلول: سلام، وبعدين كلام قصير عن التجهيز (الماي، الأحمال، الذلول، والمشي قبل الشمس)
const NAME_YOUNG := "الدليل الشاب"
const GROUP_X := 137.6      # الثلاثة ينتظرون هنا جنب أول ذلول
const BUSY_Z := -1.3        # مسار الشغل قدّام صف الذلول (z -2.0) بدون ما يدخلون فيها
const NAME_OLD := "الدليل الشايب"
const NAME_PHILBY := "عبدالله"
const NAME_HERO := "الدليل"

## كلام أهل الهفوف (لهجة حساوية قديمة): قبل فجر ٧ يناير ١٩٣٢، برد، وقبل رمضان بيوم أو يومين.
## الترجمة على الشاشة بلهجة بدو الحسا (١٩٣٢)، مو فصحى.
## كل سطر يا يخدم القصة (رمل، ماي، آبار، القافلة) يا سوالف عادية. يدور بالترتيب مع كل ضغطة.
const TOWN_NAMES := {"t_a": "شايب من الهفوف", "t_b": "رجّال من الهفوف", "t_c": "شايب رايح للمسجد",
	"t_d": "رجّال من السوق", "t_e": "شايب من السوق", "t_f": "حارس البوابة"}
const TOWN_TALK := {
	"t_a": [["السلام عليكم يا عم.", "وعليكم السلام. قرّب تدفّا، البرد اليوم يقص العظم."],
		["الله يجزاك خير، القافلة ما تنتظر.", "إيه، دريت إنكم طالعين الصبح. الله يكتب لكم السلامة."],
		["تقول الهلال قريب؟", "ما بقى على رمضان إلا يوم ولا يومين. ترقّبوا الهلال لا صرتوا بالرمل."]],
	"t_b": [["صبّحك الله بالخير.", "وصبّحك بالنور. تبي فنجال قبل لا تمشي؟"],
		["الضباب ثقيل الليلة.", "كذا الحسا بالشتا، يطلع من النخل ويغطي الدروب لين تطلع الشمس."],
		["القِرب مليانة من عيون الحسا.", "ماي الحسا عذب، بس اللي قدّامكم آبار بعيدة عن بعض. دارِ على الماي."]],
	"t_c": [["السلام عليكم.", "وعليكم السلام. الفجر قرّب، صلّ وامشِ على بركة الله."],
		["ادعُ لنا يا عم.", "الله يحفظكم ويردّكم لأهلكم سالمين."]],
	"t_d": [["الله بالخير.", "الله يحييك. الدكاكين ما فتحت، اللي تبيه اصبر عليه لين الضحى."],
		["القافلة بتطلع مع الفجر.", "سمعنا إن ابن جلوي أمر لكم برفاقة من آل مرة. هم أخبر الناس بالرمل."],
		["عسى ما جاكم برد مثل هالسنة.", "البرد ما يضرّ، الضرّ في الصيف. انتم محظوظين إنكم طالعين بالشتا."]],
	"t_e": [["السلام عليكم يا عم.", "وعليكم السلام يا وليدي. الرمل ما يمزح، البير هناك تدوّر عليه أيام."],
		["وش توصينا؟", "أبوي يقول: اللي يدري وين البير ما يضيع، واللي ما يدري يتبع دليله."],
		["الله يعيننا.", "الله يعينكم، رمضان جاي وأنتم بالرمل."]],
	"t_f": [["السلام عليكم.", "وعليكم السلام. الباب مفتوح لكم بأمر الأمير."],
		["وش بعد البوابة؟", "النخل والسواقي شوي، وبعدها الرمل وما فيه ظل."]]}
var talk_i := {}
## الترجمة: الصوت باللهجة (حساوي لأهل البلد، بدوي للأدلّة)، والترجمة على الشاشة بالفصحى دائمًا
const FUSHA := {
	"وعليكم السلام ورحمة الله.": "وعليكم السلام ورحمة الله.",
	"أفا، نسيت أشد الحمول.": "أفا، نسيت أشد الحمول.",
	"وعليكم السلام ورحمة الله. هلا بك، حيّ الله من جانا.": "وعليكم السلام ورحمة الله. هلا بك، حيّ الله من جانا.",
	"وعليكم السلام. أهلًا. الحمد لله على السلامة.": "وعليكم السلام. أهلًا. الحمد لله على السلامة.",
	"هلا والله. ترى الذلول شبعانة وشاربة من العصر.": "هلا والله. ترى الذلول شبعانة وشاربة من العصر.",
	"والقِرب ملّيناها من العين. الأحمال باقي عند المخزن.": "والقِرب ملّيناها من العين. الأحمال باقي عند المخزن.",
	"طيب. نحمّل ونمشي قبل طلوع الشمس.": "طيب. نحمّل ونمشي قبل طلوع الشمس.",
	"إيه، الصبح ما ينتظر أحد. حمّل يا وليدي، واحنا نجهّز الذلول.": "إيه، الصبح ما ينتظر أحد. حمّل يا وليدي، واحنا نجهّز الذلول.",
	"يا طويل العمر، الرمل ما يرحم، اللي يتعدّى الماي ما يرجع له.": "يا طويل العمر، الرمل ما يرحم، واللي يفوّت الماي ما يرد له.",
	"السلام عليكم يا عم.": "السلام عليكم يا عم.",
	"وعليكم السلام. قرّب تدفّا، البرد اليوم يقص العظم.": "وعليكم السلام. اقرب ادفا على النار، البرد اليوم يقص العظم.",
	"الله يجزاك خير، القافلة ما تنتظر.": "جزاك الله خير، بس الركب ما يستنّى.",
	"إيه، دريت إنكم طالعين الصبح. الله يكتب لكم السلامة.": "إيه، دريت إنكم شادّين مع الصبح. الله يكتب لكم السلامة.",
	"تقول الهلال قريب؟": "تقول الهلال قريّب؟",
	"ما بقى على رمضان إلا يوم ولا يومين. ترقّبوا الهلال لا صرتوا بالرمل.": "ما بقى على رمضان إلا يوم ولا يومين. تراعوا الهلال لا صرتوا بالنفود.",
	"صبّحك الله بالخير.": "صبّحك الله بالخير.",
	"وصبّحك بالنور. تبي فنجال قبل لا تمشي؟": "وصبّحك بالنور. تبي فنجال قبل لا تشد؟",
	"الضباب ثقيل الليلة.": "الغطيطة ثقيلة الليلة.",
	"كذا الحسا بالشتا، يطلع من النخل ويغطي الدروب لين تطلع الشمس.": "كذا الحسا بالشتا، تطلع من النخل وتغطي الدروب لين تطلع الشمس.",
	"القِرب مليانة من عيون الحسا.": "القِرب مليانة من عيون الحسا.",
	"ماي الحسا عذب، بس اللي قدّامكم آبار بعيدة عن بعض. دارِ على الماي.": "ماي الحسا عذب، بس القلبان اللي قدّامكم متباعدة. دارِ على الماي.",
	"السلام عليكم.": "السلام عليكم.",
	"وعليكم السلام. الفجر قرّب، صلّ وامشِ على بركة الله.": "وعليكم السلام. شدّوا بدري قبل تطلع الشمس، المشي على البرادة يقطع الدرب.",
	"ادعُ لنا يا عم.": "ادع لنا يا عم.",
	"الله يحفظكم ويردّكم لأهلكم سالمين.": "الله يحفظكم ويردّكم لهلكم سالمين غانمين.",
	"الله بالخير.": "الله بالخير.",
	"الله يحييك. الدكاكين ما فتحت، اللي تبيه اصبر عليه لين الضحى.": "الله يحييك. الدكاكين ما فتحت، اللي تبيه اصبر له لين الضحى.",
	"القافلة بتطلع مع الفجر.": "الركب بيشد مع الفجر.",
	"سمعنا إن ابن جلوي أمر لكم برفاقة من آل مرة. هم أخبر الناس بالرمل.": "سمعنا إن ابن جلوي أمر لكم برفاقة من آل مرة. هم أخبر الناس بالرمل.",
	"عسى ما جاكم برد مثل هالسنة.": "عسى ما يجيكم برد مثل برد هالسنة.",
	"البرد ما يضرّ، الضرّ في الصيف. انتم محظوظين إنكم طالعين بالشتا.": "البرد ما يضر، الشين بالقيظ. زين إنكم شادّين بالشتا.",
	"وعليكم السلام يا وليدي. الرمل ما يمزح، البير هناك تدوّر عليه أيام.": "وعليكم السلام يا وليدي. الرمل ما يمزح، القليب هناك تدوّره أيام.",
	"وش توصينا؟": "وش توصينا؟",
	"أبوي يقول: اللي يدري وين البير ما يضيع، واللي ما يدري يتبع دليله.": "أبوي الله يرحمه يقول: اللي يدري وين القليب ما يضيع، واللي ما يدري يتبع دليله.",
	"الله يعيننا.": "الله يعيننا.",
	"الله يعينكم، رمضان جاي وأنتم بالرمل.": "الله يعينكم، رمضان جاكم وانتم بالنفود.",
	"وعليكم السلام. الباب مفتوح لكم بأمر الأمير.": "وعليكم السلام. الدروازة مفتوحة لكم بأمر الأمير.",
	"وش بعد البوابة؟": "وش ورا الدروازة؟",
	"النخل والسواقي شوي، وبعدها الرمل وما فيه ظل.": "شوي نخل وسواقي، وبعدها الرمل وما فيه ظل.",
}
const WELCOME := [
	["hero", "السلام عليكم."],
	["old", "وعليكم السلام ورحمة الله. هلا بك، حيّ الله من جانا."],
	["philby", "وعليكم السلام. أهلًا. الحمد لله على السلامة."],
	["young", "هلا والله. ترى الذلول شبعانة وشاربة من العصر."],
	["old", "والقِرب ملّيناها من العين. الأحمال باقي عند المخزن."],
	["philby", "طيب. نحمّل ونمشي قبل طلوع الشمس."],
	["old", "إيه، الصبح ما ينتظر أحد. حمّل يا وليدي، واحنا نجهّز الذلول."]]
const LINE_FORGOT := "أفا، نسيت أشد الحمول."
const LOAD_LIMIT := 161.5   # ما يقدر يكمل الدرب قبل ما يحمّل كل شي
const LINE_OLD := "يا طويل العمر، الرمل ما يرحم، اللي يتعدّى الماي ما يرجع له."

var phase := "intro"       # intro, walk, dark, walk2, greet, load, line, depart, end
var lantern_on := false
var items: Array = []      # [{node, kind, state: ground/carried/loaded}]
var carried = null
var loaded := 0
var npcs := {}
var npc_walk := {}         # الاسم -> سرعة المشي الحالية (٠ = واقف)
var npc_goal := {}
var npc_look := {}
var npc_idle_t := {}
var npc_dir := {}          # الاسم -> الجهة (+١ شرق، -١ غرب)
var npc_stand := {}        # الاسم -> زاوية الوقوف (اختياري)
var npc_sit := {}          # الاسم -> جالس (يقعد على دكّة)
var npc_sitmod := {}       # الاسم -> SitPose
var npc_sitamt := {}       # ١ قاعد، ٠ واقف
var npc_sitgoal := {}
var npc_turning := {}      # يلف بخطوات (مو يدور مكانه)
var npc_resit := {}
var npc_back := {}         # الاسم -> وقفته الأصلية، يرجع لها لما يبعد البطل وتخلص السالفة        # يرجع يقعد بعد ما يلف لمكانه
const SitPose := preload("res://anim/sit_pose.gd")
## أهل البلد: نفس هياكل الدليلين بثياب بيض (ثوب حساوي) — النسخة الأولى من مجسّماتهم ضاعت قبل الرفع
const TOWN_TEX := {"t_a": "res://npc/town_elder_tex.png", "t_c": "res://npc/town_elder_tex.png", "t_e": "res://npc/town_elder_tex.png",
	"t_b": "res://npc/town_man_tex.png", "t_d": "res://npc/town_man_tex.png", "t_f": "res://npc/town_man_tex.png"}
var camels := ["camel0", "camel1", "camel2", "camel3"]
var camel_load := {}       # الذلول -> عدد أحمالها
var camel_rest := 0.0      # لقطة الوقوف للذلول (الأرجل الأربع على الأرض)
## مشي الذلول: «رهوان» (الرجلين اللي بنفس الجنب يتحركون سوا)، خطوة طويلة بطيئة، وراس يهز مرتين بالدورة
const CAMEL_LEGS := {"FL": ["bone_32", "tripo__0_Left_Limb_1", "tripo__0_Left_Limb_3"], "HL": ["bone_37", "tripo__1_Left_Limb_0", "tripo__1_Left_Limb_3"],
	"FR": ["bone_27", "tripo__0_Right_Limb_1", "tripo__0_Right_Limb_3"], "HR": ["tripo__1_Right_Limb_0", "tripo__1_Right_Limb_1", "tripo__1_Right_Limb_4"]}
const PACE_SWING := 0.28   # زاوية الورك (راديان)
const PACE_DUTY := 0.62    # نسبة الوقت والرجل على الأرض
const CAMEL_BONES := ["bone_32", "bone_37", "bone_27", "tripo__1_Right_Limb_0", "tripo__0_Left_Limb_1", "tripo__1_Left_Limb_0", "tripo__0_Right_Limb_1", "tripo__1_Right_Limb_1",
	"tripo__Root", "tripo__Spine_0", "tripo__Head_0", "tripo__Head_1", "tripo__Head_2", "tripo__Head_3", "bone_47", "bone_48", "tripo__1_Left_Limb_1", "tripo__1_Left_Limb_2"]
var camel_bones := {}      # الذلول -> [هيكل، عظم الراس، دوران الراس الأصلي، طور الحركة]
var ropes: Array = []      # حبال القطار بين الذلول
var hero_head: Node3D
var fires: Array = []      # [ضو، لهب]
var young_t := 8.0
const BusyPose := preload("res://anim/busy_pose.gd")
var busy := {}            # الاسم -> BusyPose
var busy_want := {}       # الاسم -> [الشغل، x، z، اتجاه الوقفة]
var npc_zgoal := {}
var strap_i := 0
var strap_t := 0.0
var lead_rope: MeshInstance3D
var total_items := 12

## اتجاه الوجه: مجسّمات Tripo للبشر وجهها على +X المحلي، والذلول وجهها على -Z المحلي
## (مقاسة من العظام: أصابع القدم والرأس). واقف = متنوّع، ماشي = جانبي على جهة المشي.
func _yaw(key: String, dir: float, standing: bool) -> float:
	if key.begins_with("camel"):
		return -90.0 if dir > 0.0 else 90.0
	if standing:
		if npc_stand.has(key): return npc_stand[key]
		# وقوف متنوّع: الشاب وجهه للشاشة، الشايب جانبي على اليمين، وعبدالله ثلاث أرباع على جهته
		if key == "young": return -90.0
		if key == "old": return 0.0 if dir > 0.0 else 180.0
		return -30.0 if dir > 0.0 else 210.0
	return 0.0 if dir > 0.0 else 180.0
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
			img.set_pixel(x, y, Color(c.r * (1.0 + v * 0.6), c.g * (1.0 + v * 0.62), c.b * (1.0 + v * 0.66)))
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
const GYPSUM := Color(0.66, 0.58, 0.47)   # بيوت الهفوف كانت تُلبّس بالجص (لوريمر ١٩٠٨)
const WOOD := Color(0.26, 0.17, 0.10)
const HOLE := Color(0.03, 0.025, 0.02)

## بيت حساوي من طين وحجر: سطح مستوٍ، شُرَف مثلثة على الحافة، أطراف جذوع نخل بارزة،
## مرزام خشب للمطر، فتحات تهوية مثلثة، وباب خشب بمسامير.
func _house(x: float, z: float, w: float, h: float, d: float, tone: Color, door := true, win := true) -> void:
	var fz := z + d * 0.5
	_bx(Vector3(w, h, d), Vector3(x, h * 0.5, z), _mud(tone))
	# حزام علوي خفيف وطوق القاعدة
	_bx(Vector3(w + 0.08, 0.16, d + 0.08), Vector3(x, h - 0.45, z), _mud(tone.darkened(0.08)))
	_bx(Vector3(w + 0.06, 0.55, d + 0.06), Vector3(x, 0.27, z), _mud(tone.darkened(0.3)))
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

## نخلة: جذع بحلقات، وتاج سعف كل سعفة مقوّسة لتحت (قطع مسطّحة تضيق لين الطرف)، وكم سعفة طالعة لفوق بالوسط
func _palm(x: float, z: float, h: float, lean: float) -> void:
	var root := Node3D.new(); root.position = Vector3(x, 0, z); root.rotation_degrees.z = lean; add_child(root)
	var segs := 8
	for i in segs:
		var c := CylinderMesh.new(); c.top_radius = 0.16 - i * 0.006; c.bottom_radius = 0.19 - i * 0.006
		c.height = h / segs; c.radial_segments = 7; c.rings = 1
		_piece(c, Vector3(0, (i + 0.5) * h / segs, 0), _mud(Color(0.33, 0.25, 0.17)), Vector3.ZERO, root)
	# رقبة التاج: كرانيف قصيرة
	var kn := CylinderMesh.new(); kn.top_radius = 0.26; kn.bottom_radius = 0.17; kn.height = 0.45; kn.radial_segments = 7
	_piece(kn, Vector3(0, h - 0.1, 0), _mud(Color(0.30, 0.22, 0.14)), Vector3.ZERO, root)
	var green := _flat(Color(0.16, 0.22, 0.12)); var green2 := _flat(Color(0.13, 0.19, 0.10))
	var n := 16
	for i in n:
		var a := i * 360.0 / n + randf_range(-8.0, 8.0)
		var up := i % 4 == 0   # سعف جديد طالع لفوق
		var pivot := Node3D.new(); pivot.position = Vector3(0, h + 0.1, 0); pivot.rotation_degrees = Vector3(0, a, 0); root.add_child(pivot)
		var node := pivot
		var pitch := (35.0 if up else randf_range(-5.0, 15.0))
		var seg_l := 0.5 if up else 0.62
		for k in 4:
			var sw := 0.36 - k * 0.07
			var b := BoxMesh.new(); b.size = Vector3(seg_l, 0.025, sw)
			var hinge := Node3D.new(); hinge.rotation_degrees = Vector3(0, 0, pitch); node.add_child(hinge)
			_piece(b, Vector3(seg_l * 0.5, 0, 0), green if (i + k) % 2 == 0 else green2, Vector3(randf_range(-12, 12), 0, 0), hinge)
			var nxt := Node3D.new(); nxt.position = Vector3(seg_l, 0, 0); hinge.add_child(nxt)
			node = nxt
			pitch = (-12.0 if up else -22.0 - k * 4.0)   # كل قطعة تنحني لتحت أكثر من اللي قبلها

## صف بيوت على السكة من x0 لين x1
func _row(x0: float, x1: float, z: float, hmin: float, hmax: float, seed_i: int) -> void:
	var tones := [MUD, GYPSUM, MUD_DARK, MUD, GYPSUM]
	var xs := x0
	var i := seed_i
	while xs < x1 - 2.0:
		var w := minf(randf_range(3.6, 5.8), x1 - xs)
		_house(xs + w * 0.5, z, w, randf_range(hmin, hmax), 3.0, tones[i % tones.size()], i % 2 == 0, false)
		xs += w + (randf_range(0.0, 0.8) if z < -3.0 else 0.0); i += 1

## ساباط: بيت مبني فوق السكة، والسكة تمشي تحته في ظلام
func _sabat(a: float, b: float) -> void:
	_bx(Vector3(b - a + 1.6, 6.0, 3.0), Vector3((a + b) * 0.5, 3.0, -2.6), _mud(MUD_DARK))
	_bx(Vector3(b - a + 1.6, 2.2, 5.6), Vector3((a + b) * 0.5, 3.9, 0.1), _mud(MUD_DARK))
	var cy := CylinderMesh.new(); cy.top_radius = 0.09; cy.bottom_radius = 0.09; cy.height = 5.4; cy.radial_segments = 6
	var bx := a - 0.6
	while bx < b + 0.7:
		_piece(cy, Vector3(bx, 2.77, 0.1), _flat(WOOD), Vector3(90, 0, 0))   # جذوع السقف من تحت
		bx += 0.55
	for px in [a - 0.4, b + 0.4]:
		_bx(Vector3(0.5, 2.8, 0.5), Vector3(px, 1.4, 2.6), _mud(MUD_DARK))   # دعامتين من قدّام
	if b - a > 9.0:
		_bx(Vector3(0.5, 2.8, 0.5), Vector3((a + b) * 0.5, 1.4, 2.6), _mud(MUD_DARK))
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	for k in int((b - a + 1.6) / 0.55):
		_piece(pr, Vector3(a - 0.8 + (k + 0.5) * 0.55, 5.19, 2.82), _mud(MUD_DARK))

## مسجد الحي: جص أبيض، قبة صغيرة ومنارة حجر، وسراج على الباب (قبل صلاة الفجر)
func _mosque(x: float) -> void:
	_bx(Vector3(10.0, 4.6, 5.0), Vector3(x, 2.3, -4.6), _mud(GYPSUM.lightened(0.08)))
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	for k in 18:
		_piece(pr, Vector3(x - 4.75 + k * 0.56, 4.79, -2.18), _mud(GYPSUM.lightened(0.08)))
	var dome := SphereMesh.new(); dome.radius = 1.9; dome.height = 2.4; dome.is_hemisphere = true
	_piece(dome, Vector3(x - 1.0, 4.6, -5.4), _mud(GYPSUM.lightened(0.08)))
	var mn := CylinderMesh.new(); mn.top_radius = 0.6; mn.bottom_radius = 0.85; mn.height = 10.0; mn.radial_segments = 10
	_piece(mn, Vector3(x + 3.6, 5.0, -5.0), _mud(GYPSUM.lightened(0.04)))
	var bal := CylinderMesh.new(); bal.top_radius = 1.0; bal.bottom_radius = 0.8; bal.height = 0.4; bal.radial_segments = 10
	_piece(bal, Vector3(x + 3.6, 8.6, -5.0), _mud(GYPSUM))
	var cap := CylinderMesh.new(); cap.top_radius = 0.05; cap.bottom_radius = 0.6; cap.height = 1.3; cap.radial_segments = 10
	_piece(cap, Vector3(x + 3.6, 10.6, -5.0), _mud(GYPSUM))
	# باب المسجد وفتحات جص هندسية
	_bx(Vector3(1.4, 2.4, 0.08), Vector3(x - 2.5, 1.2, -2.07), _flat(WOOD))
	_bx(Vector3(1.9, 0.22, 0.18), Vector3(x - 2.5, 2.52, -2.02), _flat(WOOD.darkened(0.2)))
	for k in 4:
		_bx(Vector3(0.5, 0.9, 0.05), Vector3(x + 0.2 + k * 1.1, 2.6, -2.08), _flat(HOLE))
	var lamp := OmniLight3D.new(); lamp.light_color = Color(1.0, 0.66, 0.32); lamp.light_energy = 0.9
	lamp.omni_range = 3.2; lamp.position = Vector3(x - 2.5, 2.9, -1.6); add_child(lamp)
	var glass := SphereMesh.new(); glass.radius = 0.09; glass.height = 0.18
	var gm := StandardMaterial3D.new(); gm.emission_enabled = true; gm.emission = Color(1.0, 0.7, 0.35); gm.emission_energy_multiplier = 3.0
	gm.albedo_color = Color(1.0, 0.8, 0.5)
	var g := MeshInstance3D.new(); g.mesh = glass; g.material_override = gm; g.position = Vector3(x - 2.5, 2.85, -1.95); add_child(g)

## رواق دكاكين (مثل القيصرية): أعمدة طين وسقف جذوع قدّام دكاكين مقفلة بأبواب خشب
func _arcade(a: float, b: float) -> void:
	_bx(Vector3(b - a, 4.4, 3.0), Vector3((a + b) * 0.5, 2.2, -3.8), _mud(MUD))
	_bx(Vector3(b - a, 0.35, 2.2), Vector3((a + b) * 0.5, 3.3, -1.3), _mud(MUD_DARK))   # سقف الرواق
	var x := a + 0.4
	var k := 0
	while x < b:
		_bx(Vector3(0.45, 3.1, 0.45), Vector3(x, 1.55, -0.4), _mud(MUD))   # عمود
		if k % 1 == 0 and x + 1.2 < b:
			_bx(Vector3(1.5, 2.2, 0.08), Vector3(x + 1.2, 1.1, -2.27), _flat(WOOD.darkened(0.1 * (k % 3))))   # باب دكان مقفل
			_bx(Vector3(1.7, 0.16, 0.14), Vector3(x + 1.2, 2.3, -2.22), _flat(WOOD.darkened(0.25)))
		x += 2.4; k += 1
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	for i in int((b - a) / 0.55):
		_piece(pr, Vector3(a + (i + 0.5) * 0.55, 4.59, -2.38), _mud(MUD))

## نار تدفئة قبل الفجر (برد يناير): حطب وجمر ودلّة، وضو يرجف، وصوت طقطقة حقيقي (felix.blume، CC0)
func _fire(x: float, z: float) -> void:
	var root := Node3D.new(); root.position = Vector3(x, 0, z); add_child(root)
	var lg := CylinderMesh.new(); lg.top_radius = 0.045; lg.bottom_radius = 0.05; lg.height = 0.7; lg.radial_segments = 6
	for a in [0.0, 60.0, 120.0]:
		_piece(lg, Vector3(0, 0.06, 0), _flat(Color(0.18, 0.12, 0.08)), Vector3(80, a, 0), root)
	for i in 7:   # حجار حول النار
		var st := SphereMesh.new(); st.radius = 0.1; st.height = 0.14; st.radial_segments = 6; st.rings = 3
		var an := i * TAU / 7.0
		_piece(st, Vector3(cos(an) * 0.42, 0.04, sin(an) * 0.42), _mud(Color(0.35, 0.32, 0.28)), Vector3.ZERO, root)
	# دلّة على طرف الجمر
	var dl := CylinderMesh.new(); dl.top_radius = 0.05; dl.bottom_radius = 0.1; dl.height = 0.24; dl.radial_segments = 10
	_piece(dl, Vector3(0.3, 0.14, 0.12), _flat(Color(0.55, 0.42, 0.2)), Vector3.ZERO, root)
	var spout := CylinderMesh.new(); spout.top_radius = 0.012; spout.bottom_radius = 0.025; spout.height = 0.16; spout.radial_segments = 6
	_piece(spout, Vector3(0.39, 0.22, 0.12), _flat(Color(0.55, 0.42, 0.2)), Vector3(0, 0, -55), root)
	# لهب: مخاريط مضيئة تتمايل
	var fl := Node3D.new(); fl.position = Vector3(0, 0.1, 0); root.add_child(fl)
	var fm := StandardMaterial3D.new(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.albedo_color = Color(1.0, 0.55, 0.15, 0.85); fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for i in 3:
		var cone := CylinderMesh.new(); cone.top_radius = 0.0; cone.bottom_radius = 0.12 - i * 0.025; cone.height = 0.42 - i * 0.08; cone.radial_segments = 8
		var m := MeshInstance3D.new(); m.mesh = cone; m.material_override = fm
		m.position = Vector3((i - 1) * 0.06, cone.height * 0.5, (i % 2) * 0.04); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fl.add_child(m)
	var l := OmniLight3D.new(); l.light_color = Color(1.0, 0.55, 0.22); l.light_energy = 1.6; l.omni_range = 4.5
	l.shadow_enabled = false; l.position = Vector3(0, 0.5, 0.2); root.add_child(l)
	var snd := AudioStreamPlayer3D.new(); snd.stream = load("res://audio/fire_crackle.wav")   # التكرار مضبوط في ملف الاستيراد
	snd.volume_db = -4.0; snd.unit_size = 1.6; snd.max_distance = 11.0; snd.autoplay = true
	snd.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE_DISTANCE   # يعلى لما تقرب من القاعدين ويختفي لما تبعد
	root.add_child(snd)
	fires.append([l, fl, randf() * 10.0])

## بوابة البلد: سور طين بأبراج دائرية، والبوابة بعتبة خشب مستوية
func _gate(gx: float) -> void:
	# مثل مدخل الساباط: السور ورا المسار، وفوق المسار سقف البوابة، وقدّام المسار جدار البوابة الأمامي
	# بوجه مسطّح للكاميرا. القافلة تمرّ وراه (تختفي) وتطلع من الجهة الثانية، بدون جدران مايلة.
	var wall_h := 5.6
	_bx(Vector3(12.0, wall_h, 1.2), Vector3(gx, wall_h * 0.5, -3.5), _mud(MUD))   # السور ورا
	var pr := PrismMesh.new(); pr.size = Vector3(0.36, 0.38, 0.16)
	for k in int(12.0 / 0.55):
		_piece(pr, Vector3(gx - 5.9 + k * 0.55, wall_h + 0.19, -2.9), _mud(MUD))
	_tower(gx - 4.6, -4.4, 1.5, 7.4)
	_tower(gx + 4.6, -4.4, 1.5, 7.4)
	# سقف البوابة فوق المسار (جذوع من تحت)
	_bx(Vector3(4.4, 1.8, 5.6), Vector3(gx, 4.7, -0.3), _mud(MUD_DARK))
	var lc := CylinderMesh.new(); lc.top_radius = 0.09; lc.bottom_radius = 0.09; lc.height = 5.6; lc.radial_segments = 6
	for k in 8:
		_piece(lc, Vector3(gx - 1.9 + k * 0.54, 3.77, -0.3), _flat(WOOD), Vector3(90, 0, 0))
	# الجدار الأمامي: قطعة وحدة مسطّحة قدّام المسار تغطي اللي يمرّون وراها
	_bx(Vector3(3.2, wall_h, 0.6), Vector3(gx, wall_h * 0.5, 2.7), _mud(MUD))
	_bx(Vector3(3.3, 0.55, 0.66), Vector3(gx, 0.27, 2.7), _mud(MUD.darkened(0.3)))
	for k in 6:
		_piece(pr, Vector3(gx - 1.35 + k * 0.54, wall_h + 0.19, 3.0), _mud(MUD))
	var tri := PrismMesh.new(); tri.size = Vector3(0.22, 0.24, 0.04)
	for k in 3:
		_piece(tri, Vector3(gx - 0.4 + k * 0.4, wall_h - 1.2, 3.005), _flat(HOLE))

## ساقية ري بين النخل (عيون الأحساء وسواقيها)
func _channel(a: float, b: float, z: float) -> void:
	_bx(Vector3(b - a, 0.12, 0.25), Vector3((a + b) * 0.5, 0.06, z - 0.5), _mud(MUD_DARK))
	_bx(Vector3(b - a, 0.12, 0.25), Vector3((a + b) * 0.5, 0.06, z + 0.5), _mud(MUD_DARK))
	var wm := StandardMaterial3D.new(); wm.albedo_color = Color(0.05, 0.07, 0.09); wm.roughness = 0.15; wm.metallic_specular = 0.8
	var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(b - a, 0.75); w.mesh = pm
	w.material_override = wm; w.position = Vector3((a + b) * 0.5, 0.03, z); add_child(w)

## كثبان واطية برا البوابة
func _dune(x: float, z: float, w: float, h: float) -> void:
	var s := SphereMesh.new(); s.radius = 1.0; s.height = 2.0; s.radial_segments = 16; s.rings = 8
	var m := _piece(s, Vector3(x, -h * 0.35, z), _mud(Color(0.58, 0.5, 0.38)))
	m.scale = Vector3(w, h, w * 0.45)

func _build_set() -> void:
	seed(1932)
	# الصف الأول على السكة (السطوح والشُرَف ظاهرة)، يتقطع عند السوابيط والمسجد والسوق والساحة
	# حوش صغير مفتوح على السكة، فيه نار ودكّتين
	_row(-10.0, FIRES[0][0] - 3.6, -2.6, 3.5, 4.3, 0)
	_house(FIRES[0][0], -5.0, 7.2, 4.0, 3.0, GYPSUM, true, false)
	_row(FIRES[0][0] + 3.6, SABATS[0][0] - 0.5, -2.6, 3.5, 4.3, 1)
	_row(SABATS[0][1] + 0.8, MOSQUE_X - 5.2, -2.6, 3.6, 4.4, 1)
	_mosque(MOSQUE_X)
	_row(MOSQUE_X + 5.2, SABATS[1][0] - 0.5, -2.6, 3.5, 4.2, 2)
	_row(SABATS[1][1] + 0.8, SUQ0, -2.6, 3.6, 4.3, 3)
	_arcade(SUQ0, SUQ1)
	_row(SUQ1, SABATS[2][0] - 0.5, -2.6, 3.6, 4.0, 4)
	for sb in SABATS: _sabat(sb[0], sb[1])
	# الساحة: بيوت أعلى ورا، ومخزنين بأبواب مفتوحة عند الأحمال
	_row(SQUARE0, GROVE0 - 4.0, -4.6, 3.8, 4.8, 5)
	for px in [PILE_A, PILE_B]:
		_bx(Vector3(1.4, 2.2, 0.1), Vector3(px, 1.1, -3.05), _flat(HOLE))   # باب المخزن مفتوح
		_bx(Vector3(1.9, 0.22, 0.2), Vector3(px, 2.3, -3.0), _flat(WOOD.darkened(0.2)))
	for px in [124.0, 149.0, 171.0]:
		_palm(px, -6.4 + randf_range(-0.3, 0.3), randf_range(5.6, 6.8), randf_range(-6, 6))
	_row(GROVE0 - 4.0, GROVE0, -4.6, 3.5, 4.0, 6)   # ورا مسار القافلة (z -1.5) عشان ما تدخل الذلول بالجدار
	# نخل داخل البلد مع ساقية
	var x := GROVE0
	while x < GATE_X - 4.0:
		_palm(x + randf_range(-0.5, 0.5), randf_range(-4.5, -6.0), randf_range(5.0, 7.5), randf_range(-8, 8))
		_palm(x + 1.4 + randf_range(-0.5, 0.5), randf_range(-8.0, -11.0), randf_range(6.0, 8.5), randf_range(-8, 8))
		x += 2.8
	_channel(GROVE0, GATE_X - 4.0, -2.6)
	_bx(Vector3(GATE_X - GROVE0, 1.1, 0.4), Vector3((GATE_X + GROVE0) * 0.5, 0.55, -12.5), _mud(MUD_DARK))   # جدار البستان
	_gate(GATE_X)
	# برا البوابة: نخل متفرق يقل، وبعدين رمل وكثبان في الضباب
	for k in 6:
		_palm(GATE_X + 5.0 + k * 3.2 + randf_range(-1.0, 1.0), randf_range(-4.0, -9.0), randf_range(5.0, 7.0), randf_range(-10, 10))
	for k in 9:
		_dune(GATE_X + 8.0 + k * 6.0, randf_range(-8.0, -16.0), randf_range(5.0, 9.0), randf_range(1.0, 2.2))
	# الصف الثاني: بيوت دورين خلف، يذوبون في الضباب
	var xs := -12.0; var i := 0
	var tones := [MUD, GYPSUM, MUD_DARK, MUD, GYPSUM]
	while xs < GROVE0:
		var w3 := randf_range(4.5, 7.0)
		if absf(xs - MOSQUE_X) > 7.0:
			_house(xs + w3 * 0.5, -13.0, w3, randf_range(5.0, 6.4), 4.0, tones[(i + 1) % tones.size()], false, true)
		xs += w3 + randf_range(0.3, 2.5); i += 1
	# بعيد: الكوت (القلعة) بأبراجها، وقبة ومنارة قصر إبراهيم، وغابة نخل الأحساء
	_bx(Vector3(60.0, 8.0, 2.0), Vector3(95.0, 4.0, -28.0), _mud(MUD_DARK))
	for tx in [68.0, 84.0, 100.0, 116.0, 124.0]:
		_tower(tx, -27.5, 2.4, 11.0)
	var dome := SphereMesh.new(); dome.radius = 4.2; dome.height = 5.2; dome.is_hemisphere = true
	_piece(dome, Vector3(96.0, 8.0, -31.0), _mud(GYPSUM))
	_bx(Vector3(9.0, 8.0, 9.0), Vector3(96.0, 4.0, -31.0), _mud(GYPSUM))
	var mn := CylinderMesh.new(); mn.top_radius = 0.9; mn.bottom_radius = 1.3; mn.height = 17.0; mn.radial_segments = 10
	_piece(mn, Vector3(103.0, 8.5, -30.0), _mud(GYPSUM))
	for k in 70:
		_palm(-14.0 + k * 3.4 + randf_range(-1.0, 1.0), randf_range(-16.0, -22.0), randf_range(7.0, 10.0), randf_range(-8, 8))
	# مقدمة المشهد: ظلال نخل وزوايا بيوت قريبة من الكاميرا
	for fgx in [3.5, 27.5, 55.0, 95.0, 131.0, 176.0, 192.0, 200.0, 220.0]:
		_palm(fgx, 5.0, randf_range(3.6, 4.4), randf_range(-8, 8))   # نخل قريب من الكاميرا بنفس أسلوب الباقي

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

var npc_speed := {}        # سرعة المشي المقاسة من الحركة نفسها (القدم المرتكزة تثبت على الأرض)

func _npc(key: String, path: String, height: float, x: float, z: float, face: float) -> Node3D:
	var n: Node3D = load(path).instantiate()
	add_child(n)
	var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	var hb := sk.find_bone("Head")
	var head_y := (sk.global_transform * sk.get_bone_global_rest(hb)).origin.y if hb >= 0 else 0.0
	n.scale = Vector3.ONE * (height * 0.9 / head_y if head_y > 0.3 else height)
	if hb >= 0:
		# التفاتة الراس للبطل لما يمر جنبه
		var la := LookAtModifier3D.new()
		la.bone_name = "Head"
		la.forward_axis = SkeletonModifier3D.BONE_AXIS_PLUS_Z
		la.primary_rotation_axis = Vector3.AXIS_Y
		la.use_angle_limitation = true
		la.symmetry_limitation = true
		la.primary_limit_angle = deg_to_rad(110.0)
		la.secondary_limit_angle = deg_to_rad(30.0)
		la.duration = 0.6
		la.influence = 0.0
		sk.add_child(la)
		npc_look[key] = la
	n.position = Vector3(x, 0, z)
	_toonify(n)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for si in (mi as MeshInstance3D).get_surface_override_material_count():
			var sm = (mi as MeshInstance3D).get_surface_override_material(si)
			if sm is ShaderMaterial: sm.set_shader_parameter("sat", 0.38)
	if TOWN_TEX.has(key):
		var ttx: Texture2D = load(TOWN_TEX[key])
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			for si in (mi as MeshInstance3D).get_surface_override_material_count():
				var sm2 = (mi as MeshInstance3D).get_surface_override_material(si)
				if sm2 is ShaderMaterial: sm2.set_shader_parameter("albedo_tex", ttx)
	if npc_sit.get(key, false):
		var sp = SitPose.new(); sk.add_child(sp); npc_sitmod[key] = sp
		npc_sitamt[key] = 1.0; npc_sitgoal[key] = 1.0
	for vi in n.find_children("*", "VisualInstance3D", true, false):
		(vi as VisualInstance3D).layers = 3
	var ap: AnimationPlayer = n.find_child("AnimationPlayer", true, false)
	for an in ap.get_animation_list():
		ap.get_animation(an).loop_mode = Animation.LOOP_LINEAR
	StepAnim.of(self).add(n)   # ١٢ لقطة بالثانية مثل البطل
	npcs[key] = n
	npc_walk[key] = 0.0
	npc_dir[key] = face
	npc_speed[key] = _measure_walk(key, sk, ap, n.scale.x)
	n.rotation_degrees.y = _yaw(key, face, true)
	_npc_anim(key, false)
	return n

## سرعة المشي من الحركة: القدم اللي على الأرض ترجع لورا بنفس سرعة الجسم لقدّام
func _measure_walk(key: String, sk: Skeleton3D, ap: AnimationPlayer, sc: float) -> float:
	var wa := ""
	for an in ap.get_animation_list():
		if "walk" in an: wa = an
	if wa == "": return 1.0
	var a := ap.get_animation(wa)
	var foot := -1
	for i in sk.get_bone_count():
		var nm := sk.get_bone_name(i)
		if nm == "L_Foot" or nm.ends_with("L_Foot") or (key.begins_with("camel") and nm.ends_with("_Limb_3")):
			foot = i; break
	if foot < 0: return 1.0
	ap.play(wa)
	var lo := 1e9; var hi := -1e9
	for k in 48:
		ap.seek(a.length * k / 48.0, true)
		sk.force_update_all_bone_transforms()
		var o := sk.get_bone_global_pose(foot).origin
		var f := -o.z if key.begins_with("camel") else o.x   # المحور الأمامي المحلي
		lo = minf(lo, f); hi = maxf(hi, f)
	ap.stop()
	var spd := 2.0 * (hi - lo) * sc / a.length
	return clampf(spd, 0.4, 2.0)

func _npc_anim(key: String, walking: bool) -> void:
	var ap: AnimationPlayer = npcs[key].find_child("AnimationPlayer", true, false)
	var list := ap.get_animation_list()
	if key.begins_with("camel"):
		return
	var want := "walk" if walking else "idle"
	if not list.has(want): want = list[0]
	npc_idle_t[key] = randf_range(2.0, 9.0)   # أول حركة وقوف بوقت عشوائي، عشان ما يتحركون سوا
	ap.play(want, 0.35)
	if not walking: ap.seek(randf() * ap.get_animation(want).length)

## لقطة الوقوف للذلول من حركة المشي: الأرجل الأربع أقرب ما يكون تحت الجسم
func _camel_rest_pose() -> void:
	var c: Node3D = npcs[camels[0]]
	var sk: Skeleton3D = c.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = c.find_child("AnimationPlayer", true, false)
	var an := ap.get_animation(ap.get_animation_list()[0])
	var feet := []
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("_Limb_3"): feet.append(i)
	var best := 1e9
	for k in 96:
		var tt := an.length * k / 96.0
		ap.seek(tt, true)
		var xs := []
		var ymax := 0.0
		for f in feet:
			var o := sk.get_bone_global_pose(f).origin
			xs.append(o.z); ymax = maxf(ymax, o.y)
		var spread: float = (absf(xs[0] - xs[1]) + absf(xs[2] - xs[3])) * 0.2 + ymax * 10.0 if xs.size() == 4 else ymax   # الأهم: الأربع على الأرض
		if spread < best: best = spread; camel_rest = tt
	for ck in camels:
		var csk: Skeleton3D = npcs[ck].find_children("*", "Skeleton3D", true, false)[0]
		var hb := csk.find_bone("tripo__Head_0")
		_npc_anim(ck, false)
		var cap: AnimationPlayer = npcs[ck].find_child("AnimationPlayer", true, false)
		cap.stop(); csk.reset_bone_poses(); csk.force_update_all_bone_transforms()   # وقفة الربط الأصلية: الأربع على الأرض
		var bd := {}
		for bn in CAMEL_BONES:
			var bi := csk.find_bone(bn)
			if bi < 0: continue
			bd[bn] = [bi, csk.get_bone_pose_rotation(bi), csk.get_bone_global_pose(bi).basis.get_rotation_quaternion().inverse()]
		# معايرة: أي اتجاه دوران يقدّم الرجل، وأي اتجاه يرفع القدم، وطول الرجل
		var cal := {}
		for lg in CAMEL_LEGS:
			var hip := csk.find_bone(CAMEL_LEGS[lg][0]); var kn := csk.find_bone(CAMEL_LEGS[lg][1]); var ft := csk.find_bone(CAMEL_LEGS[lg][2])
			var f0 := csk.get_bone_global_pose(ft).origin
			var leg_len := csk.get_bone_global_pose(hip).origin.distance_to(f0)
			var q0 := csk.get_bone_pose_rotation(hip)
			csk.set_bone_pose_rotation(hip, q0 * Quaternion((bd[CAMEL_LEGS[lg][0]][2] * Vector3.RIGHT).normalized(), 0.15))
			csk.force_update_all_bone_transforms()
			var hs := -signf(csk.get_bone_global_pose(ft).origin.z - f0.z)   # + يقدّم (−Z)
			csk.set_bone_pose_rotation(hip, q0)
			var k0 := csk.get_bone_pose_rotation(kn)
			csk.set_bone_pose_rotation(kn, k0 * Quaternion((bd[CAMEL_LEGS[lg][1]][2] * Vector3.RIGHT).normalized(), 0.3))
			csk.force_update_all_bone_transforms()
			var ks := signf(csk.get_bone_global_pose(ft).origin.y - f0.y)
			csk.set_bone_pose_rotation(kn, k0); csk.force_update_all_bone_transforms()
			cal[lg] = [hs if hs != 0.0 else 1.0, ks if ks != 0.0 else 1.0, leg_len]
		camel_bones[ck] = {"sk": csk, "b": bd, "ph": randf() * 20.0, "cal": cal, "gait": randf(),
			"yaw": 0.0, "pitch": 0.0, "ty": 0.0, "tp": 0.0, "look_t": randf_range(1.0, 6.0),
			"chew": randf_range(0.0, 4.0), "tail_t": randf_range(2.0, 8.0), "tail": 0.0,
			"leg_t": randf_range(6.0, 20.0), "leg": -1.0, "shift": randf_range(0.0, 6.0)}

## دوران عظم حول محور بإحداثيات المجسّم (X جنب، Y فوق) فوق وضعه الأصلي
func _cb_rot(c: Dictionary, bn: String, axis: Vector3, ang: float, q_extra := Quaternion()) -> void:
	if not c["b"].has(bn): return
	var d: Array = c["b"][bn]
	(c["sk"] as Skeleton3D).set_bone_pose_rotation(d[0], d[1] * Quaternion((d[2] * axis).normalized(), ang) * q_extra)

## طول نص الخطوة على الأرض (م) بعد التكبير
func _camel_half_stride(ck: String) -> float:
	var c: Dictionary = camel_bones[ck]
	var ll: float = (c["cal"]["FL"][2] + c["cal"]["HL"][2]) * 0.5 * npcs[ck].scale.x
	return ll * sin(PACE_SWING)

func _camel_pace(ck: String, delta: float, v: float) -> void:
	var c: Dictionary = camel_bones[ck]
	# التردد من السرعة: القدم على الأرض ما تزحلق (مدة الارتكاز تقطع ٢×نص الخطوة)
	var f: float = PACE_DUTY * v / (2.0 * _camel_half_stride(ck))
	c["gait"] = fmod(c["gait"] + f * delta, 1.0)
	for lg in CAMEL_LEGS:
		var p: float = fmod(c["gait"] + (0.0 if lg.ends_with("L") else 0.5), 1.0)
		var sw: float; var lift := 0.0
		if p < PACE_DUTY: sw = lerpf(1.0, -1.0, p / PACE_DUTY)   # ارتكاز: الرجل ترجع بسرعة ثابتة
		else:
			var u := (p - PACE_DUTY) / (1.0 - PACE_DUTY)
			sw = lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, u)); lift = sin(u * PI)
		var cl: Array = c["cal"][lg]
		_cb_rot(c, CAMEL_LEGS[lg][0], Vector3.RIGHT, sw * PACE_SWING * cl[0])
		_cb_rot(c, CAMEL_LEGS[lg][1], Vector3.RIGHT, lift * (0.75 if lg.begins_with("F") else 0.55) * cl[1])
	var g: float = c["gait"] * TAU
	# الرهوان يتمايل يمين ويسار، والراس يهز مرتين بكل دورة
	_cb_rot(c, "tripo__Spine_0", Vector3.FORWARD, sin(g) * 0.045)
	_cb_rot(c, "tripo__Head_0", Vector3.RIGHT, sin(g * 2.0) * 0.05)
	_cb_rot(c, "tripo__Head_1", Vector3.RIGHT, sin(g * 2.0 - 0.6) * 0.07)
	_cb_rot(c, "tripo__Head_2", Vector3.RIGHT, 0.0)
	_cb_rot(c, "tripo__Head_3", Vector3.RIGHT, sin(g * 2.0 - 1.1) * 0.05)
	_cb_rot(c, "bone_47", Vector3.UP, sin(g) * 0.12)
	_cb_rot(c, "bone_48", Vector3.UP, sin(g - 0.5) * 0.12)

func _camel_life(ck: String, delta: float) -> void:
	var c: Dictionary = camel_bones[ck]
	var ap: AnimationPlayer = npcs[ck].find_child("AnimationPlayer", true, false)
	ap.active = false   # الوضع ثابت من لقطة الوقوف، والحركة كلها من هنا
	for lg in CAMEL_LEGS:
		if lg != "HL":
			_cb_rot(c, CAMEL_LEGS[lg][0], Vector3.RIGHT, 0.0); _cb_rot(c, CAMEL_LEGS[lg][1], Vector3.RIGHT, 0.0)
	_cb_rot(c, "bone_37", Vector3.RIGHT, 0.0); _cb_rot(c, "tripo__1_Left_Limb_0", Vector3.RIGHT, 0.0)
	var ph: float = t + c["ph"]
	# الراس: يلتفت أو ينزل يشم الأرض بين حين وحين
	c["look_t"] -= delta
	if c["look_t"] <= 0.0:
		c["look_t"] = randf_range(3.0, 9.0)
		var r := randf()
		if r < 0.3: c["ty"] = 0.0; c["tp"] = 0.0
		elif r < 0.55: c["ty"] = randf_range(-0.2, 0.2); c["tp"] = randf_range(0.35, 0.55)   # ينزل راسه
		else: c["ty"] = randf_range(-0.55, 0.55); c["tp"] = randf_range(-0.1, 0.12)
	c["yaw"] = lerpf(c["yaw"], c["ty"], 1.0 - exp(-delta * 1.4))
	c["pitch"] = lerpf(c["pitch"], c["tp"], 1.0 - exp(-delta * 1.1))
	# الاجترار: بالفترات، الفك يطحن (حركة صغيرة سريعة بطرف الراس)
	c["chew"] -= delta
	if c["chew"] < -6.0: c["chew"] = randf_range(3.0, 7.0)
	var chew: float = sin(ph * 11.0) * 0.05 if c["chew"] > 0.0 else 0.0
	var y: float = c["yaw"]; var p: float = c["pitch"] + sin(ph * 0.5) * 0.03
	_cb_rot(c, "tripo__Head_0", Vector3.UP, y * 0.35, Quaternion(Vector3.RIGHT, -p * 0.3))
	_cb_rot(c, "tripo__Head_1", Vector3.UP, y * 0.35, Quaternion(Vector3.RIGHT, -p * 0.5))
	_cb_rot(c, "tripo__Head_2", Vector3.UP, y * 0.3, Quaternion(Vector3.RIGHT, -p * 0.4))
	_cb_rot(c, "tripo__Head_3", Vector3.RIGHT, p * 0.5 + chew, Quaternion(Vector3.FORWARD, chew * 0.6))
	# الذيل: يهفّ للذبان بين حين وحين
	c["tail_t"] -= delta
	if c["tail_t"] <= 0.0: c["tail_t"] = randf_range(4.0, 12.0); c["tail"] = 1.4
	c["tail"] = maxf(0.0, c["tail"] - delta)
	var tw: float = sin(c["tail"] * 14.0) * 0.5 * minf(c["tail"], 1.0) + sin(ph * 0.8) * 0.05
	_cb_rot(c, "bone_47", Vector3.UP, tw)
	_cb_rot(c, "bone_48", Vector3.UP, tw * 0.8)
	# رجل ورا ترتفع شوي وترجع (تريّح) — منحنى ناعم ١٫٦ ث
	c["leg_t"] -= delta
	if c["leg_t"] <= 0.0 and c["leg"] < 0.0: c["leg"] = 0.0; c["leg_t"] = randf_range(12.0, 28.0)
	var lift := 0.0
	if c["leg"] >= 0.0:
		c["leg"] += delta
		lift = sin(clampf(c["leg"] / 1.6, 0.0, 1.0) * PI)
		if c["leg"] > 1.6: c["leg"] = -1.0
	_cb_rot(c, "tripo__1_Left_Limb_1", Vector3.RIGHT, -lift * 0.35)
	_cb_rot(c, "tripo__1_Left_Limb_2", Vector3.RIGHT, lift * 0.9)
	# نقل الثقل: الجسم يميل شوي يمين ويسار ببطء
	var sh: float = sin(ph * 0.21 + c["shift"]) * 0.025
	_cb_rot(c, "tripo__Spine_0", Vector3.FORWARD, sh, Quaternion(Vector3.UP, sh * 0.5))

func _npc_go(key: String, goal: float, spd := -1.0) -> void:
	npc_goal[key] = goal
	npc_walk[key] = npc_speed[key] if spd < 0.0 else spd

	npc_dir[key] = 1.0 if goal > npcs[key].position.x else -1.0
	var ap: AnimationPlayer = npcs[key].find_child("AnimationPlayer", true, false)
	_npc_anim(key, true)
	# الحركة تمشي بنفس نسبة السرعة المطلوبة عشان القدم ما تزحلق
	ap.speed_scale = npc_walk[key] / npc_speed[key]

func _update_npcs(delta: float) -> void:
	for k in npcs:
		var spd: float = npc_walk[k]
		if spd <= 0.0: continue
		var n: Node3D = npcs[k]
		var g: float = npc_goal[k]
		# يبدأ يمشي بعد ما يلف لجهة المشي
		var target := deg_to_rad(_yaw(k, npc_dir[k], false))
		if absf(angle_difference(n.rotation.y, target)) > 0.6: continue
		n.position.x = move_toward(n.position.x, g, spd * delta)
		if k.begins_with("camel") and camel_bones.has(k): _camel_pace(k, delta, spd)
		if absf(n.position.x - g) < 0.01:
			npc_walk[k] = 0.0
			(n.find_child("AnimationPlayer", true, false) as AnimationPlayer).speed_scale = 1.0
			_npc_anim(k, false)
	# حياة وهم واقفين: كل واحد يسوي حركة بوقت عشوائي ثم يرجع للوقوف
	for k in npc_idle_t:
		var ap: AnimationPlayer = npcs[k].find_child("AnimationPlayer", true, false)
		# الناس البعيدين عن الكاميرا: نوقف حركتهم (أخف على الجوال)
		var far := absf(npcs[k].position.x - cam.position.x) > 22.0
		if k in camels:
			ap.active = false   # الذلول كلها حركة برمجية (وقوف حي + رهوان)
			continue
		ap.active = not far
		if far: continue
		if npc_walk[k] > 0.0 or npc_sit.get(k, false) or npc_turning.get(k, false):
			if npc_look.has(k) and npc_walk[k] > 0.0: npc_look[k].influence = move_toward(npc_look[k].influence, 0.0, delta * 2.0)
			if not npc_sit.get(k, false) and not npc_turning.get(k, false): continue
		elif has_meta("talking") and absf(npcs[k].position.x - hero.position.x) < 5.0:
			# وقت السالفة: اللي يسولفون يوقفون الحركات العشوائية ويظلون بوقفة هادية لين تخلص
			if ap.current_animation != "idle": ap.play("idle", 0.4)
			npc_idle_t[k] = randf_range(3.0, 7.0)
		else:
			npc_idle_t[k] -= delta
			if npc_idle_t[k] <= 0.0:
				var alts := []
				for an in ap.get_animation_list():
					# «الحكّة» (ترفع اليد وتنحني لورا مثل تمرين تمدد) بس لحارس البوابة، والشايب كمان بدون «انتظار»
					if an != "idle" and an != "walk" and an != "sit" and (an != "scratch" or k == "t_f") and not (k == "old" and an == "wait"): alts.append(an)
				if ap.current_animation == "idle" and alts.size() > 0:
					var a: String = alts[randi() % alts.size()]
					ap.play(a, 0.6)
					npc_idle_t[k] = ap.get_animation(a).length - 0.6
				else:
					ap.play("idle", 0.6)
					npc_idle_t[k] = randf_range(5.0, 12.0)
		# التفاتة للبطل لما يقرب (أقل من ٢٫٥ م)
		if npc_look.has(k):
			var la: LookAtModifier3D = npc_look[k]
			var near := absf(npcs[k].position.x - hero.position.x) < 2.5 and phase != "intro"
			if near and la.target_node.is_empty(): la.target_node = la.get_path_to(hero_head)
			la.influence = move_toward(la.influence, 0.8 if near else 0.0, delta * 1.5)
	# القعدة والقومة: الحوض والفخذين يتحركون بمنحنى ناعم (ثانية تقريبًا) والصدر يميل لقدّام بنص القومة
	for k in npc_sitmod:
		var a0: float = npc_sitamt[k]
		var a1: float = move_toward(a0, npc_sitgoal[k], delta / 1.1)
		npc_sitamt[k] = a1
		var sp = npc_sitmod[k]
		sp.amount = smoothstep(0.0, 1.0, a1)
		sp.lean = sin(a1 * PI) * 0.9 if a1 > 0.0 and a1 < 1.0 else 0.0
		# بعد ما يرجع يلف لمكانه: يقعد
		if npc_resit.get(k, false) and not npc_turning.get(k, false) and absf(angle_difference(npcs[k].rotation.y, deg_to_rad(_yaw(k, npc_dir[k], true)))) < 0.05:
			npc_resit.erase(k); npc_sitgoal[k] = 1.0
	# الالتفات: الماشي يلف لجهة المشي بنعومة؛ الواقف يلف بخطوات صغيرة (رجليه تتحرك، مو يدور مثل الكرسي)
	for k in npcs:
		var target := deg_to_rad(_yaw(k, npc_dir[k], npc_walk[k] <= 0.0))
		if k in camels or npc_walk[k] > 0.0:
			npcs[k].rotation.y = lerp_angle(npcs[k].rotation.y, target, 1.0 - exp(-delta * 4.0))
			continue
		if npc_sitamt.get(k, 0.0) > 0.0: continue   # القاعد ما يلف قبل ما يقوم
		var diff := angle_difference(npcs[k].rotation.y, target)
		var ap2: AnimationPlayer = npcs[k].find_child("AnimationPlayer", true, false)
		if absf(diff) > 0.03:
			if not npc_turning.get(k, false):
				npc_turning[k] = true
				ap2.play("walk", 0.25); ap2.speed_scale = 0.6
			npcs[k].rotation.y += clampf(diff, -deg_to_rad(120.0) * delta, deg_to_rad(120.0) * delta)
		elif npc_turning.get(k, false):
			npcs[k].rotation.y = target
			npc_turning[k] = false
			ap2.speed_scale = 1.0
			_npc_anim(k, false)
	# الذلول واقفة بمكانها لكنها حيّة: كل وحدة على كيفها
	for ck in camels:
		if npc_walk[ck] > 0.0 or not camel_bones.has(ck): continue
		_camel_life(ck, delta)
	# خطام أول ذلول: حبل مرخي (منحني لتحت) من خشم الذلول؛ قبل ما يمسكه الشاب طرفه طايح بالأرض
	if phase in ["depart", "end"] and busy.has("young"):
		_update_lead_rope()
	# حبال القطار: من ذيل كل ذلول لراس اللي وراها
	for i in ropes.size():
		# الذلول اللي قدّام ذيلها مربوط بخطام اللي وراها
		var lead: Node3D = npcs[camels[i + 1]]; var foll: Node3D = npcs[camels[i]]
		var p0 := lead.global_position + Vector3(-0.95 * npc_dir[camels[i + 1]], 1.15, 0.0)
		var p1 := foll.global_position + Vector3(1.05 * npc_dir[camels[i]], 1.55, 0.0)
		var r: MeshInstance3D = ropes[i]
		var d := p1 - p0
		if d.length() < 0.05: continue
		r.global_position = (p0 + p1) * 0.5 - Vector3(0, 0.12, 0)
		(r.mesh as CylinderMesh).height = d.length()
		r.global_basis = Basis(Quaternion(Vector3.UP, d.normalized()))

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

func _khurj() -> Node3D:
	# خُرج: كيسين منسوجين مربوطين بشريط، ينسدح على الشداد
	var r := Node3D.new()
	var b := BoxMesh.new(); b.size = Vector3(0.36, 0.42, 0.2)
	var m := _mud(Color(0.42, 0.2, 0.14))
	_piece(b, Vector3(-0.24, 0.21, 0), m, Vector3.ZERO, r)
	_piece(b, Vector3(0.24, 0.21, 0), m, Vector3.ZERO, r)
	var band := BoxMesh.new(); band.size = Vector3(0.84, 0.06, 0.21)
	_piece(band, Vector3(0, 0.3, 0), _flat(Color(0.45, 0.36, 0.2)), Vector3.ZERO, r)
	_piece(band, Vector3(0, 0.12, 0), _flat(Color(0.12, 0.1, 0.1)), Vector3.ZERO, r)
	return r

## الأحمال: نص عند المخزن الأول ونص عند الثاني (٤ قرب، ٤ أكياس تمر، ٤ خروج)
const PILE_DEF := [["qirba", "qirba", "sack", "sack", "khurj", "qirba"], ["sack", "khurj", "qirba", "sack", "khurj", "khurj"]]
## أماكن الأحمال حول السنام بالمتر من أصل الذلول (وجهها شرق): اثنين على الجنب القريب، وواحد فوق ورا السنام
const LOAD_SLOTS := [Vector3(-0.34, 1.12, 0.30), Vector3(0.20, 1.12, 0.30), Vector3(-0.05, 1.32, -0.26)]

func _spawn_items() -> void:
	for p in 2:
		var px: float = [PILE_A, PILE_B][p]
		var defs: Array = PILE_DEF[p]
		for i in defs.size():
			var k: String = defs[i]
			var n: Node3D = _qirba() if k == "qirba" else (_sack() if k == "sack" else _khurj())
			add_child(n)
			n.position = Vector3(px - 1.4 + i * 0.56, 0.0, -2.2 + (i % 2) * 0.35)
			n.rotation_degrees.y = randf_range(-20, 20)
			items.append({"node": n, "kind": k, "state": "ground"})
	total_items = items.size()

func near_item():
	if carried != null: return null
	var best = null
	var bd := 0.8
	for it in items:
		if it["state"] != "ground": continue
		var dd := absf((it["node"] as Node3D).position.x - hero.position.x)
		if dd < bd: bd = dd; best = it
	return best

## أقرب ذلول فيها مكان للحمل
func near_camel() -> String:
	if carried == null: return ""
	for ck in camels:
		if camel_load[ck] < LOAD_SLOTS.size() and absf(npcs[ck].position.x - hero.position.x) < 1.7:
			return ck
	return ""

func act() -> void:
	if phase != "load": return
	var ck := near_camel()
	if ck != "":
		_load_on_camel(carried, ck); carried = null
		return
	var it = near_item()
	if it != null:
		it["state"] = "carried"; carried = it
		_play_rand("cloth_", 4, -10.0, -6.0)
		if it["kind"] == "qirba": _sfx_once("water_slosh_0", -8.0)

func _load_on_camel(it, ck: String) -> void:
	var n: Node3D = it["node"]
	var cam_n: Node3D = npcs[ck]
	var slot: int = camel_load[ck]
	n.scale = Vector3.ONE * 0.85
	n.rotation_degrees = Vector3(0, 90 if it["kind"] == "khurj" else 0, 90 if it["kind"] == "qirba" else 0)
	# الخُرج ينسدح فوق الشداد (كيس على كل جنب)، والباقي معلّق على الجنب
	n.global_position = cam_n.global_position + (Vector3(LOAD_SLOTS[slot].x, 1.28, 0.0) if it["kind"] == "khurj" else LOAD_SLOTS[slot])
	n.reparent(cam_n, true)
	var rope := CylinderMesh.new(); rope.top_radius = 0.012; rope.bottom_radius = 0.012; rope.height = 0.4; rope.radial_segments = 4
	var rp := MeshInstance3D.new(); rp.mesh = rope; rp.material_override = _flat(Color(0.35, 0.28, 0.18))
	cam_n.add_child(rp)
	rp.global_position = n.global_position + Vector3(0, 0.35, 0)
	it["state"] = "loaded"
	camel_load[ck] = slot + 1
	loaded += 1
	# حمل على الشداد: «همّة» قماش/خيش ناعمة، مو خبطة على خشب
	_sfx_once("sack_soft_%d" % (loaded % 3), -7.0)
	_play_rand("cloth_", 4, -16.0, -12.0)
	if it["kind"] == "qirba": _sfx_once("water_slosh_0", -10.0)
	if loaded >= total_items:
		_set_phase("line")
	else:
		_hint("تحمّل %d من %d" % [loaded, total_items])

func _update_carried() -> void:
	if carried == null: return
	var n: Node3D = carried["node"]
	# على الظهر بين الكتفين، مزاح للخلف عكس جهة المشي
	var sp := _bone_xf("Spine").origin
	var lift: float = {"qirba": 0.2, "sack": 0.27, "khurj": 0.22}[carried["kind"]]
	n.global_position = sp + Vector3(-0.27 * facing, -0.02 - lift * 0.8, 0.02)
	n.scale = Vector3.ONE * 0.8
	n.rotation_degrees = Vector3(0, 90 if carried["kind"] == "khurj" else (0 if facing > 0.0 else 180), (-70 if carried["kind"] == "qirba" else -20) * facing)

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

## الحوار: يمشي لحاله سطر سطر، وكل ضغطة على الشاشة تنقل للسطر اللي بعده.
## البطل ما يتحرك لين تخلص المحادثة. السطر ممكن ينتظر شرط (مثلًا: لين يقوم القاعد ويلف).
var dlg: Array = []
var dlg_i := -1
var dlg_t := 0.0
var dlg_wait := false
var dlg_done := Callable()
var dlg_frame := -1

func _show_line(who: String, line: String) -> void:
	assert(FUSHA.has(line), "سطر بدون ترجمة فصحى: " + line)
	sub.text = "[center][color=#d8a45e]%s:[/color] %s[/center]" % [who, FUSHA.get(line, line)]
	sub.modulate.a = 0.0
	create_tween().tween_property(sub, "modulate:a", 1.0, 0.2)

func _dialogue(entries: Array, done := Callable()) -> void:
	dlg = entries; dlg_i = -1; dlg_done = done
	dlg_frame = Engine.get_process_frames()   # نفس الضغطة اللي فتحت الحوار (زر «تحدّث») ما تتخطّى أول سطر
	set_meta("talking", true)
	_dlg_next()

func _dlg_next() -> void:
	dlg_i += 1
	if dlg_i >= dlg.size():
		dlg_i = -1; dlg = []
		create_tween().tween_property(sub, "modulate:a", 0.0, 0.4)
		remove_meta("talking")
		if dlg_done.is_valid(): dlg_done.call()
		return
	var e: Dictionary = dlg[dlg_i]
	dlg_wait = e.has("wait")
	if not dlg_wait: _dlg_show(e)

func _dlg_show(e: Dictionary) -> void:
	dlg_wait = false
	if e.has("on"): (e["on"] as Callable).call()
	_show_line(e["who"], e["line"])
	# مدة السطر على قد طوله (تكفي للقراءة)
	dlg_t = maxf(2.4, FUSHA.get(e["line"], e["line"]).length() * 0.075 + 1.2)

func _update_dialogue(delta: float) -> void:
	if dlg_i < 0: return
	var e: Dictionary = dlg[dlg_i]
	if dlg_wait:
		if (e["wait"] as Callable).call(): _dlg_show(e)
		return
	dlg_t -= delta
	if dlg_t <= 0.0: _dlg_next()

## ضغطة على الشاشة (أو زر الفأرة) أثناء الحوار: السطر اللي بعده على طول
func skip_line() -> void:
	if dlg_i >= 0 and not dlg_wait and Engine.get_process_frames() > dlg_frame + 1: _dlg_next()

func _input(e: InputEvent) -> void:
	if dlg_i < 0: return
	if (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed):
		skip_line()

## أقرب واحد من أهل البلد للبطل (أقل من ١٫٦ م)
func near_town() -> String:
	var best := ""; var bd := 1.6
	for k in TOWN_TALK:
		if not npcs.has(k): continue
		var dd := absf(npcs[k].position.x - hero.position.x)
		if dd < bd: bd = dd; best = k
	return best

## حوار: الاثنين وجه لوجه (السامع قريب)، والكاميرا تجمعهم
func _converse(a: String, b: String) -> void:
	var xa: float = npcs[a].position.x
	var xb: float = hero.position.x if b == "hero" else npcs[b].position.x
	npc_stand[a] = 0.0 if xb > xa else 180.0
	if npc_sit.get(a, false): npc_stand[a] = -50.0 if xb > xa else -130.0   # القاعد يلتفت بنص جسمه
	if b == "hero":
		facing = signf(xa - xb) if xa != xb else facing
	else:
		npc_stand[b] = 0.0 if xa > xb else 180.0
	cam_focus = (xa + xb) * 0.5

## شغل الثلاثة وقت التحميل: عبدالله يمسح على رقبة ذلول، الشاب يربط الخطام على وجه الذلول الأولى بالصف، والشايب يشد الحزام
func _start_busy() -> void:
	busy_want["philby"] = ["pet", CAMEL_XS[1] + 1.25, BUSY_Z, 90.0]
	busy_want["young"] = ["halter", CAMEL_XS[0] + 2.2, -1.75, 180.0]   # خطام الذلول الأولى (قريبة، يوصلها بسرعة)
	strap_i = 0; strap_t = 6.0
	busy_want["old"] = ["strap", CAMEL_XS[0] - 0.15, BUSY_Z, 90.0]
	for k in busy_want: _busy_go(k)

func _busy_go(k: String) -> void:
	var bw: Array = busy_want[k]
	npc_stand.erase(k)
	npc_zgoal[k] = BUSY_Z
	_npc_go(k, bw[1])

func _update_busy(delta: float) -> void:
	for k in busy:
		var bp = busy[k]
		var on := false
		if k == "young" and phase in ["depart", "end"] and lead_state in ["pick", "lead"]:
			bp.mode = "pickup" if lead_state == "pick" else "lead"
			on = lead_state == "lead" or absf(angle_difference(npcs[k].rotation.y, deg_to_rad(npc_stand.get(k, 0.0)))) < 0.1
		elif busy_want.has(k) and npc_walk[k] == 0.0:
			var bw: Array = busy_want[k]
			npc_stand[k] = bw[3]
			npc_zgoal[k] = bw[2]
			var turned := absf(angle_difference(npcs[k].rotation.y, deg_to_rad(bw[3]))) < 0.08
			on = turned and absf(npcs[k].position.z - bw[2]) < 0.03
			if on: bp.mode = bw[0]
		bp.amount = move_toward(bp.amount, 1.0 if on else 0.0, delta * 2.0)
		var z: float = npcs[k].position.z
		npcs[k].position.z = move_toward(z, npc_zgoal[k], delta * (1.2 if phase == "depart" else 0.7))

## بعد التحميل: كلهم يمشون ورا البطل بالترتيب؛ يوقف يوقفون، يمشي يمشون
# الشايب وعبدالله قدّام، وبعدهم الشاب ماسك خطام أول ذلول، والذلول وراه بالصف
## التشكيلة مثل النسخة القديمة: البطل بالمسار القدّامي (z 0)، الذلول صف وحد ورا جنب الجدار (z -2.0) مربوطة خشم بذيل،
## الشاب قدّامها ماسك الخطام (z -1.25)، والشايب وعبدالله بالمسار الوسطاني (z -0.9) عشان ما أحد يدخل بأحد.
## الرقم = كم متر ورا البطل (سالب = قدّامه)
const FOLLOW := {"young": -1.9, "old": -1.0, "philby": 1.4, "camel3": 0.2, "camel2": 3.8, "camel1": 7.4, "camel0": 11.0}
const FOLLOW_Z := {"young": -1.25, "old": -0.9, "philby": -0.9}
func _follow(_delta: float) -> void:
	var hx: float = hero.position.x
	for k in FOLLOW_Z: npc_zgoal[k] = FOLLOW_Z[k]
	# الشاب يروح لراس أول ذلول، ينحني ويشيل طرف الخطام، وبعدين يقود
	if lead_state == "":
		lead_state = "go"; _npc_go("young", npcs["camel3"].position.x + 1.75, speed)
	elif lead_state == "go" and npc_walk["young"] == 0.0:
		lead_state = "pick"; lead_t = 1.5
		npc_stand["young"] = 130.0 if npc_dir["camel3"] > 0.0 else 50.0   # وجهه لراس الذلول
	elif lead_state == "pick":
		npc_zgoal["young"] = -1.45
		if absf(angle_difference(npcs["young"].rotation.y, deg_to_rad(npc_stand.get("young", 0.0)))) < 0.1:
			lead_t -= _delta
		if lead_t <= 0.0: lead_state = "lead"; npc_stand.erase("young")
	for k in FOLLOW:
		if k == "young" and lead_state != "lead": continue
		if k.begins_with("camel") and lead_state != "lead": continue
		var goal: float = hx - FOLLOW[k]
		# الذلول تمشي ورا الشاب اللي ماسك الخطام، مو ورا البطل: ما تسبقه
		if k.begins_with("camel"):
			var ahead: String = "young" if k == "camel3" else camels[camels.find(k) + 1]
			goal = minf(goal, npcs[ahead].position.x - (2.1 if k == "camel3" else 3.6))
		var x: float = npcs[k].position.x
		if npc_walk[k] > 0.0:
			if goal > x: npc_goal[k] = goal
			# بنفس سرعة البطل، ويسرع شوي لو تأخر عشان الصف ما يتقطع (حركة الرجول تتبع السرعة)
			var sp: float = speed * (1.3 if goal - x > 1.0 else 1.0)
			npc_walk[k] = sp
			(npcs[k].find_child("AnimationPlayer", true, false) as AnimationPlayer).speed_scale = sp / npc_speed[k]
		elif goal > x + 0.4:
			_npc_go(k, goal, speed)

var lead_state := ""      # go: يمشي لراس الذلول، pick: ينحني ويشيل طرف الحبل، lead: يقود
var lead_t := 0.0
var lead_segs := []
const LEAD_LEN := 2.6     # طول الخطام المرخي

func _camel_nose(ck: String) -> Vector3:
	var csk: Skeleton3D = npcs[ck].find_children("*", "Skeleton3D", true, false)[0]
	var hb := csk.find_bone("tripo__Head_3")
	if hb < 0: hb = csk.find_bone("tripo__Head_0")
	return csk.global_transform * csk.get_bone_global_pose(hb).origin + Vector3(0, -0.08, 0)

func _update_lead_rope() -> void:
	if lead_segs.is_empty():
		for i in 10:
			var lm := CylinderMesh.new(); lm.top_radius = 0.013; lm.bottom_radius = 0.013; lm.height = 1.0; lm.radial_segments = 4
			var mi := MeshInstance3D.new(); mi.mesh = lm; mi.material_override = _flat(Color(0.3, 0.24, 0.16)); add_child(mi)
			lead_segs.append(mi)
	var a := _camel_nose("camel3")
	var b: Vector3
	if lead_state == "lead" or (lead_state == "pick" and lead_t < 0.7):
		var ysk: Skeleton3D = npcs["young"].find_children("*", "Skeleton3D", true, false)[0]
		b = ysk.global_transform * ysk.get_bone_global_pose(ysk.find_bone("R_Hand")).origin
	else:
		b = Vector3(a.x + 0.7 * npc_dir["camel3"], 0.02, a.z + 0.25)   # طرفه طايح جنب رجول الذلول
	var d := a.distance_to(b)
	var sag := 0.5 * sqrt(maxf(0.0, LEAD_LEN * LEAD_LEN - d * d)) + 0.04
	var pts := []
	for i in 11:
		var t := i / 10.0
		var p := a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		p.y = maxf(p.y, 0.02)
		pts.append(p)
	for i in 10:
		var p0: Vector3 = pts[i]; var p1: Vector3 = pts[i + 1]
		var dd := p1 - p0
		var mi: MeshInstance3D = lead_segs[i]
		if dd.length() < 0.002: mi.visible = false; continue
		mi.visible = true
		mi.global_position = (p0 + p1) * 0.5
		(mi.mesh as CylinderMesh).height = dd.length() + 0.01
		mi.global_basis = Basis(Quaternion(Vector3.UP, dd.normalized()))

func _release(k: String) -> void:
	npc_stand.erase(k)
	cam_focus = null

func talk() -> void:
	var k := near_town()
	if k == "" or has_meta("talking"): return
	var lines: Array = TOWN_TALK[k]
	var i: int = talk_i.get(k, 0)
	talk_i[k] = (i + 1) % lines.size()
	# الوقفة الأصلية تنحفظ مرة وحدة؛ يرجع لها بس لما البطل يبعد (مو بين سطر وسطر ولا بين سالفة وسالفة)
	if not npc_back.has(k): npc_back[k] = npc_stand.get(k)
	_converse(k, "hero")
	cam_focus = null   # الكاميرا تبقى على البطل (هو واقف جنبه)
	npc_resit.erase(k)
	if npc_sit.get(k, false): npc_sitgoal[k] = 0.0   # يقوم من جلسته أول، وبعدين يلف
	var ready := func() -> bool:
		return npc_sitamt.get(k, 0.0) <= 0.0 and not npc_turning.get(k, false)
	_dialogue([{"who": NAME_HERO, "line": lines[i][0]},
		{"who": TOWN_NAMES[k], "line": lines[i][1], "wait": ready}],
		func(): pass)

func toggle_lantern() -> void:
	lantern_on = not lantern_on
	_play_rand("lantern_clink_", 4, -12.0, -8.0)
	if lantern_on and phase == "dark":
		_set_phase("walk_lit")

func _hud_buttons() -> void:
	if hud == null or hud.has_meta("ch1"): return
	hud.set_meta("ch1", true)
	hud._btn("lamp", "الفانوس", 54, toggle_lantern)
	hud._btn("talk", "تحدّث", 66, talk)
	hud.layout()
	hud._b["talk"].visible = false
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
		"greet":
			pass
		"load":
			_hint("احمل القِرب وأكياس التمر والخروج للذلول، واحد واحد", 6.0)
		"line":
			hud._b["act"].visible = false
			_hint("", 0.01)
			# الكلام يصير عند البطل (جنب آخر ذلول حمّلها)، مو بمكان ثاني: الشايب وعبدالله يمشون له
			# خلّص التحميل: يوقفون الشغل، والشايب يقول كلمته من مكانه
			busy_want.clear()
			for bk in busy: npc_stand.erase(bk); npc_zgoal[bk] = BUSY_Z
		"depart":
			cam_focus = null
			create_tween().tween_property(sub, "modulate:a", 0.0, 0.4)
			pass   # يمشون ورا البطل (شوف _follow)
			_hint("الحق القافلة")
		"end":
			hud._b["act"].visible = false
			var tw := create_tween()
			card_lbl.text = "نهاية الفصل الأول"
			card.modulate.a = 0.0; card.visible = true
			tw.tween_property(card, "modulate:a", 1.0, 2.0)
			tw.tween_interval(3.5)
			tw.tween_callback(func(): if not OS.get_cmdline_args().has("--write-movie"): get_tree().change_scene_to_file("res://main.tscn"))

## الأرض والضباب الأرضي من المشهد الأساسي قصيرة (١٦٠ م): نمدها لطول الفصل
func _stretch_ground() -> void:
	for c in get_children():
		if not (c is MeshInstance3D): continue
		var m: Mesh = (c as MeshInstance3D).mesh
		if m is PlaneMesh and (m as PlaneMesh).size.x >= 160.0:
			var r := 340.0 / (m as PlaneMesh).size.x
			(m as PlaneMesh).size.x = 340.0; c.position.x = 125.0
			var mat = (c as MeshInstance3D).material_override
			if mat is StandardMaterial3D: (mat as StandardMaterial3D).uv1_scale.x *= r
		elif m is QuadMesh and (m as QuadMesh).size.x >= 160.0:
			(m as QuadMesh).size.x = 340.0; c.position.x = 125.0

func _ready() -> void:
	super._ready()
	controlled = not OS.get_cmdline_user_args().has("--preview")
	for c in get_children():
		if c is WorldEnvironment: env = (c as WorldEnvironment).environment
		if c is DirectionalLight3D and moon_light == null: moon_light = c
	_stretch_ground()
	# قبل الفجر: فيلبي طلع من الهفوف في ضباب ثقيل (٧ يناير ١٩٣٢)
	env.fog_density = 0.035
	env.fog_light_color = Color(0.17, 0.19, 0.24)
	moon_light.rotation_degrees = Vector3(-58, -22, 0)
	# فجر ٧ يناير ١٩٣٢ بالهفوف: آخر يوم بالشهر القمري (المحاق ٨ يناير ٢:٢٨ الصبح بتوقيت الحسا)، الإضاءة ~١٪،
	# والقمر تحت الأفق (يطلع ٦:٠١ قبل الشمس بنص ساعة). فما فيه قمر بالسما؛ الضو الأزرق الخفيف هذا ضو النجوم.
	# بطلب محمد: الهلال بالسما مثل ما كان فعلًا (١٫٢٪، الطرف المضيء تحت يسار، ضو الأرض خفيف)، والضو يظل ضو نجوم
	var mt: Texture2D = tex("res://art/moon_crescent.png")
	moon_spr.texture = mt; moon_spr.material_override = _nofog(mt, Color(1, 1, 1, 1))
	moon_spr.visible = true; moon_glow.visible = false
	moon_light.light_energy = 0.45
	moon_light.light_color = Color(0.52, 0.62, 1.0)
	moon_light.shadow_bias = 0.08; moon_light.shadow_normal_bias = 2.5
	cam.rotation_degrees.x = 1.0
	hero.position.x = 0.5
	cam.position.x = hero.position.x + 0.9
	hero_head = Node3D.new(); add_child(hero_head)
	lantern_raise = 0.0   # يبدأ الفصل والفانوس مطفي
	# القافلة: أربع ذلول مربوطة قطار، وجهها شرق
	for i in camels.size():
		_npc(camels[i], "res://npc/camel.glb", randf_range(2.6, 2.8), CAMEL_XS[i], -2.0, 1.0)   # ورا خط البطل عشان ما يمشي داخلها
		camel_load[camels[i]] = 0
	_camel_rest_pose()
	for i in camels.size() - 1:
		var cm := CylinderMesh.new(); cm.top_radius = 0.015; cm.bottom_radius = 0.015; cm.height = 1.0; cm.radial_segments = 4
		var rp := MeshInstance3D.new(); rp.mesh = cm; rp.material_override = _flat(Color(0.3, 0.24, 0.16)); add_child(rp)
		ropes.append(rp)
	# مسارات المشي قدّام صف الذلول (z -1.5، عرض الذلول ~٠٫٨ م) عشان ما أحد يدخل في جسمها
	# الثلاثة ينتظرون جنب أول ذلول، قدّام صفها
	_npc("philby", "res://npc/philby.glb", 1.76, GROUP_X + 1.2, BUSY_Z, -1.0)
	_npc("old", "res://npc/old_guide.glb", 1.70, GROUP_X, BUSY_Z + 0.25, -1.0)
	_npc("young", "res://npc/young_guide.glb", 1.74, GROUP_X + 2.3, BUSY_Z - 0.1, -1.0)
	npc_stand["old"] = 200.0; npc_stand["young"] = 150.0; npc_stand["philby"] = 180.0
	for bk in ["old", "young", "philby"]:
		var bsk: Skeleton3D = npcs[bk].find_children("*", "Skeleton3D", true, false)[0]
		var bp = BusyPose.new(); bsk.add_child(bp); busy[bk] = bp
		npc_zgoal[bk] = npcs[bk].position.z
	# أهل البلد قبل الفجر: اثنين يتدفّون على النار، وواحد رايح للمسجد، واثنين عند نار ثانية، وحارس عند البوابة
	var town := [["t_a", "town_elder", 12.9, -2.4, -40.0, true], ["t_b", "town_man", 15.1, -2.4, -140.0, true],
		["t_c", "town_elder", MOSQUE_X - 3.8, -1.5, -70.0, false],
		["t_d", "town_man", 99.0, -2.0, -45.0, true], ["t_e", "town_elder", 101.3, -2.0, -125.0, false],
		["t_f", "town_man", GATE_X - 3.6, -1.1, -90.0, false]]
	for d in town:
		npc_sit[d[0]] = d[5]
		npc_stand[d[0]] = d[4]
		_npc(d[0], "res://npc/%s.glb" % ("old_guide" if d[1] == "town_elder" else "young_guide"), randf_range(1.66, 1.74), d[2], d[3], 1.0)
		if d[5]:   # دكّة طين يقعد عليها (مثل دكاك البيوت الحساوية)
			var bn := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.9, 0.42, 0.7); bn.mesh = bm
			bn.material_override = _mud(MUD_DARK); bn.position = Vector3(d[2], 0.21, d[3] - 0.12); add_child(bn)
	_merge_static()
	for f in FIRES: _fire(f[0], f[1])   # بعد الدمج: النار تتحرك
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
	if phase == "intro" or has_meta("talking"): move_dir = 0.0   # ما يتحرك لين تخلص المحادثة
	# نسى الحمول: يلف ويرجع خطوتين لحاله، وبعدين يقول سطره
	if has_meta("back_to"):
		if hero.position.x > float(get_meta("back_to")): move_dir = -1.0
		else:
			remove_meta("back_to"); move_dir = 0.0
			_dialogue([{"who": NAME_HERO, "line": LINE_FORGOT}])
	limit_x = 1000.0
	if phase in ["intro", "walk", "dark"] and not lantern_on: limit_x = SABATS[0][0] + 1.2
	elif phase in ["walk2", "greet", "load", "line"]: limit_x = HEAD_X + 2.0
	if hero.position.x >= limit_x and move_dir > 0.0: move_dir = 0.0
	# القافلة تمشي سوا: البطل ما يسبق الذلول بأكثر من كم خطوة (يوقف لين يلحقونه)
	if phase == "depart" and move_dir > 0.0 and hero.position.x - npcs["camel3"].position.x > 2.5: move_dir = 0.0
	if hero.position.x <= 0.3 and move_dir < 0.0: move_dir = 0.0

## صوت البلد بالليل: بدون ريح (ترجع برا البوابة بس)، صراصير ليل، نباح كلاب البلد بعيد،
## وعوي ذيب خفيف وبعيد ومتقطع (تسجيلات حقيقية CC0: felix.blume 705299 للكلاب، betchkal 500646 للذيب)
var wolf_t := randf_range(28.0, 45.0)
var wolf: AudioStreamPlayer
var dog_t := randf_range(7.0, 12.0)
var dog: AudioStreamPlayer
func _town_sound(delta: float) -> void:
	var out := clampf((hero.position.x - GATE_X) / 12.0, 0.0, 1.0)
	if amb: amb.volume_db = lerpf(-80.0, -14.0, out)
	if out <= 0.0:
		wind_vec = Vector3.ZERO
		gust_t = maxf(gust_t, 3.0)
	cricket_t = minf(cricket_t, 3.5)   # الصراصير أكثف داخل البلد
	wolf_t -= delta
	if wolf_t <= 0.0:
		wolf_t = randf_range(70.0, 120.0)   # متقطع: مرة كل دقيقة لدقيقتين
		if wolf == null:
			wolf = AudioStreamPlayer.new(); add_child(wolf)
		wolf.stream = load("res://audio/wolf_howl_%d.wav" % (randi() % 2))
		wolf.volume_db = randf_range(-22.0, -18.0)
		wolf.pitch_scale = randf_range(0.95, 1.03)
		wolf.play()
	# كلاب البلد تنبح بعيد بين حين وحين، وتخف برا البوابة
	dog_t -= delta
	if dog_t <= 0.0:
		dog_t = randf_range(30.0, 55.0)
		if dog == null:
			dog = AudioStreamPlayer.new(); add_child(dog)
		dog.stream = load("res://audio/dog_bark_%d.wav" % (randi() % 3))
		dog.volume_db = randf_range(-19.0, -15.0) - out * 10.0
		dog.pitch_scale = randf_range(0.96, 1.04)
		dog.play()

func _sabat_dark(hx: float) -> float:
	var v := 0.0
	for sb in SABATS:
		v = maxf(v, clampf(minf(hx - (sb[0] - 1.0), (sb[1] + 1.0) - hx), 0.0, 1.5) / 1.5)
	return v

func _process(delta: float) -> void:
	super._process(delta)
	phase_t += delta
	_town_sound(delta)
	_update_dialogue(delta)
	_update_busy(delta)
	# الهلال: مثبّت بزاوية السما فوق يسار الشاشة، ورا كل شي (بعيد ٥٠ م)
	if moon_spr.visible:
		var vs := get_viewport().get_visible_rect().size
		moon_spr.global_position = cam.project_position(Vector2(vs.x * 0.2, vs.y * 0.08), 50.0)
		moon_spr.pixel_size = 0.016
	lantern_raise = move_toward(lantern_raise, 1.0 if lantern_on else 0.0, delta * 1.6)
	# يظل واقف وجهه للبطل لين تخلص السالفة كلها ويبعد البطل، وبعدين يلف لمكانه ويقعد
	for k in npc_back.keys():
		if has_meta("talking") or absf(npcs[k].position.x - hero.position.x) < 2.4: continue
		if npc_back[k] != null: npc_stand[k] = npc_back[k]
		else: npc_stand.erase(k)
		if npc_sit.get(k, false): npc_resit[k] = true
		npc_back.erase(k)
	if hero_head: hero_head.global_position = hero.global_position + Vector3(0, 1.55, 0)
	# الشخصيات والذلول كلها تتحدث بلقطات ثابتة (StepAnim) مثل البطل
	var sdt := StepAnim.of(self).step_dt
	if sdt > 0.0: _update_npcs(sdt)
	_update_carried()
	var hx := hero.position.x
	# الظلام تحت السوابيط: ضو القمر ما يوصل
	var inside := _sabat_dark(hx)
	# بعد النخل: الضباب يثقل والسما تفتح شوي قبل الفجر
	var out := clampf((hx - GROVE0) / (END_X - GROVE0), 0.0, 1.0)
	if moon_light: moon_light.light_energy = lerpf(0.47 - out * 0.15, 0.05, inside)
	env.ambient_light_energy = lerpf(0.14 + out * 0.1, 0.03, inside)
	env.fog_density = lerpf(0.035, 0.07, out)
	env.fog_light_color = Color(0.17, 0.19, 0.24).lerp(Color(0.32, 0.34, 0.38), out)
	cam.position.y = lerpf(cam.position.y, CAM_Y, 1.0 - exp(-delta * 3.0)) if t > 0.2 else CAM_Y
	cam.position.z = CAM_Z
	# النار ترجف
	for f in fires:
		var ph: float = t * 7.0 + f[2]
		(f[0] as OmniLight3D).light_energy = 1.5 + sin(ph) * 0.18 + sin(ph * 2.7) * 0.12
		(f[1] as Node3D).scale = Vector3(1.0, 1.0 + sin(ph * 1.9) * 0.12 + sin(ph * 4.3) * 0.06, 1.0)
	if not lantern_on:
		lan_light.light_energy = 0.0; hero_light.light_energy = 0.0
		halo.visible = false; lan_flame.visible = false
		# مطفي تمامًا: زجاجة معتمة بدون أي توهج برتقالي
		var gmo := lan_globe.material_override as StandardMaterial3D
		gmo.emission_enabled = false
		gmo.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		gmo.albedo_color = Color(0.13, 0.13, 0.13, 0.85)   # زجاج مدخّن: ما يبان الفتيل النحاسي ولا أي لون أصفر
		for c in lantern.get_children():
			if c is Sprite3D: c.visible = false
		if hiss: hiss.volume_db = -80.0
	else:
		halo.visible = true; lan_flame.visible = true
		var gmn := lan_globe.material_override as StandardMaterial3D
		gmn.emission_enabled = true
		gmn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		gmn.albedo_color = Color(0.9, 0.55, 0.25, 0.3)
		for c in lantern.get_children():
			if c is Sprite3D: c.visible = true
	if not controlled: return
	if hud and hud._b.has("talk"):
		hud._b["talk"].visible = near_town() != "" and phase != "intro" and not has_meta("talking")
	match phase:
		"walk":
			if hx > SABATS[0][0] - 0.6 and not lantern_on: _set_phase("dark")
		"walk2":
			if hx > SQUARE0 - 1.0: _set_phase("greet")
		"greet":
			# اللقاء الأول: الدليلين يمشون مع البطل لعبدالله، والشايب يسلّم، وعبدالله يرد
			# أول ما يقرب البطل يبدأ الترحيب لحاله
			if not has_meta("greeted") and hx > GROUP_X - 3.6:
				set_meta("greeted", phase_t)
				for bk in busy: npc_stand[bk] = 180.0
				cam_focus = (hx + GROUP_X + 1.0) * 0.5
				var who := {"hero": NAME_HERO, "old": NAME_OLD, "philby": NAME_PHILBY, "young": NAME_YOUNG}
				var ents := []
				for e in WELCOME: ents.append({"who": who[e[0]], "line": e[1]})
				_dialogue(ents, func():
					cam_focus = null
					_start_busy()
					_set_phase("load"))
		"load":
			var b = hud._b["act"]
			var lbl: Label = b.get_child(0)
			if near_camel() != "": b.visible = true; lbl.text = "حمّل"
			elif near_item() != null: b.visible = true; lbl.text = "احمل"
			else: b.visible = false
			if hx > LOAD_LIMIT and not has_meta("back_to") and not has_meta("talking"):
				set_meta("back_to", hx - 1.4)
			# الشايب يمر على الذلول وحدة وحدة يشد الحزام
			if npc_walk["old"] == 0.0 and busy_want.has("old"):
				strap_t -= delta
				if strap_t <= 0.0:
					strap_t = randf_range(5.0, 7.0)
					strap_i = (strap_i + 1) % camels.size()
					busy_want["old"] = ["strap", CAMEL_XS[strap_i] - 0.15, BUSY_Z, 90.0]
					_busy_go("old")
		"line":
			if not has_meta("said") and phase_t > 0.8:
				set_meta("said", true)
				_dialogue([{"who": NAME_OLD, "line": LINE_OLD}], func(): _set_phase("depart"))
		"depart":
			_follow(delta)
			if hx > END_X: _set_phase("end")
	# الذلول ترغي بين حين وحين (تسجيل حقيقي)
	camel_t -= delta
	if camel_t <= 0.0:
		camel_t = randf_range(14.0, 26.0)
		var ck: String = camels[randi() % camels.size()]
		if absf(npcs[ck].position.x - hx) < 14.0:
			_sfx_once("camel_%d" % (randi() % 2), -14.0)
