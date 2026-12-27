# Static Tide: the game spec

Status: the design as decided on 2026-12-13, kept up to date as it's built. The whole loop is in the game: the days, the nights, all eight jobs, the finale and the epilogue. Words in **bold** on first use are defined in [GLOSSARY.md](GLOSSARY.md); the why behind the big calls is in [adr/](adr/).

**Changing:** the player now lives at **Home** and works out at sea ([ADR 0016](adr/0016-home-is-a-new-zone.md)). The ward's fishing, dives, jobs and ending below are **parked** until they move or are dropped.

This is the design and what it's for; [the README](../README.md) describes the game on `main`. Where a detail is still open it says so.

## The pitch

A cosy, finite detective fishing game. You live on a **barge** in Saltlight **Ward**, a flooded neon district where it hardly ever stops raining. By day you fish the canals and sell to Auntie Rui. By night you haul old data off the canal floor at the **terminal**, and the **records** you land, a letter, a filter log, a tram ticket, are how you solve small human mysteries for the people of the ward. Each one has a thread into the big one: thirty years ago **Axiom** flooded the ward to save **Upper Halcyon**, and someone knew.

- **Length:** 3-4 hours to the finale, then an epilogue. It ends.
- **Tone:** cosy with an undertow. Melancholy is welcome; dread and game-overs are not. Nothing supernatural.
- **Platform:** SteamOS (Steam Machine on a TV, Steam Deck), controller first.

## Pillars

1. **Home.** The barge and the ward are a place you come back to: the same regulars, the rain, the stall, your own boat getting better.
2. **Discovery.** You work out what happened from records you hauled yourself. Nobody tells you the answer; the **board** only tells you when you're wrong.
3. **Two trades, one line.** Fish by **day** (cover, money, the fish log), data by **night** (the real trade). You fish from the bow, in the world; you haul records at the terminal (ADR 0004) and salvage out at sea (ADR 0015).

## A day

| Part | What you do | The decision |
|---|---|---|
| **Day** | Roam the ward by boat and on foot. Fish from the bow, sell to Rui, buy upgrades, talk to regulars and passersby, read the day's messages | What to spend the day and the money on |
| **Dusk** | Sail the barge to tonight's **site**. The barge's location *is* the site. Or go out hauling from the cabin | **Which site, or the sea.** This is the decision that matters most |
| **Night** | At the terminal: one **dive**, two or three **hauls** with the **Signal trace**. The barge stays free to roam and fish before you sleep | How well you haul |
| **Night, out hauling** | Sail out over the drowned ward, find **still water**, and steer up to four things past the wreckage on the **deck sonar**. Home by daybreak, and Hex buys what you brought | How far to go, and what to risk on the way up |
| **Rest** | Sleep on the barge. The next day brings new messages and visitors | - |

Nights differ through new messages and visitors, weather and season, the state of the site (sites reveal more as you return) and story beats. The seasons and weather stay for mood.

## Fishing by day

Static Tide's reel stays: cast, hook, reel against the fish's run, keep the line under the red. You fish from the bow, in the world, full screen, with the camera following each beat (cast, float, fight, landing) and a slim instrument overlay ([ADR 0004](adr/0004-fishing-in-the-world-hauling-on-the-terminal.md)). The fish log, star ratings, records and Rui's stall stay. Fish are steady money, and fishing is also where players spend their time, so the moment gets the polish: fish with their own fights, a catch worth seeing. The bite says what has the bait before you set the hook: a light fish tugs, a heavy one drags the float under, a rare one circles.

## Diving by night

- **A night is one site and two or three hauls.** Each haul lands one record.
- **You don't know what's on the line until it surfaces.** The trace only reads the signal, faint, steady or dense, from how the record will pull. Its name comes after a quiet beat at the surface; a snapped line never gives it.
- **Haul skill decides how much of the record you get.** A clean haul lands it whole. A **messy haul** redacts some of its underlined words (`■■■■■`) until a later haul at the same site. A bad haul costs words or a catch, never the night or the save.
- **A site's pool holds four kinds of record:**

| Kind | What it is | Where it goes |
|---|---|---|
| Job record | Answers part of a live job | Its underlined words go to the bank; the **job book** ticks it off |
| **Salvage** | Ledgers, telemetry, caches | Sold to Hex: the night's income, better paid than fish |
| **Lore** | Noticeboards, notices, chat logs | Some words go to the bank as **decoys** for later boards; it seeds future jobs |
| **Junk** | Corrupt blocks | Nothing, or scrap |

- **Pity rule:** a site with an unfound job record lands one by its second haul, so tonight's choice is never wasted on bad luck.

## Jobs

- **A job is one small mystery for a client.** It spans **two to four nights and at least two sites**; no single site holds every word its board needs.
- **Records lead to sites.** A place named in a record points you at a site; your engine decides whether you can hold a night there (see Home and money). There are no quest markers: the **ship log** shows open blanks and the waters still holding something, and you choose.
- **Jobs overlap from the mid-game**, so one site can serve two jobs.
- **Job 1 is the tutorial:** two nights and two sites, three if a haul is messy or you choose the wrong site on night two. That's the lesson, not a failure.

### Words and the board

- Landing a record adds its underlined **words** to the **bank**: one bank shared by every job, each word tagged by kind (name, place, status, thing).
- A job's board is a few fill-in sentences. Each blank asks for one kind, so decoys are plausible but never absurd.
- The board is checked as a batch. A wrong batch says only "one of these is wrong", never which. You can try again.

### The ship log

Y opens the ship log: jobs, records and fish. A job's page says who asked, how many blanks of each kind are empty, which waters still hold something for it and the gear they need. It never gives an answer or names a record that hasn't come up. Landed records can be read again, and Y opens them over the board too, leaving the board as it was. One lead shows under the fish count on the HUD.

### Telling

**Always tell.** Solving is the payoff and the **client**'s reaction is the reward. There is no branching on what you tell; the scene plays, the job pays, and the client changes (new lines, sometimes a gift).

## Home and money

- **One persistent save.** Jobs in progress, the bank, home, upgrades, relationships and money all carry over. Nothing resets; it isn't a roguelite.
- **Upgrades do everything:** reach new sites (engine), reach deeper records (winch), bring more jobs (antenna), comfort (decor) and perks. Number upgrades are allowed. Every upgrade is drawn on the barge.
  - **Engine:** the rusty outboard holds a night in the canals and at the arcade; the rebuilt outboard holds against the sluice current at the Floodgate; the twin ion drives hold out on the open water at the Estuary Light. Any engine can sail anywhere and fish there by day.
  - **Winch:** each record lies at a depth (1 to 3). The hand winch reaches 1, the geared winch 2, the deep-line winch 3. Records out of reach never come up, and the pity rule only counts records in reach. Job records sit at depth 1, except two of job 5's at depth 2, so that job needs the geared winch.
  - **Antenna:** a relay call can need an antenna to reach the barge. The seawall's call, which offers job 8, needs the relay mast.
  - **Perks:** the reel (tension), rod (bites), cooler (space and price) and sonar. **Comfort:** cabin decor brings bites a little sooner. The tank is for watching.
- **Money comes from** fish sales by day, salvage by night, from the terminal or the sea, and job pay. A full hold pays more than a day's fish and less than any job. It buys home, access and upgrades.
- **Cut from the original game:** angler ranks (their perks became upgrades), Rui's order board and the aquarium tip jar.

## Regulars

Mostly roles, each with a small personal arc:

- **Rui** is home: the noodle stall, and she buys your fish.
- **Hex** upgrades the rig, reads data and buys salvage. Gives job 1.
- **Marta** brings paying jobs over the **relay**, from job 2.

The four passersby on the quays are dock regulars now: Pell the courier, Ines the canal watcher, Old Bo and Sefa the dock worker. Each is the client of a later job, and their lines follow the story: their own job told, the finale, the koi, the ending.

## The story

- Job 1, the unaddressed letter, is the first proof that Axiom silenced the ward on the night of the surge, and that someone inside tried to break the silence.
- Later jobs are small human mysteries, each with one thread into Axiom and the flood.
- The six TIDEWARDEN **shards** are records now. Three are the finale's evidence (job 7): Axiom ordered the sacrifice, Mei refused it, TIDEWARDEN archived it. Three carry the epilogue (job 8). Static Tide's existing ending (the Ghost Koi, the operator epilogue) closes the game. The finale is reached through jobs, not lucky casts.
- All eight jobs are in the game, and [lore.md](lore.md) sets out the story as it's told today. The plot outline was a draft and the story isn't final: it's due a rework, starting from lore.md.

## Presentation

- **Two visual languages, one boundary.** The game's UI uses the film-title look: bone-white type on near black, hard cut-corner panels. The terminal alone uses the green terminal look (IBM Plex Mono, CRT). They never mix on one screen element.
- **The terminal is a place.** Bring the barge to a stop and press A: the camera pushes into the screen and input hands over. B backs out.
- **Picture-in-picture.** Inside, the terminal is fullscreen with a live camera feed beside the trace: CAM 02 on the night rig at the stern. Day fishing isn't on the terminal (ADR 0004). Feed size, the push-in and how it reads on the Deck's 7-inch screen are to be iterated during the build.
- **Numbers show as figures:** credits and prices, fish weight and stars, line load and tension. How complete a record is shows as redactions, not a count.
- **Portraits** for the regulars, generated in code, in dialogue and on relay calls.

## Sound

Deadcast's cue manager comes across: named cues, pitch jitter, a voice pool, a repeat guard, a click on every button. Footsteps, engine, water lap and line sounds are added. Whether the generative score stays for music and ambience waits on Toby's ear test; CC0 samples are allowed.

## Controls

Every action has a gamepad binding and a keyboard mirror; the UI is driven by move, act (A) and back (B), never the mouse. Prompts show pad glyphs on a pad and keycaps on a keyboard.

## Not in this game

Deadcast's debt clock and pressure game-over, Axiom instalments, tension-versus-credits cards, the freezer market, the decrypt box, condition jobs, hostiles, the override combo, lures and rod traits.

## Open

- **Job 1:** Hex gives it and Marta starts from job 2, as built. Still open: whether naming Mei on the sluice roster is too early; whether Yuki's scene lands rather than wallows.
- **The story:** jobs 2 to 8 are built from the draft outline, and the story is due a rework.
- **The game's name.**
- **The score**, after the ear test.
