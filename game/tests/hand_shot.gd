extends SceneTree
## لقطات قريبة لليد والفانوس من زوايا مختلفة
var w; var n := 0; var cam: Camera3D
func _initialize():
	w = load("res://scenes/walk3d.tscn").instantiate(); root.add_child(w)
	cam = Camera3D.new(); root.add_child(cam); cam.fov = 22.0
func _process(d) -> bool:
	n += 1
	if w.hud:
		w.hud.visible = false
		if n == 5: w.hud.touch_dir = 1.0
		if n == 160: w.hud.touch_dir = 0.0
	if w.skel:
		var hp: Vector3 = w.grip_point("Right")
		var ang := 0.0
		if n > 200: ang = 70.0
		if n > 260: ang = -60.0
		var off := Vector3(sin(deg_to_rad(ang)), 0.05, cos(deg_to_rad(ang))) * 2.2
		cam.look_at_from_position(hp + off + Vector3(0, -0.1, 0), hp + Vector3(0, -0.12, 0))
		cam.current = true
	if n > 320: quit()
	return false
