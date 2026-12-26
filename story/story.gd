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
const HEX_ON_THE_LETTER := "hex_on_the_letter"  # Hex has had her last word on job 1
const JOB_7_TOLD := "job_7_told"  # The finale is told; Rui is waiting to hear it

static func _lines(pairs: Array) -> Array:
	var result := []
	for pair: Array in pairs:
		var line := {"who": pair[0], "text": pair[1]}
		if pair.size() > 2:
			line.merge(pair[2])  # Its staging (StoryStaging)
		result.append(line)
	return result

# --- Who's waiting to see you. The ship log's lead asks these too, so it never sends you to someone with nothing to say ---

static func yuki_awaits_the_letter() -> bool:
	return GameState.flag("job_1_told") and not GameState.flag(YUKI_READ_THE_LETTER)

static func rui_awaits_the_finale() -> bool:
	return GameState.flag(JOB_7_TOLD) and not GameState.flag("koi_released")

static func rui_awaits_the_koi() -> bool:
	return GameState.caught.has("ghost_koi") and not GameState.flag("ending_seen")

# The seawall's call (job 8) needs a relay mast to reach the barge (K3)
static func seawall_is_out_of_earshot() -> bool:
	return GameState.flag("ending_seen") and not GameState.flag("operator") \
		and Upgrades.antenna_range(GameState.upgrades) == 0

# Said before Rui's stall menu opens. Empty when there's nothing special to say.
static func rui_greeting() -> StoryBeat:
	if not GameState.talked_to.get("rui", false):
		return StoryBeat.new(_lines([
			[RUI, "You're the new one on the old barge? Sit, sit. The rain won't stop tonight, or tomorrow."],
			[RUI, "Bring me fish and I'll pay fair. Whatever's in that canal, I've cooked it."],
			[RUI, "Anything that isn't a fish, take to Hex under the storm drain. She likes broken things."],
			[RUI, "And if the big ones keep snapping your line, I sell a better reel. Family price. Nearly."],
		]), [StoryEffect.meet("rui")])
	if rui_awaits_the_finale():
		return StoryBeat.new(_lines([
			[RUI, "You've got a look on you. Hex's look. Sit down.", {"shot": "speaker", "music": "finale"}],
			[RUI, "...Mei rang the bell. I always thought the bell was the alarm. It was her."],
			[RUI, "Everyone said she should have run. She didn't run, because she was turning the wheel slow, so nobody drowned."],
			[RUI, "She fed the shrine koi every morning before her shift. Every morning, rain or not."],
			[RUI, "If that machine kept them... they'd come out at night. By the canal, where the shrine was."],
			[RUI, "Go and look. I'll keep the broth warm.", {"music": "score"}],
		]), [StoryEffect.set_flag("koi_released")])
	if rui_awaits_the_koi():
		return StoryBeat.new(_lines([
			[RUI, "You saw one. I can tell.", {"shot": "speaker", "music": "ending"}],
			[RUI, "Don't bring it here. Let it swim. It's hers, and the canal's.", {"shot": "shrine"}],
			[RUI, "Thirty years I've been angry at the water. Maybe I'll be something else now."],
			[RUI, "Eat. Then go fishing. The ward's still full of stories, you just have to pull them up.", {"music": "hush"}],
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
		[[RUI, RUI_ON_THE_TOWERS]],
		[[RUI, "Chrome Carp only bite in daylight. Vain fish. They like to see themselves."]],
		[[RUI, "Static Eels come out at night in the drain. Wear gloves. Or don't, it's your hair."]],
		[[RUI, "Can't sleep? Rest on your barge and the day turns over. Different hours, different fish."]],
		[[RUI, "Every season brings its own fish up the canals. Typhoon brings the snappers. Sleet brings the smelt."]],
		[[RUI, "Worms catch anything small. Shrimp for the big ones, roe for the rare ones. I sell all three, funnily enough."]],
		[[RUI, "Thick fog tonight? Go looking for lanternfish. And when the storm lights up the towers, the gars come up."]],
	]
	return _lines(chats[(GameState.day + GameState.species_caught()) % chats.size()])

const RUI_ON_THE_TOWERS := "The towers up there have sun lamps. We have neon. I know which I'd rather."
const BO_ON_THE_DRAIN := "That barge yours? Mind the drain end, the current pulls."
const HEX_MEETS_YOU := [
	[HEX, "Mm. A fisher. Don't drip on the hardware."],
	[HEX, "When the sluices opened, the ward's memory went into the canal with everything else."],
	[HEX, "Pull up anything with a port on it and bring it to me. I'll see what it remembers."],
]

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
	if yuki_awaits_the_letter():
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
	if GameState.flag(JOB_7_TOLD):
		return StoryBeat.new(_lines([[YUKI, "I went up the hill today. Mira's stone has a koi cut into it. Of course it does."]]))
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
		lines.append_array(_lines(HEX_MEETS_YOU))
	for job_id in JobBook.ready_from("hex", GameState.jobs, GameState.flags):
		lines.append_array(JobBook.load_job(job_id).get("offer", []))
		effects.append(StoryEffect.open_job(job_id))
		return StoryBeat.new(lines, effects)
	if not lines.is_empty():
		lines.append_array(_lines([[HEX, "The canal floor's full of it. Moor up somewhere at dusk and see what your terminal pulls."]]))
		return StoryBeat.new(lines, effects)
	if GameState.flag("operator"):
		return StoryBeat.new(_lines([[HEX, "The wall's quiet now. Content, I think. Funny, for a seawall. Bring me more junk sometime."]]))
	if seawall_is_out_of_earshot():
		return StoryBeat.new(_lines([
			[HEX, "My bench radio keeps catching something from out past the wall. Same carrier, every night. It's looking for you."],
			[HEX, "Your barge can't hear it. Let me fit a relay mast and it will."],
		]))
	if GameState.flag(JOB_7_TOLD) and not GameState.flag("ending_seen"):
		return StoryBeat.new(_lines([[HEX, "Don't look at me. Go and see Rui."]]))
	var any_job_open := GameState.jobs.values().any(func(progress: Dictionary) -> bool: return progress.get("state", "") == JobBook.OPEN)
	var nudge := "Your board's still got holes. The records name the places." if any_job_open \
		else "Bring me anything with a port on it."
	var saying: String = HEX_SAYINGS[GameState.day % HEX_SAYINGS.size()]
	return StoryBeat.new(_lines([[HEX, "Nothing on the bench. " + nudge], [HEX, saying]]))

# The dock regulars, who stop for a word when you walk past (ids are their spots on the quays). Each has a job of
# their own coming in Phase 8; what they say follows the story, latest news first:
# the ending, the koi, the finale told, the finale opened, their own job told, then everyday talk.
const PASSERBY_NAMES := {"courier": "Pell", "watcher": "Ines", "bo": "Old Bo", "regular": "Sefa", "yuki": YUKI}
const REGULAR_JOBS := {"regular": "job_2", "watcher": "job_3", "courier": "job_4", "bo": "job_6"}

static func passerby(id: String) -> Array:
	var who: String = PASSERBY_NAMES.get(id, "Local")
	var koi := GameState.flag("koi_released")
	var ending := GameState.flag("ending_seen")
	var finale_told := GameState.flag(JOB_7_TOLD)
	var finale_open := JobBook.state(GameState.jobs, "job_7") != JobBook.NOT_OFFERED
	var own_job_told := JobBook.state(GameState.jobs, REGULAR_JOBS.get(id, "")) == JobBook.TOLD
	match id:
		"courier":
			if koi:
				return _lines([[who, "Took the long way round tonight, past the shrine. Lights in the water. Nearly dropped a whole order."]])
			if finale_told:
				return _lines([[who, "Every door on my round today, the same name. Mei Rui. Like they'd all been waiting to say it."]])
			if own_job_told:
				return _lines([[who, "Took the shrine flowers down with a note back this year. First time in thirty that anyone's answered the sender."]])
			return _lines([[who, "Thirty drops tonight and every lift in Upper Halcyon is out. They never take the stairs down here, you know."],
				[who, "Rui's broth, though. I'd climb for that."]])
		"watcher":
			if koi:
				return _lines([[who, "I've watched this canal every night since the flood. Tonight it watched me back."]])
			if finale_told:
				return _lines([[who, "Thirty years they called it an accident. The water knew better. So did Joon."]])
			if finale_open:
				return _lines([[who, "Hex has the lights on all night now. Whatever you're fishing up, it's keeping her busy."]])
			if own_job_told:
				return _lines([[who, "Joon saw it coming, four hours early. I might stop checking the water every night. Every other, maybe."]])
			return _lines([[who, "The water's higher than yesterday. It's always higher than yesterday."],
				[who, "Don't mind me. I just like to know where it is."]])
		"bo":
			if ending:
				return _lines([[who, "Mei Rui rang the bell. I was eight. I walked uphill holding my sister's hand the whole way."],
					[who, "Glad somebody finally said it out loud."]])
			if finale_told:
				return _lines([[who, "Folk keep stopping at the old shrine today. Haven't seen that since I was a boy."]])
			if own_job_told:
				return _lines([[who, "Mariana read the tides again last night. Rui says she hates it. She hums along."]])
			if GameState.species_caught() >= 5:
				return _lines([[who, "Five kinds already? I've been fishing off this quay forty years and I've only met three."]])
			return _lines([[who, BO_ON_THE_DRAIN],
				[who, "Day fish and night fish. Never the same. Like people."]])
		"regular":
			if ending:
				return _lines([[who, "Third bowl, and Rui gave me the fourth for nothing. Something's lifted off her."]])
			if koi:
				return _lines([[who, "Rui shut the stall for an hour last night and just stood by the canal. Never seen her do that."]])
			if finale_told:
				return _lines([[who, "Rui's been quiet all evening. Go on. She's waiting on something, and I think it's you."]])
			if own_job_told:
				return _lines([[who, "Dad won that scooter. Twenty-two fifty-eight, the log says. I'm having it framed for Rui's stall."]])
			return _lines([[who, "Third bowl. Don't tell my foreman."],
				[who, "The cat's called Sluice. Don't wake her, she bites."]])
	return _lines([[who, "Rain again."]])
