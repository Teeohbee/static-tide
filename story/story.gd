class_name Story
extends RefCounted
# What the locals say, which depends on how far the story has gone. Each function returns the lines to show,
# as [{who, text}], and what it changes as StoryEffects for GameState to apply.
#
# The finale: TIDEWARDEN, the seawall mind, logged the night of the surge. Its logs are job 7's records
# (data/jobs/job_7.json), which Hex offers once the earlier jobs are told. They show Axiom ordered the ward
# drowned, and Mei Rui, Auntie Rui's late wife, refused, opening the sluices slowly by hand so everyone got out.
# Once job 7 is told, Rui hears it and the Ghost Koi, the shrine koi TIDEWARDEN archived for Mei, come out at night.
#
# The epilogue, job 8, comes over the relay from the seawall itself: it kept the signs lit, holds the outer gate
# open a little so the tide feeds the canals, and Upper Halcyon means to switch it off. It asks for an operator.

const RUI := "Auntie Rui"
const HEX := "Hex"
const LOG := "TIDEWARDEN"  # The seawall speaks in its own voice in the dialogue box
const YUKI := "Yuki"
const YUKI_READ_THE_LETTER := "yuki_read_the_letter"  # Job 1's letter has reached her
const HEX_ON_THE_LETTER := "hex_on_the_letter"  # Hex has had his last word on job 1
const JOB_7_TOLD := "job_7_told"  # The finale is told; Rui is waiting to hear it

static func _lines(pairs: Array) -> Array:
	var result := []
	for pair in pairs:
		result.append({"who": pair[0], "text": pair[1]})
	return result

# Said before Rui's stall menu opens. Empty when there's nothing special to say.
static func rui_greeting() -> StoryBeat:
	if not GameState.talked_to.get("rui", false):
		return StoryBeat.new(_lines([
			[RUI, "You're the new one on the old barge? Sit, sit. The rain won't stop tonight, or tomorrow."],
			[RUI, "Bring me fish and I'll pay fair. Whatever's in that canal, I've cooked it."],
			[RUI, "Anything that isn't a fish, take to Hex under the storm drain. She likes broken things."],
			[RUI, "And if the big ones keep snapping your line, I sell a better reel. Family price. Nearly."],
		]), [StoryEffect.meet("rui")])
	if GameState.flag(JOB_7_TOLD) and not GameState.flag("koi_released"):
		return StoryBeat.new(_lines([
			[RUI, "You've got a look on you. Hex's look. Sit down."],
			[RUI, "...Mei rang the bell. I always thought the bell was the alarm. It was her."],
			[RUI, "Everyone said she should have run. She didn't run, because she was turning the wheel slow, so nobody drowned."],
			[RUI, "She fed the shrine koi every morning before her shift. Every morning, rain or not."],
			[RUI, "If that machine kept them... they'd come out at night. By the canal, where the shrine was."],
			[RUI, "Go and look. I'll keep the broth warm."],
		]), [StoryEffect.set_flag("koi_released")])
	if GameState.caught.has("ghost_koi") and not GameState.flag("ending_seen"):
		return StoryBeat.new(_lines([
			[RUI, "You saw one. I can tell."],
			[RUI, "Don't bring it here. Let it swim. It's hers, and the canal's."],
			[RUI, "Thirty years I've been angry at the water. Maybe I'll be something else now."],
			[RUI, "Eat. Then go fishing. The ward's still full of stories, you just have to pull them up."],
		]), [StoryEffect.set_flag("ending_seen")])
	return StoryBeat.new()

static func rui_chat() -> Array:
	if GameState.flag("operator"):
		return _lines([[RUI, "Operator, is it? Mei would have given you her cap. Eat first. Then go and look after your wall."]])
	if GameState.flag("ending_seen"):
		return _lines([[RUI, "Some nights I go down to the canal and just watch them glow. Mei would laugh at me."]])
	if GameState.flag("koi_released"):
		return _lines([[RUI, "Night time, by the canal. That's where she'd have fed them."]])
	if not GameState.jobs.is_empty():
		return _lines([[RUI, "Hex says you keep bringing her junk from the water. Good. Keeps her out of trouble."]])
	var chats := [
		[[RUI, "The towers up there have sun lamps. We have neon. I know which I'd rather."]],
		[[RUI, "Chrome Carp only bite in daylight. Vain fish. They like to see themselves."]],
		[[RUI, "Static Eels come out at night in the drain. Wear gloves. Or don't, it's your hair."]],
		[[RUI, "Can't sleep? Rest on your barge and the day turns over. Different hours, different fish."]],
		[[RUI, "Every season brings its own fish up the canals. Typhoon brings the snappers. Sleet brings the smelt."]],
		[[RUI, "Worms catch anything small. Shrimp for the big ones, roe for the rare ones. I sell all three, funnily enough."]],
		[[RUI, "Thick fog tonight? Go looking for lanternfish. And when the storm lights up the towers, the gars come up."]],
	]
	return _lines(chats[(GameState.day + GameState.species_caught()) % chats.size()])

# Hex trades like she's been doing it forever, and makes her sayings up as she goes (Deadcast's Okeke folds in here)
const HEX_SAYINGS := [
	"Old wire and old water. Both find the lowest place.",
	"A fair price is one we both complain about.",
	"Never buy a battery from anyone who's smiling.",
	"Rust is just metal telling you its age.",
	"The canal gives back what it likes. Mostly bolts.",
	"Cheap rope, short story.",
]

# Yuki Sato, at the mouth of the Washline Cut on her way to the koi under the arcade (job 1). Curt until job 1 is
# told; then she reads her sister's letter, once; after that she's better company
static func yuki_visit() -> StoryBeat:
	if not GameState.flag("job_1_told"):
		return StoryBeat.new(_lines([[YUKI, "If you're selling something, I'm not buying. If you're from up the hill, keep walking."]]))
	if not GameState.flag(YUKI_READ_THE_LETTER):
		return StoryBeat.new(_lines([
			[YUKI, "If you're selling something, I'm not buying. If you're from up the hill, keep walking."],
			[YUKI, "...Where did you get this."],
			[YUKI, "..."],
			[YUKI, "\"Bring mum's koi. Don't argue.\" That's her. That's exactly how she talked."],
			[YUKI, "She knew. I always said she knew. I was right about that."],
			[YUKI, "She was coming down. On the last one. For me."],
			[YUKI, "Thirty years I've been telling people my sister sat up there with dry feet and let us drown."],
			[YUKI, "She died in January. They sent word. I didn't go."],
			[YUKI, "...I did bring the koi, in the end. Just not to the pier."],
			[YUKI, "Leave me the letter. Please. I'll be all right. Come back another day and I'll be better company."],
		]), [StoryEffect.set_flag(YUKI_READ_THE_LETTER)])
	return StoryBeat.new(_lines([[YUKI, "Mum's koi are fat as anything. Have you been up the hill yet? I keep meaning to."]]))

# Hex has the last word on job 1, meets you, offers the jobs that are hers to offer, or says what's next
static func hex_visit() -> StoryBeat:
	var lines := []
	var effects := []
	if GameState.flag(YUKI_READ_THE_LETTER) and not GameState.flag(HEX_ON_THE_LETTER):
		effects.append(StoryEffect.set_flag(HEX_ON_THE_LETTER))
		lines.append_array(_lines([
			[HEX, "Twelve hundred and four letters held that night. Somebody up the hill wanted the ward asleep, and somebody up the hill tried to wake it."],
			[HEX, "Your cut came over the wire already. Don't spend it on bait."],
		]))
		return StoryBeat.new(lines, effects)  # His last word on the letter is the whole visit
	if not GameState.talked_to.get("hex", false):
		effects.append(StoryEffect.meet("hex"))
		lines.append_array(_lines([
			[HEX, "Mm. A fisher. Don't drip on the hardware."],
			[HEX, "When the sluices opened, the ward's memory went into the canal with everything else."],
			[HEX, "Pull up anything with a port on it and bring it to me. I'll see what it remembers."],
		]))
	for job_id in JobBook.ready_to_offer(GameState.jobs, GameState.flags):
		var job := JobBook.load_job(job_id)
		if job.get("offered_by", "") == "hex":
			lines.append_array(job.get("offer", []))
			effects.append(StoryEffect.open_job(job_id))
			return StoryBeat.new(lines, effects)
	if not lines.is_empty():
		lines.append_array(_lines([[HEX, "The canal floor's full of it. Moor up somewhere at dusk and see what your terminal pulls."]]))
		return StoryBeat.new(lines, effects)
	if GameState.flag("operator"):
		return StoryBeat.new(_lines([[HEX, "The wall's quiet now. Content, I think. Funny, for a seawall. Bring me more junk sometime."]]))
	if GameState.flag(JOB_7_TOLD) and not GameState.flag("ending_seen"):
		return StoryBeat.new(_lines([[HEX, "Don't look at me. Go and see Rui."]]))
	var any_job_open := GameState.jobs.values().any(func(progress): return progress.get("state", "") == JobBook.OPEN)
	var nudge := "Your board's still got holes. The records name the places." if any_job_open \
		else "Bring me anything with a port on it."
	var saying: String = HEX_SAYINGS[GameState.day % HEX_SAYINGS.size()]
	return StoryBeat.new(_lines([[HEX, "Nothing on the bench. " + nudge], [HEX, saying]]))

# The locals out on the quays, who stop for a word when you walk past. What they say follows the story.
const PASSERBY_NAMES := {"courier": "Courier", "watcher": "Canal Watcher", "bo": "Old Bo", "regular": "Dock Worker",
	"yuki": YUKI}

static func passerby(id: String) -> Array:
	var who: String = PASSERBY_NAMES.get(id, "Local")
	var koi := GameState.flag("koi_released")
	var finale_open := JobBook.state(GameState.jobs, "job_7") != JobBook.NOT_OFFERED
	match id:
		"courier":
			if koi:
				return _lines([[who, "Took the long way round tonight, past the shrine. Lights in the water. Nearly dropped a whole order."]])
			return _lines([[who, "Thirty drops tonight and every lift in Upper Halcyon is out. They never take the stairs down here, you know."],
				[who, "Rui's broth, though. I'd climb for that."]])
		"watcher":
			if koi:
				return _lines([[who, "I've watched this canal every night since the flood. Tonight it watched me back."]])
			if finale_open:
				return _lines([[who, "Hex has the lights on all night now. Whatever you're fishing up, it's keeping her busy."]])
			return _lines([[who, "The water's higher than yesterday. It's always higher than yesterday."],
				[who, "Don't mind me. I just like to know where it is."]])
		"bo":
			if GameState.flag("ending_seen"):
				return _lines([[who, "Mei Rui rang the bell. I was eight. I walked uphill holding my sister's hand the whole way."],
					[who, "Glad somebody finally said it out loud."]])
			if GameState.species_caught() >= 5:
				return _lines([[who, "Five kinds already? I've been fishing off this quay forty years and I've only met three."]])
			return _lines([[who, "That barge yours? Mind the drain end, the current pulls."],
				[who, "Day fish and night fish. Never the same. Like people."]])
		"regular":
			if GameState.flag(JOB_7_TOLD) and not koi:
				return _lines([[who, "Rui's been quiet all evening. Go on. She's waiting on something, and I think it's you."]])
			return _lines([[who, "Third bowl. Don't tell my foreman."],
				[who, "The cat's called Sluice. Don't wake her, she bites."]])
	return _lines([[who, "Rain again."]])
