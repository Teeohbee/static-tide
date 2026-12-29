class_name OpenWater
extends BargeHull
# Nothing to run into

func settle(next: Vector3, heading: float, velocity: Vector3, _delta: float) -> Dictionary:
	return {"position": Vector3(next.x, 0, next.z), "heading": heading, "velocity": velocity, "wall": Vector3.ZERO}
