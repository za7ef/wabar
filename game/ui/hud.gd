extends CanvasLayer
## أزرار اللمس: يسار/يمين تحت يسار الشاشة (لعبة نجاة: ما فيه أزرار سلاح).
## المواضع تُحسب من حجم الشاشة الفعلي ومن المنطقة الآمنة (الجزيرة الديناميكية وشريط الرجوع للرئيسية).

var world: Node
var touch_dir := 0.0
var _b := {}
## للاختبار على الكمبيوتر: هوامش آمنة مصطنعة بوحدات الشاشة (يسار، فوق، يمين، تحت)
var debug_insets := Vector4.ZERO

func _circle(r: int, fill: Color, ring_a: float, arrow := 0) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var p := Vector2(x - r + 0.5, y - r + 0.5)
			var d := p.length()
			var a := clampf(r - d, 0.0, 1.0)
			var ring := clampf(1.0 - absf(d - (r - 3.0)) / 1.8, 0.0, 1.0)
			var c := Color(fill.r, fill.g, fill.b, fill.a * a).lerp(Color(0.95, 0.9, 0.8, ring_a * a), ring)
			if arrow != 0:
				# مثلث مرسوم (خط الواجهة العربي ما فيه رموز الأسهم)
				var q := Vector2(p.x * arrow, p.y) / r
				var tri := clampf((0.42 - q.x) * 0.5 - absf(q.y) * 1.0 + 0.0, -1.0, 1.0)
				var inside := q.x > -0.28 and q.x < 0.42 and absf(q.y) < (0.42 - q.x) * 0.75
				if inside: c = Color(0.95, 0.9, 0.8, 0.9 * a)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func _btn(key: String, text: String, r: int, cb: Callable, release_cb := Callable(), arrow := 0) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = _circle(r, Color(0.06, 0.05, 0.05, 0.55), 0.8, arrow)
	b.texture_pressed = _circle(r, Color(0.45, 0.3, 0.12, 0.75), 0.95, arrow)
	b.pressed.connect(cb)
	if release_cb.is_valid(): b.released.connect(release_cb)
	add_child(b)
	if text != "":
		var l := Label.new()
		l.text = text
		l.size = Vector2(r * 2, r * 2)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 22 if r < 60 else 28)
		l.add_theme_color_override("font_color", Color(0.95, 0.91, 0.84))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 4)
		b.add_child(l)
	_b[key] = b

func safe_rect() -> Rect2:
	## المنطقة الآمنة بإحداثيات الواجهة (بعد التمدد)
	var vs := get_viewport().get_visible_rect().size
	var ins := debug_insets
	if ins == Vector4.ZERO and OS.has_feature("mobile"):
		var win := Vector2(DisplayServer.window_get_size())
		var sa := Rect2(DisplayServer.get_display_safe_area())
		if win.x > 0 and sa.size.x > 0:
			var k := vs.x / win.x
			ins = Vector4(sa.position.x * k, sa.position.y * k, (win.x - sa.end.x) * k, (win.y - sa.end.y) * k)
	return Rect2(ins.x, ins.y, vs.x - ins.x - ins.z, vs.y - ins.y - ins.w)

func _ready() -> void:
	_btn("left", "", 64, func(): touch_dir = -1.0, func(): if touch_dir < 0.0: touch_dir = 0.0, -1)
	_btn("right", "", 64, func(): touch_dir = 1.0, func(): if touch_dir > 0.0: touch_dir = 0.0, 1)
	_btn("menu", "☰", 30, func(): get_tree().change_scene_to_file("res://main.tscn"))
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var s := safe_rect()
	var L := s.position.x + 24.0; var T := s.position.y + 18.0
	var B := s.end.y - 18.0
	_b["left"].position = Vector2(L, B - 128)
	_b["right"].position = Vector2(L + 150, B - 128)
	# ☰ بعيد عن الجزيرة الديناميكية (اللي تكون بجنب الشاشة بالعرضي)
	_b["menu"].position = Vector2(L, T)
	# أزرار الفصول (الفانوس والتحميل) تحت يمين الشاشة، إذا أضافها المشهد
	var R := s.end.x - 24.0
	if _b.has("act"): _b["act"].position = Vector2(R - 120, B - 120)
	if _b.has("lamp"): _b["lamp"].position = Vector2(R - 120 - 150, B - 108)
	if _b.has("talk"): _b["talk"].position = Vector2(R - 132, B - 132)   # مكان «احمل» (ما يجتمعون)
