extends SceneTree
## مقطع المعاينة: مشي مع هبّة، وقوف وسط هبّة قوية، التفاف ومشي عكس الريح
var n := 0
var w
func _initialize():
	w = load("res://scenes/walk3d.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	if w.hud:
		if n == 3: w.wind_turn_t = 999.0
		if n == 5: w.hud.touch_dir = 1.0; w.gust_t = 1.0
		if n == 200: w.hud.touch_dir = 0.0
		if n == 215: w.gust_t = 0.01   # هبّة قوية وهو واقف
		if n == 400: w.hud.touch_dir = -1.0; w.gust_t = 0.5
		if n == 560: w.hud.touch_dir = 0.0
	return false
