extends SceneTree
## فحص تزامن الخطوات: نكتم الريح واللهب، نمشي، ونسجّل وقت كل خطوة وارتفاع القدم في تلك اللحظة.
var n := 0
var w
func _initialize():
	w = load("res://scenes/walk3d.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	if w.hud: w.hud.touch_dir = 1.0
	if w.amb: w.amb.volume_db = -80.0
	if w.hiss: w.hiss.volume_db = -80.0
	w.gust_t = 99.0
	if n == 179: print("STEP_TIMES ", w.step_times, " CLINKS ", w.clink_count)
	if n == 2: w.sfx["sand_step_0"].bus = "Master"
	return false
