@abstract
class_name HeardSuite
extends GameSuite
# Base for suites that listen to a night out: one night for the suite, cast off afresh for each test

const STEP := 1.0 / 60.0

var out: NightOut
var heard: Array[String] = []  # Every cue since the test began, or since the console, in order
var _endless: Array[AudioStreamOggVorbis] = []

func before_test() -> void:
	super()
	if not is_instance_valid(out):
		out = (load(NightOut.SCENE) as PackedScene).instantiate()
		add_child(out)
	out.cast_off("clear")
	Audio.tracked_barge = out.barge
	while out.fx.is_busy():
		await get_tree().process_frame
	_forget()

func after_test() -> void:
	get_tree().paused = false
	Input.action_release("act")
	Input.action_release("back")
	if is_instance_valid(out):
		out.menu.close()
		out._leave_the_console()
	Audio.silence()
	for stream in _endless:
		stream.loop = false
	_endless.clear()
	super()

func after() -> void:
	if is_instance_valid(out):
		out.free()
	await super()

func _forget() -> void:
	Audio.clear_cue_history()
	heard.clear()

func _to_the_console(thing: SalvageThing = null) -> void:
	var it := out.night.lying[0]
	if thing != null:
		it.thing = thing
	out.barge.position = Vector3(it.at.x, 0, it.at.y)
	out.barge.velocity = Vector3.ZERO
	_forget()
	out._go_to_the_console()
	_listen()

func _listen() -> void:
	heard.append_array(Audio.cue_history)
	Audio.cue_history.clear()

func _wait(seconds: float) -> void:
	for frame in roundi(seconds / STEP):
		await get_tree().process_frame
		_listen()

# Sounds keep real time and the frames don't, so these go on until the game stops them
func _never_end(cues: Array[String]) -> void:
	for cue in cues:
		for stream: AudioStreamOggVorbis in Audio.streams_for_cue(cue):
			stream.loop = true
			_endless.append(stream)

func _tap(action: String) -> void:
	Input.action_press(action)
	await _wait(0.05)
	Input.action_release(action)
	await _wait(0.05)

# Hooks something with nothing in its way, lifts it for some seconds, and leaves A held
func _lift(seconds: float, thing := "Tin trunk") -> SteerHaul:
	_to_the_console(SalvageThing.named(thing))
	out.drop.skip()
	await _wait(0.1)
	var haul := out.night.current.haul
	for storey: SteerHaul.Storey in haul.storeys:
		storey.left = -20.0
		storey.right = 20.0
	Input.action_press("act")
	await _wait(seconds)
	return haul
