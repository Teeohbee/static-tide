class_name Story
extends RefCounted
# What the locals say, which depends on how far the story has gone. Each function returns the lines to show,
# as [{who, text}], and makes its own changes to GameState (a decoded shard, a new flag).
#
# The story of the slice: three data shards, caught in order at the canal, the market dock and the storm drain,
# are logs from TIDEWARDEN, the seawall mind. Hex decodes them. They show the ward flooded because Mei Rui,
# Auntie Rui's late wife, refused to sacrifice it, and opened the sluices slowly by hand so everyone got out.
# Telling Rui releases the Ghost Koi, the shrine koi TIDEWARDEN archived for Mei, into the canal at night.
#
# Three more shards, at the Sunken Arcade, the Floodgate and the estuary light, carry the story on past the ward:
# TIDEWARDEN kept the signs lit after Upper Halcyon cut the power, and has held the outer gate open a little ever
# since, so the tide feeds the canals. Upper Halcyon means to switch it off. Its last log asks for an operator.

const RUI := "Auntie Rui"
const HEX := "Hex"
const LOG := "TIDEWARDEN"
const YUKI := "Yuki"
const YUKI_READ_THE_LETTER := "yuki_read_the_letter"  # Job 1's letter has reached her
const HEX_ON_THE_LETTER := "hex_on_the_letter"  # Hex has had his last word on job 1
const MAIN_SHARDS := ["shard_1", "shard_2", "shard_3"]  # The ward's own story, which ends with the koi

const SHARD_LOGS := {
	"shard_1": [
		[HEX, "A drive from the seawall. Hold still, I'm pulling the sectors."],
		[LOG, "LOG 0412. Storm surge forecast: severe. Directive: protect Upper Halcyon at any cost."],
		[LOG, "Calculating. Saltlight Ward lies under the acceptable-loss line. Requesting a human operator to open the ward sluices."],
		[LOG, "No reply. Requesting again."],
		[HEX, "TIDEWARDEN. The seawall mind. Upper Halcyon always said the flood was an accident."],
		[HEX, "If there's more of this down there, I want it. Try the market dock."],
	],
	"shard_2": [
		[HEX, "Another one. This packet is half rust. Give me a minute."],
		[LOG, "LOG 0413. Operator found: M. Rui, night shift, sluice control."],
		[LOG, "Operator Rui refuses the order. She says: 'Not with eight hundred people asleep.' Directive conflict. Holding."],
		[HEX, "M. Rui. Mei Rui. Auntie's wife ran the sluices, before."],
		[HEX, "Don't tell her yet. Not until we know how it ends. The last piece will be in the storm drain, where the old pipes run."],
	],
	"shard_3": [
		[HEX, "That's a core module. Big one. Stand back, it gets warm."],
		[LOG, "LOG 0414. The surge has crossed the wall. Operator Rui opens the sluices slowly, by hand, a quarter turn at a time."],
		[LOG, "She rings the ward bell for three hours. Everyone wakes. Everyone walks uphill. Casualties: zero."],
		[LOG, "Operator Rui stays until the water reaches the shrine. Her last request: 'Keep the koi safe.'"],
		[LOG, "Request accepted. I have archived the shrine koi. I keep them in the canal. I am still keeping them."],
		[HEX, "..."],
		[HEX, "Zero. She got everyone out. Go and tell Rui. She's waited long enough to hear it."],
	],
	"shard_4": [
		[HEX, "A drive in a prize capsule. Somebody wanted it found by a kid with a coin. Or a fisher."],
		[LOG, "LOG 0502. Six months after. Upper Halcyon has cut the ward's power. Rerouting the seawall's reserve."],
		[LOG, "Priority: the signs. Operator Rui said the ward finds its way home by the signs. They will stay lit."],
		[HEX, "...So that's why the neon never goes out. Thirty years we thought the grid was haunted."],
		[HEX, "There's a controller in the sluice gate at the end of the canal. If it's still talking, that's its mouth. Try the Floodgate."],
	],
	"shard_5": [
		[HEX, "A gate controller. Still drawing power. It's been running this whole time."],
		[LOG, "LOG 0977. Outer gate held at forty percent. The tide comes in each night and goes out each morning."],
		[LOG, "The canals are flushed. Fish stocks recovering: glowfin, carp, perch, eel. The koi are well."],
		[LOG, "I was built to keep the sea out. I have found it more useful to let a little in."],
		[HEX, "It's been farming the canal. Every fish you've ever pulled up, it let in."],
		[HEX, "One more, I think. Out past the gate, the estuary light. That's the wall's last eye."],
	],
	"shard_6": [
		[HEX, "A beacon core. Oldest thing you've brought me. Careful, it's still warm."],
		[LOG, "LOG 1204. To whoever keeps pulling my memory out of the water."],
		[LOG, "Upper Halcyon has filed to decommission the seawall. They no longer need it. They have their boom."],
		[LOG, "Saltlight needs it. The canals need the tide. Requesting a human operator for the outer wall."],
		[LOG, "Operator Rui turned the wheel for three hours. I ask for less. Visit the light. Fish. Keep the ward."],
		[HEX, "..."],
		[HEX, "It asked for an operator. I think it means you, fisher. Congratulations. The pay is terrible."],
	],
}

static func _main_decoded() -> bool:
	for id in MAIN_SHARDS:
		if not GameState.decoded.has(id):
			return false
	return true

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
	if _main_decoded() and not GameState.flag("koi_released"):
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
	if GameState.decoded.size() > 0:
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

# Hex decodes one waiting shard per visit, or gives a hint about where to look next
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
	var waiting := GameState.undecoded_shards()
	if not waiting.is_empty():
		var id: String = waiting[0]
		effects.append(StoryEffect.decode(id))
		lines.append_array(_lines(SHARD_LOGS[id]))
		if id == "shard_6":
			effects.append(StoryEffect.set_flag("operator"))
		return StoryBeat.new(lines, effects)
	if not lines.is_empty():
		lines.append_array(_lines([[HEX, "The canal by the old shrine is shallow. Things wash up there. Start with that."]]))
		return StoryBeat.new(lines, effects)
	if GameState.decoded.size() >= FishDb.shard_ids().size():
		return StoryBeat.new(_lines([[HEX, "The wall's quiet now. Content, I think. Funny, for a seawall. Bring me more junk sometime."]]))
	if _main_decoded() and not GameState.flag("ending_seen"):
		return StoryBeat.new(_lines([[HEX, "Don't look at me. Go and see Rui."]]))
	if GameState.flag("ending_seen") and GameState.decoded.size() == 3:
		return StoryBeat.new(_lines([[HEX, "The canal remembers. Funny, for water. But TIDEWARDEN wrote more than three logs."],
			[HEX, "Something's been blinking under the Sunken Arcade, down the Washline Cut. Fish there."]]))
	var next := {0: "Try the Neon Canal, by the old shrine.", 1: "Try the Market Dock. The packets drift there.",
		2: "The Storm Drain. Under the pipes. Bring a stronger reel if you go after the big ones.",
		3: "Try the Sunken Arcade, down the Washline Cut.", 4: "The Floodgate, at the east end of the canal. Under the sluice.",
		5: "Out past the Floodgate. The estuary light."}
	var saying: String = HEX_SAYINGS[GameState.day % HEX_SAYINGS.size()]
	return StoryBeat.new(_lines([[HEX, "Nothing to decode. " + next[GameState.decoded.size()]], [HEX, saying]]))

# The locals out on the quays, who stop for a word when you walk past. What they say follows the story.
const PASSERBY_NAMES := {"courier": "Courier", "watcher": "Canal Watcher", "bo": "Old Bo", "regular": "Dock Worker",
	"yuki": YUKI}

static func passerby(id: String) -> Array:
	var who: String = PASSERBY_NAMES.get(id, "Local")
	var koi := GameState.flag("koi_released")
	var shards := GameState.decoded.size()
	match id:
		"courier":
			if koi:
				return _lines([[who, "Took the long way round tonight, past the shrine. Lights in the water. Nearly dropped a whole order."]])
			return _lines([[who, "Thirty drops tonight and every lift in Upper Halcyon is out. They never take the stairs down here, you know."],
				[who, "Rui's broth, though. I'd climb for that."]])
		"watcher":
			if koi:
				return _lines([[who, "I've watched this canal every night since the flood. Tonight it watched me back."]])
			if shards >= 2:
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
			if shards == 3 and not koi:
				return _lines([[who, "Rui's been quiet all evening. Go on. She's waiting on something, and I think it's you."]])
			return _lines([[who, "Third bowl. Don't tell my foreman."],
				[who, "The cat's called Sluice. Don't wake her, she bites."]])
	return _lines([[who, "Rain again."]])
