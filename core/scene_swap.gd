class_name SceneSwap
# Puts one scene in another's place, and logs how long the new one took to load

static func to(from: Node, path: String) -> Node:
	var began := Time.get_ticks_msec()
	var tree := from.get_tree()
	var parent := from.get_parent()
	var was_current := tree.current_scene == from
	parent.remove_child(from)
	from.queue_free()
	var next := (load(path) as PackedScene).instantiate()
	parent.add_child(next)
	if was_current:
		tree.current_scene = next
	Lifecycle.write("%s took over after %d ms" % [next.name, Time.get_ticks_msec() - began])
	return next
