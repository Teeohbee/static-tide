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
	for seg: String in FigureKit.SEGMENTS:
		var node := figure.find_child(seg, true, false) as Node3D
		if node:
			node.quaternion = Quaternion.from_euler(pose.get(seg, Vector3.ZERO))
