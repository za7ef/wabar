extends SceneTree
## لاعب آلي للفصل الأول: يمشي، يشعل الفانوس في الساباط، يحمّل الأحمال، ويلحق القافلة.
## بدون --full: نسخة المقطع (يقص المشي الطويل ويحمّل حملين قدّام الكاميرا والباقي مقصوص).
## مع --full: يلعب الفصل كامل ويطبع الوقت وأي خلل.
var n := 0
var w
var full := false
var cut1 := false
var cut2 := false
var wait := 0
var done_t := -1
func _initialize():
	full = OS.get_cmdline_user_args().has("--full")
	w = load("res://scenes/chapter1.tscn").instantiate(); root.add_child(w)
func _snap(x: float) -> void:
	w.hero.position.x = x; w.cam.position.x = x + 0.9
var talked := {}
var talk_wait := 0
func _process(d):
	n += 1
	if w.hud == null: return false
	var hx: float = w.hero.position.x
	var dir := 0.0
	match w.phase:
		"walk", "walk2":
			dir = 1.0
			if not full and not cut1 and hx > 18.0: cut1 = true; _snap(36.0)
			if not full and not cut2 and w.phase == "walk2" and hx > 62.0: cut2 = true; _snap(96.0)
		"greet":
			if not w.has_meta("greeted"): dir = 1.0
		"dark":
			wait += 1
			if wait > 40 and not w.lantern_on: w.toggle_lantern()
		"load":
			var tx := 0.0
			if w.carried != null:
				# أقرب ذلول فيها مكان
				var bd := 1e9
				for ck in w.camels:
					if w.camel_load[ck] < w.LOAD_SLOTS.size():
						var dd := absf(w.npcs[ck].position.x - hx)
						if dd < bd: bd = dd; tx = w.npcs[ck].position.x - 1.0
			else:
				var best = null
				var bd2 := 1e9
				for it in w.items:
					if it["state"] == "ground" and absf(it["node"].position.x - hx) < bd2:
						bd2 = absf(it["node"].position.x - hx); best = it
				if best == null: return false
				tx = best["node"].position.x
				if not full and w.loaded >= 2:
					for it in w.items:
						if it["state"] == "ground":
							for ck in w.camels:
								if w.camel_load[ck] < w.LOAD_SLOTS.size(): w._load_on_camel(it, ck); break
					return false
			if absf(tx - hx) > 0.35: dir = signf(tx - hx)
			else:
				wait += 1
				if wait > 12: wait = 0; w.act()
		"depart", "end":
			dir = 1.0 if w.phase == "depart" else 0.0
	# يسولف مع أهل البلد: يوقف عند كل واحد مرة ويضغط «تحدّث» مرتين (ومع أول اثنين ثلاث)
	var tk: String = w.near_town()
	if tk != "" and w.phase in ["walk", "walk2", "depart"] and talked.get(tk, 0) < (3 if tk in ["t_a", "t_b"] else 2):
		dir = 0.0
		if not w.has_meta("talking"):
			talk_wait += 1
			if talk_wait > 20: talk_wait = 0; talked[tk] = talked.get(tk, 0) + 1; w.talk()
	w.hud.touch_dir = dir
	if w.phase == "end" and done_t < 0:
		done_t = n
		print("CH1_DONE frames=", n, " seconds=", n / 30.0, " loaded=", w.loaded)
	if done_t > 0 and n > done_t + 150: quit()
	if n > 30 * 1200: print("CH1_TIMEOUT phase=", w.phase, " x=", hx); quit()
	return false
