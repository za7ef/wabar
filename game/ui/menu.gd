extends Control
## القائمة الرئيسية: ابدأ، حول اللعبة (الإصدار، المطوّر، السياسات، الشكر)، وتنبيه التحديث.

const REPO := "za7ef/wabar"
const Texts := preload("res://ui/texts.gd")
var font: Font = preload("res://fonts/NotoNaskhArabic.ttf")
var page: Control
var http: HTTPRequest
var check_label: Label

func _ready() -> void:
	layout_direction = Control.LAYOUT_DIRECTION_RTL
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := TextureRect.new(); bg.texture = load("res://art/mid.jpg")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED; bg.modulate = Color(0.75, 0.75, 0.8)
	add_child(bg)
	_main_page()
	http = HTTPRequest.new(); add_child(http)
	http.request_completed.connect(_on_releases)
	_check_update(false)

static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0"))

static func build() -> int:
	return int(str(ProjectSettings.get_setting("application/config/build", "0")))

func _label(text: String, size: int, col := Color(0.9, 0.86, 0.78)) -> Label:
	var l := Label.new(); l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT  # في اتجاه RTL يعني اليمين
	return l

func _button(text: String, cb: Callable, size := 30) -> Button:
	var b := Button.new(); b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(320, 64)
	b.pressed.connect(cb)
	return b

func _clear() -> void:
	if page: page.queue_free()

func _main_page() -> void:
	_clear()
	var cc := CenterContainer.new(); page = cc; cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new(); cc.add_child(v)
	v.add_theme_constant_override("separation", 16)
	var t := _label("وبار", 96); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := _label("نسخة تجريبية", 22, Color(0.7, 0.66, 0.6)); st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	v.add_child(_button("ابدأ", func(): get_tree().change_scene_to_file("res://scenes/chapter1.tscn")))
	v.add_child(_button("حول اللعبة", _about_page))
	add_child(cc)

func _scroll_page(title: String) -> VBoxContainer:
	_clear()
	var cc := CenterContainer.new(); page = cc; cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new(); cc.add_child(panel)
	panel.custom_minimum_size = Vector2(1000, 640)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.04, 0.04, 0.05, 0.92); sb.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", sb)
	var outer := VBoxContainer.new(); panel.add_child(outer)
	var top := HBoxContainer.new(); outer.add_child(top)
	var tl := _label(title, 34); tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(tl)
	top.add_child(_button("رجوع", _main_page, 24))
	var sc := ScrollContainer.new(); sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 12)
	sc.add_child(v)
	add_child(cc)
	return v

func _about_page() -> void:
	var v := _scroll_page("حول اللعبة")
	v.add_child(_label("لعبة رعب ونجاة جانبية، تبدأ من رحلة البحث عن وبار سنة ١٩٣٢.", 24))
	v.add_child(_label("الإصدار", 28))
	v.add_child(_label("رقم الإصدار: %s" % version(), 22))
	v.add_child(_label("رقم البناء: %d" % build(), 22))
	var h := HBoxContainer.new(); v.add_child(h)
	h.add_child(_button("تحقق من وجود تحديث", func(): check_label.text = "جاري التحقق…"; _check_update(true), 22))
	check_label = _label("", 20, Color(0.7, 0.66, 0.6)); h.add_child(check_label)
	v.add_child(_label("المطوّر", 28))
	v.add_child(_button("GitHub: za7ef", func(): OS.shell_open("https://github.com/za7ef"), 22))
	v.add_child(_label("السياسات", 28))
	var hp := HBoxContainer.new(); v.add_child(hp)
	hp.add_child(_button("سياسة الاستخدام", func(): _policy_page("سياسة الاستخدام", Texts.TERMS), 22))
	hp.add_child(_button("سياسة الخصوصية", func(): _policy_page("سياسة الخصوصية", Texts.PRIVACY), 22))
	v.add_child(_label("الشكر والتراخيص", 28))
	for c in Texts.CREDITS:
		v.add_child(_label(c[0], 22, Color(0.95, 0.8, 0.55)))
		v.add_child(_label(c[1], 20))
	v.add_child(_label("Copyright © 2026 za7ef. اللعبة مفتوحة المصدر ومرخّصة بـ GPL-3.0.", 18, Color(0.7, 0.66, 0.6)))

func _policy_page(title: String, secs: Array) -> void:
	var v := _scroll_page(title)
	v.add_child(_label(Texts.UPDATED, 18, Color(0.7, 0.66, 0.6)))
	for s in secs:
		v.add_child(_label(s[0], 26, Color(0.95, 0.8, 0.55)))
		v.add_child(_label(s[1], 21))
	v.add_child(_button("حول اللعبة", _about_page, 22))

# ---------- التحديث ----------
var _manual := false

func _check_update(manual: bool) -> void:
	_manual = manual
	if http.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED: http.cancel_request()
	http.request("https://api.github.com/repos/%s/releases?per_page=20" % REPO, ["Accept: application/vnd.github+json", "User-Agent: Wabar"])

static func parse_tag(tag: String) -> Array:
	# v0.2-b5 ← ["0.2", 5]
	if not tag.begins_with("v") or tag.rfind("-b") < 0: return []
	var i := tag.rfind("-b")
	var b := tag.substr(i + 2)
	if not b.is_valid_int(): return []
	return [tag.substr(1, i - 1), int(b)]

static func newer(a: Array, ver: String, bld: int) -> bool:
	var x: PackedStringArray = str(a[0]).split("."); var y: PackedStringArray = ver.split(".")
	for k in maxi(x.size(), y.size()):
		var p := int(x[k]) if k < x.size() else 0; var q := int(y[k]) if k < y.size() else 0
		if p != q: return p > q
	return int(a[1]) > bld

func _on_releases(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	if result != OK or code != 200:
		if _manual and check_label: check_label.text = "تعذّر التحقق"
		return
	var arr = JSON.parse_string(body.get_string_from_utf8())
	if typeof(arr) != TYPE_ARRAY: return
	var best = null
	for r in arr:
		if r.get("draft", false): continue
		var p := parse_tag(str(r.get("tag_name", "")))
		if p.is_empty(): continue
		if best == null or newer(p, best["v"], best["b"]):
			best = {"v": p[0], "b": p[1], "tag": r["tag_name"], "notes": str(r.get("body", "")), "url": str(r.get("html_url", ""))}
	if best == null or not newer([best["v"], best["b"]], version(), build()):
		if _manual and check_label: check_label.text = "هذا آخر إصدار"
		return
	var cfg := ConfigFile.new(); cfg.load("user://settings.cfg")
	if not _manual and cfg.get_value("update", "skipped", "") == best["tag"]: return
	_show_update(best)

func _show_update(r: Dictionary) -> void:
	var dim := ColorRect.new(); dim.color = Color(0, 0, 0, 0.6); dim.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_preset(Control.PRESET_FULL_RECT); dim.add_child(cc)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(600, 500)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.08, 0.07, 0.07); sb.set_corner_radius_all(16); sb.set_content_margin_all(24)
	p.add_theme_stylebox_override("panel", sb); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	v.add_child(_label("تحديث جديد متوفر", 32))
	v.add_child(_label("الإصدار %s (بناء %d)" % [r["v"], r["b"]], 20, Color(0.7, 0.66, 0.6)))
	v.add_child(_label("ما الجديد", 26, Color(0.95, 0.8, 0.55)))
	var sc := ScrollContainer.new(); sc.custom_minimum_size = Vector2(0, 220); v.add_child(sc)
	var n := _label(r["notes"] if r["notes"].strip_edges() != "" else "ما فيه ملاحظات لهالإصدار.", 20)
	n.custom_minimum_size = Vector2(540, 0); sc.add_child(n)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	var later := _button("لاحقًا", func():
		var cfg := ConfigFile.new(); cfg.load("user://settings.cfg"); cfg.set_value("update", "skipped", r["tag"]); cfg.save("user://settings.cfg")
		dim.queue_free(), 24)
	var upd := _button("تحديث", func(): OS.shell_open(r["url"]); dim.queue_free(), 24)
	upd.custom_minimum_size = Vector2(260, 56); later.custom_minimum_size = Vector2(260, 56)
	h.add_child(upd); h.add_child(later)
