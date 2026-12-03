extends SceneTree
## فحص شبيه بالجهاز: دقة آيفون 16 برو بالعرضي (2556×1179) مع هوامش المنطقة الآمنة،
## ويمر على المشي والتصويب والرمي والتلقيم والالتفاف، ويسجّل أخطاء السكربتات وانزلاق القدم.
var n := 0
var w
var planted := {}
var slide_max := 0.0
func _initialize():
	w = load("res://scenes/walk3d.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	if w.hud and w.hud.debug_insets == Vector4.ZERO:
		# آيفون 16 برو بالعرضي: ٦٢ نقطة يمين ويسار، ٢١ تحت (بوحدات الواجهة ٧٢٠ بكسل ارتفاع)
		var k := 720.0 / 393.0
		w.hud.debug_insets = Vector4(62 * k, 0, 62 * k, 21 * k); w.hud.layout()
	if w.hud:
		if n == 5: w.hud.touch_dir = 1.0
		if n == 95: w.hud.touch_dir = 0.0
		if n == 100: w.toggle_aim()
		if n == 115: w.fire()
		if n == 160: w.fire()
		if n == 200: w.reload()
		if n == 330: w.toggle_aim()
		if n == 345: w.hud.touch_dir = -1.0
		if n == 420: w.hud.touch_dir = 0.0
	# انزلاق القدم: وقت ما القدم على الأرض لازم تبقى بمكانها
	if w.skel and w.move_dir != 0.0 and absf(w.yaw) > 69.0:
		for fb in ["LeftFoot", "RightFoot"]:
			var fp: Vector3 = w.skel.global_transform * w.skel.get_bone_global_pose(w.skel.find_bone(fb)).origin
			if w.foot_down.get(fb, false):
				if not planted.has(fb): planted[fb] = fp.x
				slide_max = maxf(slide_max, absf(fp.x - planted[fb]))
			else:
				planted.erase(fb)
	if n == 439: print("SLIDE_MAX_M ", slide_max, " STEPS ", w.step_count, " STEP_TIMES ", w.step_times)
	return false
