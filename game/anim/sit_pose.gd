extends SkeletonModifier3D
## جلسة على الدكّة فوق حركة الوقوف: الفخذ لقدّام، الساق تنزل عمودية، والحوض ينزل ويرجع لورا.
## amount: ١ = قاعد، ٠ = واقف. lean: ميلة الصدر لقدّام (تزيد في نص القومة، مثل اللي يقوم من جلسته).
## المجسّمات (Tripo) وجهها على +X المحلي، والجنب على Z.

var amount := 1.0
var lean := 0.0
var _ready_cal := false
var _thigh_len := 0.0
var _b := {}

func _cal(sk: Skeleton3D) -> void:
	for n in ["Hip", "L_Thigh", "R_Thigh", "L_Calf", "R_Calf", "Waist", "Spine01", "L_Foot", "R_Foot"]:
		_b[n] = sk.find_bone(n)
	if _b["L_Thigh"] < 0 or _b["L_Calf"] < 0: return
	_thigh_len = sk.get_bone_global_rest(_b["L_Thigh"]).origin.distance_to(sk.get_bone_global_rest(_b["L_Calf"]).origin)
	_ready_cal = true

## دوران عظم حول محور بإحداثيات المجسّم، فوق وضعه الحالي
func _rot(sk: Skeleton3D, b: int, axis: Vector3, ang: float) -> void:
	if b < 0 or absf(ang) < 1e-4: return
	var g := sk.get_bone_global_pose(b).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion((g.inverse() * axis).normalized(), ang))

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null: return
	if not _ready_cal: _cal(sk)
	if not _ready_cal or (amount <= 0.001 and lean <= 0.001): return
	var s := amount
	# الحوض: ينزل بطول الفخذ ويرجع لورا شوي (فوق الدكّة)
	var hp := _b["Hip"] as int
	if hp >= 0:
		var par := sk.get_bone_parent(hp)
		var pg := sk.get_bone_global_pose(par).basis if par >= 0 else Basis()
		var off := Vector3(-_thigh_len * 0.55, -_thigh_len * 0.92, 0.0) * s
		sk.set_bone_pose_position(hp, sk.get_bone_pose_position(hp) + pg.inverse() * off)
	sk.force_update_all_bone_transforms()
	# الفخذين لقدّام (حوالي ٨٥°)، والساقين ترجع عمودية
	for side in ["L", "R"]:
		_rot(sk, _b[side + "_Thigh"], Vector3(0, 0, 1), deg_to_rad(84.0) * s)
	sk.force_update_all_bone_transforms()
	for side in ["L", "R"]:
		_rot(sk, _b[side + "_Calf"], Vector3(0, 0, 1), -deg_to_rad(86.0) * s)
	sk.force_update_all_bone_transforms()
	for side in ["L", "R"]:
		_rot(sk, _b[side + "_Foot"], Vector3(0, 0, 1), deg_to_rad(4.0) * s)
	# الصدر: قعدة مرتاحة شوي لورا، والقومة تميل لقدّام
	var ln := -deg_to_rad(4.0) * s + deg_to_rad(30.0) * lean
	_rot(sk, _b["Waist"], Vector3(0, 0, 1), -ln * 0.6)
	_rot(sk, _b["Spine01"], Vector3(0, 0, 1), -ln * 0.4)
