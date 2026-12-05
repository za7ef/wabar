extends SceneTree
## مقطع قصير للتحميل بس: الكاميرا ثابتة على الثلاثة وهم يشتغلون، والبطل يحمّل.
var n := 0
var w
var t0 := -1
var wait := 0
func _initialize():
	w = load("res://scenes/chapter1.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	if w.hud == null: return false
	if n == 3: w.lantern_on = true
	if w.phase == "walk" and w.hero.position.x < 100.0: w.phase = "walk2"; w.hero.position.x = 133.0; w.cam.position.x = 134.0
	var dir := 0.0
	if w.phase in ["walk2", "greet"] and not w.has_meta("greeted"): dir = 1.0
	if w.phase == "load":
		if t0 < 0: t0 = n
		w.cam_focus = 144.6
		if w.loaded < 5:
			var tx := 0.0
			if w.carried != null:
				var bd := 1e9
				for ck in w.camels:
					if w.camel_load[ck] < w.LOAD_SLOTS.size():
						var dd := absf(w.npcs[ck].position.x - w.hero.position.x)
						if dd < bd: bd = dd; tx = w.npcs[ck].position.x - 1.0
			else:
				var best = null
				var bd2 := 1e9
				for it in w.items:
					if it["state"] == "ground" and absf(it["node"].position.x - 140.0) < bd2:
						bd2 = absf(it["node"].position.x - 140.0); best = it
				# الأحمال قريبة من الكاميرا: نحط الكومة جنب الذلول عشان المقطع يظل على الثلاثة
				best["node"].position.x = 139.6
				tx = best["node"].position.x
			if absf(tx - w.hero.position.x) > 0.35: dir = signf(tx - w.hero.position.x)
			else:
				wait += 1
				if wait > 12: wait = 0; w.act()
		elif n > t0 + 24 * 50:
			for it in w.items:
				if it["state"] == "ground":
					for ck in w.camels:
						if w.camel_load[ck] < w.LOAD_SLOTS.size(): w._load_on_camel(it, ck); break
	if w.phase == "depart" or w.phase == "line": dir = 1.0 if w.phase == "depart" else 0.0
	if w.phase == "depart" and n > t0 + 24 * 72: quit()
	w.hud.touch_dir = dir
	return false
