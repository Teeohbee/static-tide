extends GameSuite

# What the dressing draws for these levels, boiled down: its corners added up (so a part that moves or grows counts)
# and its lights
func drawn(levels: Dictionary) -> Array:
	var dressing: BargeDressing = auto_free(BargeDressing.new())
	dressing.rebuild(levels, [])
	var corners := Vector3.ZERO
	var lights := 0
	for node in dressing.find_children("*", "", true, false):
		if node is MeshInstance3D and node.mesh != null:
			for corner: Vector3 in node.mesh.get_faces():
				corners += node.transform * corner
		elif node is Light3D:
			lights += 1
	return [corners.snappedf(0.001), lights]

func test_every_barge_upgrade_and_decor_changes_how_the_barge_looks() -> void:
	var plain := drawn({})
	for entry: Dictionary in Upgrades.all():
		if entry.kind == "gear":
			continue  # The rod and reel are drawn on the rod itself
		var previous := plain
		for tier in range(1, Upgrades.max_level(entry.id) + 1):
			var now := drawn({entry.id: tier})
			assert_bool(now != previous).override_failure_message("%s tier %d looks the same" % [entry.id, tier]).is_true()
			previous = now
