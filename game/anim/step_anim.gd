class_name StepAnim
extends Node
## القاعدة العامة لكل كائن حي في اللعبة: الحركة بلقطات ثابتة (١٢ لقطة بالثانية، أسلوب أنمي متقطّع).
## كل AnimationPlayer يُضاف هنا يتوقف عن التقدّم التلقائي، ويتقدّم كل ١/١٢ ثانية بقفزة وحدة.
## step_dt: الزمن المتجمّع في هذي اللقطة (صفر بين اللقطات)، ويُستخدم لتحريك المواقع بنفس الإيقاع.

const FPS := 12.0

var players: Array[AnimationPlayer] = []
var step_dt := 0.0
var _acc := 0.0

static func of(host: Node) -> StepAnim:
	var s := host.get_node_or_null("StepAnim") as StepAnim
	if s == null:
		s = StepAnim.new()
		s.name = "StepAnim"
		s.process_priority = -100   # يتقدّم قبل منطق المشهد في نفس الإطار
		host.add_child(s)
	return s

func add(n: Node) -> void:
	for ap in n.find_children("*", "AnimationPlayer", true, false):
		var p := ap as AnimationPlayer
		p.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		players.append(p)

func _process(delta: float) -> void:
	_acc += delta
	step_dt = 0.0
	if _acc < 1.0 / FPS:
		return
	step_dt = _acc
	_acc = 0.0
	for p in players:
		if is_instance_valid(p) and p.active:
			p.advance(step_dt)
