class_name FigurePose
extends RefCounted
# Poses for segmented figures (FigureKit.make), as data. A pose maps segment names to Euler angles in radians,
# turned from the segment's rest; a segment it leaves out stays at rest. A clip is
# {"length": seconds, "loop": bool, "keys": [[time, pose], ...]} with its keys in time order.

static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for seg in a.keys() + b.keys():
		if out.has(seg):
			continue
		var qa := Quaternion.from_euler(a.get(seg, Vector3.ZERO))
		var qb := Quaternion.from_euler(b.get(seg, Vector3.ZERO))
		out[seg] = qa.slerp(qb, t).get_euler()
	return out

static func sample(clip: Dictionary, time: float) -> Dictionary:
	var keys: Array = clip["keys"]
	var length: float = clip["length"]
	var loop: bool = clip.get("loop", true)
	var t := fposmod(time, length) if loop else clampf(time, 0.0, length)
	var n := keys.size()
	var i := -1
	for k in n:
		if float(keys[k][0]) <= t:
			i = k
	if i < 0:
		if not loop:
			return keys[0][1]
		i = n - 1
		t += length
	var t0: float = keys[i][0]
	var t1: float
	var next: Dictionary
	if i + 1 < n:
		t1 = keys[i + 1][0]
		next = keys[i + 1][1]
	elif loop:
		t1 = length + float(keys[0][0])
		next = keys[0][1]
	else:
		return keys[i][1]
	return blend(keys[i][1], next, clampf((t - t0) / maxf(t1 - t0, 0.0001), 0.0, 1.0))

static func apply(figure: Node3D, pose: Dictionary) -> void:
	var segs: Dictionary = figure.get_meta("segments", {})
	for seg: String in segs:
		(segs[seg] as Node3D).quaternion = Quaternion.from_euler(pose.get(seg, Vector3.ZERO))

# Turns an arm (side "l" or "r") from rest so its hand reaches target, the elbow bending toward hint; both are in
# the figure's own space. A target out of reach gets the arm pointing straight at it.
static func reach(figure: Node3D, side: String, target: Vector3, hint: Vector3) -> void:
	var segs: Dictionary = figure.get_meta("segments", {})
	var upper: Node3D = segs["upper_arm_" + side]
	var fore: Node3D = segs["forearm_" + side]
	var torso := in_figure(figure, upper.get_parent() as Node3D)
	var shoulder := upper.position
	var to := torso.affine_inverse() * target - shoulder
	var bend_toward := torso.basis.inverse() * hint
	var elbow0 := fore.position
	var hand0: Vector3 = fore.get_meta("tip")
	var a := elbow0.length()
	var b := hand0.length()
	var dist := clampf(to.length(), absf(a - b) + 0.0001, a + b - 0.0001)
	var dir := to.normalized()
	var across := (bend_toward - dir * bend_toward.dot(dir)).normalized()
	var cos_at_shoulder := clampf((a * a + dist * dist - b * b) / (2.0 * a * dist), -1.0, 1.0)
	var elbow := dir * a * cos_at_shoulder + across * a * sqrt(1.0 - cos_at_shoulder * cos_at_shoulder)
	var turn_upper := Quaternion(elbow0.normalized(), elbow.normalized())
	upper.quaternion = turn_upper
	fore.quaternion = Quaternion(hand0.normalized(), turn_upper.inverse() * (dir * dist - elbow).normalized())

# A segment's transform in its figure's own space
static func in_figure(figure: Node3D, node: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while node != null and node != figure:
		xf = node.transform * xf
		node = node.get_parent() as Node3D
	return xf

