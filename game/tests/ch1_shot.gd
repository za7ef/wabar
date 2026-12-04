extends SceneTree
## لقطات ثابتة من الفصل الأول لمراجعة الديكور والشخصيات
var n := 0
var w
func _initialize():
	w = load("res://scenes/chapter1.tscn").instantiate(); root.add_child(w)
func _process(d):
	n += 1
	var xs := [14.0, 100.0, 147.0, 198.0, 222.0, 232.0]
	var k := int(n / 40)
	if k < xs.size() and n % 40 == 1:
		w.hero.position.x = xs[k]; w.cam.position.x = xs[k] + 0.9; w.card.visible = false
		if k >= 1: w.lantern_on = true
	if k < xs.size() and n % 40 == 39:
		root.get_texture().get_image().save_png("/tmp/quest/agent/shot_%d.png" % k)
	if n > 40 * xs.size(): quit()
	return false
