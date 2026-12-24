class_name TodayHaul
extends FindsHaul
# The game's haul as it is: hold to haul, let go on amber

var sim: HaulSim

func _init(what: Dictionary) -> void:
	super(what)
	sim = HaulSim.new(HaulSim.profile("steady"), "normal")

static func title() -> String:
	return "Today's haul"

func step(delta: float, act: bool, _stick: Vector2) -> Array[String]:
	elapsed += delta
	var events := sim.step(delta, act)
	depth = FULL_DEPTH * (1.0 - clampf(sim.progress(), 0.0, 1.0))
	strain = sim.line_load / 100.0
	if "land" in events:
		landed = true
		events.append(LANDED)
	if "snap" in events:
		sinkings += 1
		sim = HaulSim.new(HaulSim.profile("steady"), "normal")
		depth = FULL_DEPTH
		events.append(SANK)
	return events

func says() -> String:
	return "LET GO" if sim.telling() else "Hold to haul, let go on amber"
