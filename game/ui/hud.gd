extends CanvasLayer
## أزرار اللمس: يسار/يمين تحت يسار الشاشة، والسلاح تحت يمينها.
## TouchScreenButton يدعم أكثر من إصبع بنفس الوقت (تمشي وتصوّب مع بعض).

var world: Node
var touch_dir := 0.0
var _left: TouchScreenButton
var _right: TouchScreenButton
var _status: Label
var _aim_lbl: Label

func _circle(r: int, fill: Color) -> ImageTexture:
	var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
	for y in r * 2:
		for x in r * 2:
			var d := Vector2(x - r + 0.5, y - r + 0.5).length()
			var a := clampf(r - d, 0.0, 1.0)
			var ring := clampf(1.0 - absf(d - (r - 3.0)) / 1.5, 0.0, 1.0)
			img.set_pixel(x, y, Color(fill.r, fill.g, fill.b, fill.a * a).lerp(Color(0.9, 0.85, 0.75, 0.55 * a), ring))
	return ImageTexture.create_from_image(img)

func _btn(text: String, pos: Vector2, r: int, cb: Callable, release_cb := Callable()) -> TouchScreenButton:
	var b := TouchScreenButton.new()
	b.texture_normal = _circle(r, Color(0.05, 0.05, 0.06, 0.45))
	b.texture_pressed = _circle(r, Color(0.35, 0.25, 0.12, 0.6))
	b.position = pos
	b.pressed.connect(cb)
	if release_cb.is_valid(): b.released.connect(release_cb)
	add_child(b)
	var l := Label.new()
	l.text = text
	l.size = Vector2(r * 2, r * 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 22 if r < 60 else 28)
	l.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	b.add_child(l)
	return b

func _ready() -> void:
	var vs := Vector2(1280, 720)
	# الحركة
	_left = _btn("◀", Vector2(40, vs.y - 170), 62, func(): touch_dir = -1.0, func(): if touch_dir < 0.0: touch_dir = 0.0)
	_right = _btn("▶", Vector2(190, vs.y - 170), 62, func(): touch_dir = 1.0, func(): if touch_dir > 0.0: touch_dir = 0.0)
	# السلاح
	_btn("صوّب", Vector2(vs.x - 330, vs.y - 150), 52, func(): world.toggle_aim())
	_btn("ارمِ", Vector2(vs.x - 190, vs.y - 230), 62, func(): world.fire())
	_btn("خنجر", Vector2(vs.x - 190, vs.y - 100), 46, func(): world.stab())
	_btn("لقّم", Vector2(vs.x - 330, vs.y - 270), 40, func(): world.reload())
	# القائمة
	_btn("☰", Vector2(28, 24), 30, func(): get_tree().change_scene_to_file("res://main.tscn"))
	_status = Label.new()
	_status.position = Vector2(vs.x - 260, 28)
	_status.size = Vector2(230, 40)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.add_theme_font_size_override("font_size", 24)
	_status.add_theme_color_override("font_color", Color(0.85, 0.8, 0.7))
	add_child(_status)

func update_status(ammo: int, state: String) -> void:
	var s := "الرصاص: %d / ٥" % ammo
	s = s.replace("0", "٠").replace("1", "١").replace("2", "٢").replace("3", "٣").replace("4", "٤").replace("5", "٥")
	if state == "reload": s = "يلقّم…"
	_status.text = s
