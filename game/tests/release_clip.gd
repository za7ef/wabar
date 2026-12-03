extends SceneTree
## مقطع الإصدار: مشي، هبّة ريح، تصويب، رمي، تلقيم، التفاف
var n := 0
var w
func _initialize():
	w = load("res://scenes/walk3d.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	if w.hud:
		if n == 3: w.wind_turn_t = 999.0
		if n == 5: w.hud.touch_dir = 1.0; w.gust_t = 1.0
		if n == 330: w.wind_goal_x = -1.0   # الريح تنقلب ببطء أثناء المقطع
		if n == 200: w.hud.touch_dir = 0.0
		if n == 230: w.toggle_aim()
		if n == 250: w.fire()
		if n == 290: w.fire()
		if n == 320: w.reload()
		if n == 450: w.toggle_aim()
		if n == 470: w.hud.touch_dir = -1.0; w.gust_t = 0.5
		if n == 600: w.hud.touch_dir = 0.0
	return false
