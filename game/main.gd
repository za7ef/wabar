extends Node2D
var t := 0.0
@onready var L: PointLight2D = $Light
func _process(d):
	t += d
	L.position = Vector2(400 + t*120, 430)
	L.energy = 1.6 + 0.25*sin(t*23.0) + 0.15*sin(t*7.3)
