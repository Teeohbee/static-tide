extends RefCounted

const VIEWS := {
	"Washline": [Vector3(-19, 5.2, 34), Vector3(-19, 3.0, 72)],
	"Arcade": [Vector3(-19, 4.4, 66), Vector3(-19, 5.8, 84)],
	"Wall": [Vector3(-29, 2.5, 79), Vector3(-27, 2.3, 84)],
	"Silhouette": [Vector3(-19, 4, 53), Vector3(-19, 6, 84)],
}

static func frame(camera: Camera3D, view: String) -> void:
	var pose: Array = VIEWS[view]
	camera.look_at_from_position(pose[0], pose[1])
	camera.fov = 62.0
