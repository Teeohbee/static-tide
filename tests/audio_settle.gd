class_name AudioSettle
extends RefCounted
# Lets the audio server tidy away finished and cut-off sounds before a test run might quit. Under --fixed-fps
# the main loop spins thousands of frames a second and the mixer thread never gets its moment to free the
# playbacks it has stopped, so they're reported as leaked at exit. Stopping everything and pausing the main
# thread for a few short naps between frames gives it that moment.

const NAPS := 5
const NAP_MSEC := 30

static func silence_and_settle(tree: SceneTree) -> void:
	Audio.silence()
	Music.stop()
	for nap in NAPS:
		OS.delay_msec(NAP_MSEC)
		await tree.process_frame
