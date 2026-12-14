class_name Onboarding
extends RefCounted
# First-time hints (plan R1): one line at each first time that matters, shown once. Job 1 is the tutorial itself
# (its letter is the first haul and always lands clean); these hints point at the next thing to do around it.
# GameState.take_hint marks a hint seen and keeps it in the save; the ward shows it as a toast.

const FIRST_NIGHT := "first_night"  # Moored for the first night
const FIRST_MORNING := "first_morning"  # Woken on the first morning
const FIRST_JOB := "first_job"  # Back from the terminal with a job open

const HINTS := {
	FIRST_NIGHT: "Moored for the night. Step aft to the terminal (A with the barge stopped) and open SIGNAL TRACE. Press A to start the winch, hold A to haul, let go on amber.",
	FIRST_MORNING: "Morning. By day, stop at a fishing spot and press A to fish. Sell your cooler to Auntie Rui at the market; Hex at the Storm Drain fits upgrades.",
	FIRST_JOB: "A job is open. The terminal's BOARD holds its blanks; the words you land fill them. Records name the places to dive next.",
}
