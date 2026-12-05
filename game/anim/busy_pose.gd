extends SkeletonModifier3D
## شغل الرجال عند الذلول فوق حركة الوقوف (المجسّم وجهه على +X المحلي).
## mode: "pet" يمسح على رقبة الذلول، "strap" ينحني ويشد الحزام/الشداد، "halter" يربط الخطام على وجه الذلول.
## amount: ٠ لين ١ (يدخل ويطلع بنعومة).

var mode := ""
var amount := 0.0
var t := 0.0
var _b := {}
var _ok := false
var _last := ""

func _cal(sk: Skeleton3D) -> void:
	for n in ["Waist", "Spine01", "Head", "L_Upperarm", "L_Forearm", "L_Hand", "R_Upperarm", "R_Forearm", "R_Hand"]:
		_b[n] = sk.find_bone(n)
	_ok = _b["R_Upperarm"] >= 0 and _b["R_Forearm"] >= 0 and _b["R_Hand"] >= 0 and _b["L_Hand"] >= 0

func _rot(sk: Skeleton3D, b: int, axis: Vector3, ang: float) -> void:
	if b < 0 or absf(ang) < 1e-4: return
	var g := sk.get_bone_global_pose(b).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * Quaternion((g.inverse() * axis).normalized(), ang))
	sk.force_update_all_bone_transforms()

func _aim(sk: Skeleton3D, b: int, child: int, to: Vector3, w: float) -> void:
	var gp := sk.get_bone_global_pose(b)
	var cur := (sk.get_bone_global_pose(child).origin - gp.origin).normalized()
	var want := (to - gp.origin).normalized()
	if cur.dot(want) > 0.9999: return
	var q := Quaternion.IDENTITY.slerp(Quaternion(cur, want), w)
	var g := gp.basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * (g.inverse() * q * g))
	sk.force_update_all_bone_transforms()

## ذراع بعظمتين لهدف (الكوع يطلع لتحت ولبرا)
func _arm(sk: Skeleton3D, side: String, target: Vector3, w: float) -> void:
	var ua: int = _b[side + "_Upperarm"]; var fa: int = _b[side + "_Forearm"]; var hd: int = _b[side + "_Hand"]
	var sh := sk.get_bone_global_pose(ua).origin
	var a := sh.distance_to(sk.get_bone_global_pose(fa).origin)
	var bl := sk.get_bone_global_pose(fa).origin.distance_to(sk.get_bone_global_pose(hd).origin)
	var d := clampf(sh.distance_to(target), 0.05, (a + bl) * 0.98)
	var dir := (target - sh).normalized()
	var ca := clampf((a * a + d * d - bl * bl) / (2.0 * a * d), -1.0, 1.0)
	var out := signf(sh.z) if absf(sh.z) > 0.001 else 1.0
	var pole := Vector3(-0.3, -1.0, out * 0.6).normalized()
	var side_v := (pole - dir * pole.dot(dir)).normalized()
	var elbow := sh + dir * a * ca + side_v * a * sqrt(1.0 - ca * ca)
	_aim(sk, ua, fa, elbow, w)
	_aim(sk, fa, hd, target, w)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or mode == "": return
	if mode != _last: _last = mode; t = 0.0
	if amount <= 0.001: return
	if _b.is_empty(): _cal(sk)
	if not _ok: return
	var w := smoothstep(0.0, 1.0, amount)
	t += 1.0 / 24.0
	var rs := sk.get_bone_global_pose(_b["R_Upperarm"]).origin
	var ls := sk.get_bone_global_pose(_b["L_Upperarm"]).origin
	var mid := (rs + ls) * 0.5
	var arm_len := rs.distance_to(sk.get_bone_global_pose(_b["R_Hand"]).origin)
	match mode:
		"pet":
			var s := sin(t * 2.2)
			_arm(sk, "R", rs + Vector3(arm_len * (0.78 + 0.1 * s), -arm_len * (0.12 + 0.12 * s), -arm_len * 0.05), w)
			_rot(sk, _b["Head"], Vector3(0, 0, 1), -deg_to_rad(8.0) * w)
		"strap":
			_rot(sk, _b["Waist"], Vector3(0, 0, 1), -deg_to_rad(16.0) * w)
			_rot(sk, _b["Spine01"], Vector3(0, 0, 1), -deg_to_rad(10.0) * w)
			rs = sk.get_bone_global_pose(_b["R_Upperarm"]).origin; ls = sk.get_bone_global_pose(_b["L_Upperarm"]).origin
			var tug := maxf(0.0, sin(t * 3.4)) * 0.16
			var c := (rs + ls) * 0.5 + Vector3(arm_len * (0.72 - tug), -arm_len * 0.48, 0.0)
			_arm(sk, "R", c + (rs - ls) * 0.18, w)
			_arm(sk, "L", c + Vector3(0, arm_len * 0.08, 0) + (ls - rs) * 0.18, w)
		"lead":
			# ماسك الخطام: الذراع نازلة مرتاحة جنبه، ورا شوي، والكوع منثني خفيف (وزن قليل عشان ما تلتوي)
			_arm(sk, "R", rs + Vector3(-arm_len * 0.12, -arm_len * 0.93, (rs - mid).normalized().z * arm_len * 0.12), w * 0.55)
		"pickup":
			# ينحني ويمد يده لتحت يشيل طرف الحبل من الأرض، وبعدين يقوم (منحنى جيبي على مدة اللقطة)
			var k := sin(clampf(t * 1.6, 0.0, PI))
			_rot(sk, _b["Waist"], Vector3(0, 0, 1), -deg_to_rad(38.0) * k * w)
			_rot(sk, _b["Spine01"], Vector3(0, 0, 1), -deg_to_rad(18.0) * k * w)
			rs = sk.get_bone_global_pose(_b["R_Upperarm"]).origin
			_arm(sk, "R", rs + Vector3(arm_len * 0.35, -arm_len * 0.95, 0.0), w * k)
		"halter":
			var a := t * 4.0
			var c2 := mid + Vector3(arm_len * 0.75, arm_len * 0.05, 0.0)
			_arm(sk, "R", c2 + (rs - mid) * 0.35 + Vector3(0, 0.04 * sin(a), 0.03 * cos(a)), w)
			_arm(sk, "L", c2 + (ls - mid) * 0.35 + Vector3(0, -0.04 * sin(a), -0.03 * cos(a)), w)
			_rot(sk, _b["Head"], Vector3(0, 0, 1), deg_to_rad(6.0) * w)
