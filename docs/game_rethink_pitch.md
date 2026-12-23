# Rethinking the loop: evaluation and pitch

Status: review and pitch only, nothing built. 2026-12-23, against `5ab01d9`. Spoils the current story.

**In short:** the game is two good halves that never need each other. In simulation, a player who never fishes by day finishes the story in the same 17.4 nights as one who fishes every day. The recommended fix is direction 1, **Leave It**: the wrecks you lift at night are the homes of the fish you catch by day, so every lift tells a story and changes the water.

- [Part 1: evaluation](#part-1-evaluation)
- [Part 2: three directions](#part-2-three-directions)
- [Comparison, recommendation and prototype](#comparison)

---

# Part 1: evaluation

## What I checked, and what I couldn't

| | How |
|---|---|
| **Ran** | The game's own reel, haul, economy and campaign simulators; the scripted player through the real ward from the title to the epilogue (18 nights, 47 catches, 39.8 minutes with every line skipped); stills of fishing by day and the ward by night. All in a scratch copy with its own saves |
| **Wrote** | A throwaway probe playing four simple reeling habits, 60 fights per fish, on each reel |
| **Read** | Fishing, fish data, clock, saves, upgrades, night hauls, menus, fish log, HUD and rumble code; the spec, lore, style guide and ADRs |
| **Couldn't test** | A pad in the hand, rumble, sound by ear, a Steam Deck, or fishing in real time. Simulated players have perfect discipline, so read their landing rates as "what the rules ask for", not "what people manage" |
| **Inferring** | Anything about how it *feels*: dullness, mood and pacing. I say what in the rules causes it |

## The loop today

1. **Morning, 07:00.** Steer to one of six spots. The day clock runs 11 game hours in 5.5 real minutes (`SECONDS_PER_HOUR := 30`), whether or not you're doing anything.
2. **Fish.** Cast, wait, hook, reel, card, repeat. Fish go in the cooler and the log.
3. **Sell** the cooler to Rui in one press. Buy bait or a better number. Give one fish a day for hearts.
4. **Dusk, 18:00.** The clock holds. Sail to a spot and moor: this picks tonight's site.
5. **Night.** Three hauls at the terminal, about eight seconds each. Records give words.
6. **Board.** Put words in blanks, solve the job, tell someone, get paid.
7. **Sleep.** Repeat until job 7, the Ghost Koi, the credits and job 8.

Steps 1 to 3 and steps 4 to 6 are separate games. They share a boat, a wallet and a sleep button.

## Casting and reeling, input by input

| Beat | Input | What the code does | The trouble |
|---|---|---|---|
| Aim | None | The float always goes straight off the bow (`Barge.cast_point`) | You can't choose where to fish |
| Cast | Hold A, let go | Power swings 0 to 1 and back at 1.25 a second. The rules say 10 to 20 m; on the water the float lands within a 1.5 m range, and past 60% power it goes no further | Nothing to aim for, and the number and picture disagree |
| Wait | Nothing | `randf_range(1.5, 4.5) * (1.15 - power * 0.3)` seconds | No lure work, nothing to read. Pressing A only scares the fish |
| Hook | A | A 1.1 s window. The first 40% starts the line slack | A reaction test, the same for every fish |
| Reel | Hold RT, R1 or A | Tension rises while held and falls 0.7 a second when released | See below |
| Steer | Left stick, left or right | Countering a run cuts its pull from 2.2x to 0.5x | Copy the arrow. One right answer, shown on screen |
| Lose it | - | "Snap" at full tension after 0.25 s | Costs nothing on free worms. That part already suits your brief |

**Why it's dull: it's a thermostat.** Let go at 75% tension, pick up again at 35%, never touch the stick:

| Habit | Ordinary fish, starter reel | Ordinary, best reel | Heavy, second reel |
|---|---|---|---|
| Hold and never let go | 0% | 46% | 0% |
| **Watch the bar, ignore the fish** | **100%, 9.8 s** | 100%, 4.8 s | 100%, 10.2 s |
| Watch the bar and steer | 100%, 8.1 s | 100%, 4.2 s | 100%, 9.5 s |
| Hold and steer, never let go | 9% | 91% | 0% |

- **The fish is optional.** Steering saves 1.7 seconds. Everything the fish does turns into the same bar, so the best strategy is to watch the arc rather than the water.
- **The best cast is the worst one.** With a Chrome Carp, a full-power cast saves 0.8 s of waiting and adds 5.3 s of reeling (4.9 to 10.2 s). It buys nothing else: `FishDb.pick` never looks at distance.
- **The trigger is analogue but doesn't matter.** Tension and line speed both scale by the same `reel` value, so half a pull is mostly the same thing at half speed. There's nothing to feather.
- **Upgrades remove the game.** By the best reel, holding the trigger and pointing the stick lands 91% of ordinary fish. You pay 1,150 credits to play less.
- **Rumble repeats the bar.** `strain` is held at tension times 0.6. It confirms what you can see and never tells you anything first.

The staging around it is good: the bite swirl, the hook kick, the rod bend and the lift onto the deck. The problem is the decision underneath.

## Where the parts fail to connect

- **Day doesn't feed night.** The "never fishes" campaign player skipped every day's fishing and catches only the one Ghost Koi the story demands. It told job 7 after 13.4 nights and finished after 17.4 with no wasted nights: identical to the player who fished five casts a day. Jobs pay 3,300 credits, enough for the 1,900 credits of gear the story needs.
- **Night doesn't feed day.** Not one of the 50 night records names a fish you can catch. No record unlocks a spot, bait or behaviour.
- **The shop sells smaller numbers.** Bites 12% sooner, tension 8% slower, prices 10% higher. Only the engine, winch, relay mast and second reel open anything new.
- **The people barely notice fish.** Catching five species earns one line, from Old Bo (`story/story.gd:208`). Hearts pay out bait, credits and chat.
- **The log is a receipt.** It shows a drawing, a habitat, a joke and a count *after* you no longer need them. Uncaught fish show "???", so it never suggests what to try next.
- **Dusk isn't the player's choice.** The code already holds dusk for you, but the day still runs out. That breaks your "no clock" rule, and the biggest number on the HUD is the time.
- **The calendar hides fish.** Five of 21 depend on season or weather. Sleet begins on day 22, but a clean run ends around day 18, before a Sleet Smelt can exist.

## Do fish really behave differently?

**In the numbers, yes. In the hands, barely.** There are six patterns: calm, darter, sulker, jumper, glitch and heavy. They change how long runs and rests last and how hard they pull. Jumpers and glitches add one twist each. But:

- No fish has a behaviour of its own: every `fight` block in `data/fish.json` holds only a pattern name.
- Runs pick a random direction, so there's nothing to learn about a species.
- The same bar-watching habit lands every ordinary pattern 100% of the time, in 7.7 to 13.0 seconds.
- Behaviour starts at the hook. Before it, every fish is a float and a timer.
- At noon, with no special weather or season, no spot offers more than three kinds, and five of the six offer two.

## What is the player working towards?

By night: eight jobs and an ending, clearly shown. By day: `FISH LOG 00/21` and a wallet. Everything costs 9,180 credits and a run earns about 6,200, so completing the shop is a grind the story never asks for. The daytime has a checklist rather than a goal.

## What the pictures already say

Set the current plot aside and look at the stills:

- **People stayed, and live well.** Washing, balcony gardens, soup, bread, someone in every other window. This isn't a ruin or a dystopia.
- **The water is full of things that used to matter.** A drowned arcade cabinet still says PLAY. A telly sits on a raft. All of it is 1974, patched with neon.
- **The bright city is close, and not looking.** A wall, a crowd, a big wheel, and adverts saying "Wear the evening" and "Pour another sunrise".
- **You're small and domestic.** One figure in flares, on a tug with a pot plant on the roof.

That suggests a story about **keeping, mending and letting go**. It doesn't suggest a conspiracy. The mood is a Sunday evening in a place that should have closed.

## Keep, rework, cut

| | What | Why |
|---|---|---|
| **Keep** | The ward, tug, cast, UI, sound and rumble cue systems | They already make one world |
| | Six spots and all 21 fish models | Enough. Several descriptions already say what a fish lives in: claw machines, coin trays, an outflow pipe |
| | `FishRises`, `BiteSwirl`, the rod poses and the catch lift | The start of a game you play by watching water |
| | Rules in nodeless classes, and the simulators | They make a rethink cheap to test |
| | Tiny losses; walking, docking, the tank | Right for the mood |
| **Rework** | `FishingSession` from the cast onward | The weakest part, and the one players repeat most |
| | The night haul | One-button timing: hold, release on amber. It's a second thermostat |
| | Fish log | Should be the plan as well as the record |
| | Upgrades | Should add abilities, not remove play |
| | Day and night | Two states the player switches. Light can drift for mood, with no rule attached |
| | Seasons and weather | Keep the look. Don't lock fish behind a date |
| **Cut** | HUD clock, day count and dusk deadline | Your rule |
| | Fill-in boards and the word bank | A third game, about reading, that uses neither fishing nor hauling |
| | Star ratings, comfort percentages, price multipliers | Bookkeeping without a decision |
| | Hearts as points, daily gift limit | A meter where a conversation should be |
| | Three hauls a night | An arbitrary constant (`HAULS_A_NIGHT`) with no reason in the world |

---

# Part 2: three directions

Shared by all three:

- **Day lasts until you end it. Night lasts until you tie up and sleep.** There's no countdown and nothing expires.
- **Losing a fish costs the bait on the hook.** Nothing else.
- **No tension bar.** You read the rod, the water, the winch sound and the rumble. An optional on-screen aid mirrors every rumble cue, because rumble can be off or absent.
- **Names are placeholders.** Each character is an existing model in a new role.
- **Effort** is a rough guess for one person at about eight hours a week, not a measured figure.

## Direction 1: Leave It

> Every wreck on the bottom is somebody's past and some fish's home, and you can't lift one without disturbing the other.

**Core idea: tending a place.** You change the water, and live with what you changed.

### Story

**You** inherit a salvage tug from your father, whom you hadn't spoken to in eleven years. **You fish here** because the boat is here, and because the log is half finished. He filled in the fish. He also marked six places on the chart, each with the same two words: *leave it*.

**In the water** is what the ward lost when it flooded: a jukebox, a payphone, a claw machine. Fish have moved into all of it.

**The question:** why did a man who spent his life lifting things out of the water start putting them back?

### Characters

| Who | Wants | Effect on play |
|---|---|---|
| **Oda** (Rui's model), runs the stall. Your father's closest friend | The water left alone. It feeds people | Turns your catch into bait, and tells you what a fish has been eating. Goes quiet when you empty a spot |
| **Wick** (Hex's model), mends machines at the fuel landing | The machines up, working, and used | Turns what you lift into new abilities for the tug. Always has a reason to lift the next one |
| **Perrin** (Old Bo's model), fishes the quay | One thing back: the jukebox from a dance hall that's gone | Gives you your first real choice, and the first person who changes their mind |

Nobody is right. Oda and Wick each give you something useful, so you feel both sides through play.

### How the story is told

- **Catches** carry traces: a token in a tetra's mouth, red paint on a pike's jaw.
- **Salvage** has one detail each: a number scratched in a payphone, a song still selected.
- **The log** has your father's notes, two or three lines a page, with room for yours. His handwriting gets kinder as he gets older.
- **Conversations** are three or four lines, prompted by what's on your deck.

### One day and night

You wake at the Sunken Arcade. Your father's page says: *Crane crab. Won't be pulled. Something down there it's fond of.* You cast near the shadow under the PLAY sign. Small gold fish scatter from the float: tetras, which means coins. You hook something that doesn't run, it just holds. You stop pulling. It lets go of whatever it had, and comes up curious.

The log now shows an outline: something tall, with glass. You could lift it tonight. You haven't caught the tetras yet, and they won't be here afterwards, so you stay a while.

Then you light the lamp, and it's night. Two lines go down from the stern. The thing is heavy and leans. You settle it, bring it up a little at a time, and a claw machine breaks the surface streaming water, with one light still on. There's a toy in the chute. Someone won it and never took it.

It fills the deck, so that's the night's one lift. You can fish a little, or sleep. In the morning the arcade water is quiet. By evening something new is there, small and pink, that you've never seen.

### Why each half needs the other

| | Story | Mechanics |
|---|---|---|
| **Night needs day** | You learn what a thing meant to the water before touching it | Fish tell you what is down there and where. No residents understood, no outline, no lift |
| **Day needs night** | The log can't be finished without knowing what he left | Lifting changes who lives at a spot. New fish and new tug abilities come only from the night |

### Why the switch matters without a timer

Lighting the lamp asks: **am I finished with this water as it is?** Lifting moves today's fish on. You can always wait, and you can always put an object back, at that spot or another. Fish follow their home. So the choice has weight but never traps you.

### Casting and reeling

| Beat | Input | Feel |
|---|---|---|
| **Look** | Right stick | Shadows and rises show where fish sit around the wreck |
| **Cast** | Left stick aims, squeeze RT to load, release to throw | Placement matters: beside cover, past it, or in the open. A gentle release lands quietly |
| **Work it** | Small left stick movements | Twitch, drag or keep still. Each species answers one of these |
| **Take** | Lift the left stick back | Taps are light ticks; the take is a slow, heavy pull |
| **Play it** | RT reels by how far you squeeze; left stick leans the rod | Fish move in a phrase: surge, turn, breathe. Give on the surge, gain on the breath |

The depth is **finding the phrase**. Each species has its own rhythm, so your hands learn it. In time, the winch sound settles and line comes in sweetly. Out of time, the fish takes a few metres and the phrase starts again. A fish leaves only if you give it slack for several seconds.

### How hauling feels different

| Fishing | Hauling |
|---|---|
| Alive, quick, answers back | Dead weight, slow, swings |
| One trigger and the rod | **Two triggers, one per winch line** |
| Listen, then respond | Balance, then wait |
| Light ticks | Low, long rumble that fades as it steadies |

L2 lifts the left line, R2 the right. Lift unevenly and it leans; wait and it settles. If it tips it sinks back into the silt, and you start from there. Each object has one quirk: the jukebox is lopsided, the fridge fills with water and must drain.

This needs care. **Longer hauls and hold-to-descend have already been tried in this game and didn't add much.** One lift a night only works if the balancing is fun by itself, so the prototype tests it.

### Three fish

| Fish | Behaviour | What it says |
|---|---|---|
| **Crane Crab** | Never runs. Grips harder the more you pull; lets go when you stop | Holding on isn't the same as keeping |
| **Token Tetra** | A school. Reel softly after the first and others follow, up to five; reel hard and they scatter | Small things survive in numbers, in what we dropped |
| **Rustback Catfish** | Doesn't fight, just leaves, towing the tug in a slow circle. Lean with it until it's done | Older than the flood. The place belongs to it as well |

### Goals

- **Tonight:** understand one wreck well enough to lift it, or decide not to.
- **The next few:** fill a spot's page: who lives here, what they live in, who comes after. Gain an ability, such as a lamp that draws night fish or a quieter line.
- **The whole game:** the six marked places, and why he left them.

### Ending

The sixth mark is the kitchen of the flat you grew up in. The door frame still has your heights pencilled on it. **Old Halcyon**, the huge half-blind gold grouper, lives behind it. He found this years ago, and left it. There's a page about it, addressed to you and never sent.

You lift it or you leave it. Either way you write the last line of the log yourself, and the credits roll. Neither is the good ending.

**Afterwards** the log is yours. Objects can be set down anywhere, and fish follow, so the ward's water becomes something you arrange. Some combinations bring in fish he never wrote down.

### Shop and log

- **Oda** trades fish for bait. What you catch decides what you can attract. Credits stay as small change for bait and decor.
- **Wick** trades parts, not money, for abilities. No percentages.
- **The log is the map and the to-do list:** residents, an outline that fills in, and your father's hints.

### Cost

| | |
|---|---|
| **Reuses** | All six spots, 21 fish, the cast, `FishRises`, `BiteSwirl`, the tank, night rig, log pages, menus, saves and ambience. The period kit already has a telly, payphone, jukebox, clock and arcade cabinet |
| **Needs** | A new fishing session, a two-line haul in the world (this replaces half of ADR 0004), a `home` for each fish instead of a spot, about 12 objects and their text, and a new story |
| **New art** | The door frame, a few liftable objects not in the kit, and wet or silted versions. Fish shadows if the current rise shape isn't enough |
| **Effort** | 3 to 4 months. Largest part: making fishing feel right |
| **Biggest risk** | The before and after is too subtle, so lifting feels like swapping a table of fish. Each lift must change the water visibly |

## Direction 2: Sign-Off

> Fish hum with whatever they live beside, and at night you tune those notes to find the machine still making them.

**Core idea: listening.** You learn the ward by ear and by hand.

### Story

**You** are a relief engineer, sent to switch off the old transmitter at the Estuary Light. **You fish** because fish near a live machine pick up its hum, and that's the only way left to trace the wiring.

**In the water** are speakers, relays and tape machines, still running. Every night a voice reads the tide times, then says goodnight to people by name.

**The question:** on your third night it says goodnight to you. You haven't told anyone your name. Who is it?

### Characters

| Who | Wants | Effect on play |
|---|---|---|
| **Ansel** (Pell's model), delivers post by hand | The voice kept on. It says goodnight to someone Ansel lost | Brings word of who is still listening, which points to the next machine |
| **Tove** (Ines's model), watches the water at night | To sleep. The hum has kept her up for years | Tells you where it's loudest. Each machine you quieten changes what she says |
| **The voice** (portrait only) | To finish the list | Its nightly reading is your forecast: what's near, and where |

### How the story is told

Catches add a note to a chord. Salvage is tape: ten seconds each, never more. The log is a frequency chart that turns into a list of names. People talk about what they heard last night.

### One day and night

At the Storm Drain an eel makes your line buzz: a low note, slightly sharp. The log pins it. A gar gives a second. Two notes make a direction. You light the lamp, and the radio comes up out of static. You lower the line and turn the stick. The rumble throbs fast, then slower, then goes still: in tune. You raise it, keeping it still. It's a tape machine. A person coughs, laughs, says "sorry, again," and reads the tide. You play it to Ansel in the morning, who asks you to play it again.

### Why each half needs the other

- **Night needs day:** machines are silent on the dial until you've caught their notes.
- **Day needs night:** each recovered tape becomes a call you can play through the float, bringing fish that ignored you before. In the story, day has the listeners and night has the voice.

### Why the switch matters

You choose **how much to know before listening**. One note gives a wide, foggy search. Three give a clear one. Night is also the only time the voice reads, and you choose when to hear the next one.

### Casting and reeling

Left stick casts, and the float acts as an ear: move it and the hum grows or fades. RT reels. Each fish pulses in rumble and sound, and you squeeze **between** pulses, like breathing with someone. Match several and the two sounds lock together and the line comes free. Miss, and it simply drifts out of phase.

**Hauling** has no fight. Both sticks hold two tones together while the winch turns by itself. Fishing is a rhythm; hauling is stillness.

### Three fish

| Fish | Behaviour | What it says |
|---|---|---|
| **Static Eel** | Its pulse cuts out just before it turns. The silence is the warning | Missing sound carries meaning too |
| **Thunder Gar** | Hums B flat (its description already says so). Counts beats, then goes on the fourth | The city's noise has become its nature |
| **Lantern Jelly** | No pull at all. Lift only as the swell lifts, or it slips through | Some things can only be accompanied |

### Goals, ending and afterwards

- **Tonight:** find one machine. **The next few:** complete a spot's chord. **The whole game:** trace the voice.
- **Ending:** the voice belongs to the engineer who trained you. They recorded years of goodnights before they died, and put you on the list because they'd asked for you as their relief. You had turned the job down. You read the final sign-off yourself, or you leave the tapes running.
- **Afterwards** you can broadcast. The chords you've collected become the ward's night music, and what you play decides what comes to the boat.

### Shop, log and cost

| | |
|---|---|
| **Shop** | Sells valves, wire and float parts that let you hear wider, lower or further. Fish pay for them |
| **Log** | A chord chart per spot. Gaps are audible as well as visible |
| **Reuses** | The code-made score and sound kit, haptics, the terminal and its look, the relay, the estuary light, portraits |
| **Needs** | A tone system, tuning haul, about 12 tapes, voice (recorded or text over tones), full visual equivalents for sound and rumble |
| **New art** | Little: a few tape machines and speakers |
| **Effort** | 4 to 5 months, with sound taking much of it |
| **Biggest risk** | It depends on audio and rumble quality. On a handheld with the sound off, or a pad with crude motors, the core may vanish |

## Direction 3: A Place Laid

> You fish for supper by day, and by night one guest comes aboard to help you raise something they lost.

**Core idea: company.** The loop is about who you spend the evening with.

### Story

**You** answered an advert for a boat with a kitchen. **You fish** because people here still expect supper on it. The first evening you find the table already laid for two, and nobody will sit in the second chair.

**In the water** is one thing for each person: a wedding clock, a till, a child's bicycle. **The question:** who is the second place for?

### Characters

| Who | Wants | Effect on play |
|---|---|---|
| **Bram** (Sefa's model), dock worker, always hungry | His parents' shop clock, though he says it's for the brass | Pulls hard and early. Good with heavy things, poor with fragile ones |
| **Lio** (Yuki's model), feeds the koi, eats little | A tin she put in the water on purpose | Slow and exact. Asks you to stop halfway |
| **Oda** (Rui's model), cooked on this boat once | Nothing, she says | Teaches dishes. Won't come aboard until late in the game |

### How the story is told

A catch is a dish, and a dish is a memory: "we had this when the power went." Salvage sits on the table while someone looks at it. The log is a recipe book with notes on who ate what. Conversations happen over the line, in pauses in the haul, two or three lines at a time.

### One day and night

Bram mentions carp, the way his mum did it. Carp sip and wait, so you spend a slow afternoon at the Market Dock. You ring the bell, which makes it evening, and he comes aboard with his own chopsticks. You eat. You moor where the shop was. He takes one line and you take the other: he pulls, you answer, and gradually you're pulling together. The clock comes up. It stopped years *after* the flood: somebody had been winding it underwater, or it had been dry far longer than he was told. He doesn't mention the brass.

### Why each half needs the other

- **Night needs day:** the dish decides who comes, and the guest decides what you can raise.
- **Day needs night:** what a guest remembers tells you about a fish, a place or a dish you didn't know. In the story, day is work and night is why you do it.

### Why the switch matters

Ringing the bell means **choosing tonight's company with what you've caught**. You can hold out for the fish somebody loves, or cook what you have and see who turns up.

### Casting and reeling

As direction 1, with less placement and more patience: a loose wrist cast, a soft hold, and reeling in long and short pulls. Each fish has a manner, like a guest. **Hauling is a duet:** you feel your guest's pull in the rumble and answer on your trigger. Each guest has a tempo, and it changes when they're upset.

### Three fish

| Fish | Behaviour | What it says |
|---|---|---|
| **Chrome Carp** | Sips four or five times before it takes. Strike early and it only moves off | Hospitality takes time |
| **Cablejaw Pike** | Chews when the line stops. Keep it moving, even slowly | It's been cut off before |
| **Skyline Mackerel** | Always leaps towards the bright city. Lean that way and it tires happily | Everyone here has looked over that wall |

### Goals, ending and afterwards

- **Tonight:** feed one person. **The next few:** learn what they lost. **The whole game:** fill the second chair.
- **Ending:** the place was for the last cook's partner, who went to the bright city for one night and stayed. They're alive. One lit window across the water goes out when your lamp does. You row supper over. They come, or they don't, and you lay the table again.
- **Afterwards** people come back in new pairs, and old dishes bring new conversations.

### Shop, log and cost

| | |
|---|---|
| **Shop** | Ingredients and kitchenware, which open dishes. Selling fish is what you do with what you don't cook |
| **Log** | A recipe book: dish, fish, who loved it, what they said |
| **Reuses** | The cast at its fullest, portraits, dialogue, gifts and tastes, the tug, the city skyline |
| **Needs** | A duet haul, cooking (choose, don't simulate), much more dialogue, guest behaviour aboard |
| **New art** | Seated and hauling poses for each guest, a table, dishes, objects. The most of the three |
| **Effort** | 5 to 6 months, much of it writing and staging |
| **Biggest risk** | It's a content game. Once a guest's lines run out, so does the reason to invite them |

---

# Comparison

| | 1. Leave It | 2. Sign-Off | 3. A Place Laid |
|---|---|---|---|
| Core | Tending a place | Listening | Company |
| Fixes casting and reeling | Strongly: placement and phrase | Strongly, if you can feel it | Partly |
| Fixes fish behaviour | **Strongest:** home explains habit | Strong, but through one sense | Good, less connected |
| Fixes goals | Strong: spots, log, six marks | Strong mystery, thinner middle | Strong with people, weak alone |
| Day and night depend on each other | **Changes the world both ways** | Unlocks both ways | Mostly day feeds night |
| Suits what's drawn | Very well | Well | Very well |
| Works after the ending | **Yes: rearranging is a system** | Somewhat | Only with more writing |
| New art | Some | Least | Most |
| Effort | **3 to 4 months** | 4 to 5 | 5 to 6 |

## Recommendation: Leave It

- **It repairs your three weakest areas with one rule:** a fish lives in a thing. That gives fish their behaviour, casting its target, and the log its purpose.
- **It gives day and night a real relationship.** Each changes the other, and you can see it.
- **Its depth comes from rearranging what you have.** Twelve objects and 21 fish can combine. Twelve guests can't.
- **Your game is halfway there.** The crab already lives in the claw machine. The data just doesn't know it.

Borrow one thing from Sign-Off: the pulse you reel between. Don't merge in any more than that.

## The smallest prototype

**One spot, one wreck, three fish, one lift.** The Sunken Arcade, on a throwaway branch, with no story, shop or saves.

1. **The reel first, alone.** Aimed cast, no tension bar, and two fish that need opposite hands: Crane Crab (stop pulling) and Token Tetra (reel softly). If this isn't good, stop here: nothing else in the pitch rescues it.
2. **One two-trigger lift** of the arcade cabinet, about a minute.
3. **The same spot afterwards:** crab and tetras gone, visibly different water, Pixel Guppies in.

Play it for twenty minutes on the TV with a pad. It passes if:

- You can tell the crab from the tetras **with your eyes shut**.
- You cast again when you had no reason to.
- You **hesitated before lifting**. This is the most important one. If you didn't, the core idea has failed, whatever else works.

If only the lift is dull, shorten it to ten seconds and keep the direction. The lift can be brief. The change it makes can't be.

My guess is two or three weekends, most of it on step 1.
