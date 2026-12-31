# Static Tide: the game spec

What the game is and what it's for. [The README](../README.md) says how it plays, and [Development](development.md) where things are. Words in **bold** on first use are defined in [GLOSSARY.md](GLOSSARY.md); the why behind the big calls is in [adr/](adr/), above all [0019](adr/0019-a-small-finished-game.md).

## The pitch

A small, cosy salvage game. You live on a rooftop above a flooded neon ward where it hardly ever stops raining. At night you take your tug out over the drowned streets, look for **still water** and haul up what's under it. By day you're home: sell to Hex, look after the tug, and talk to the neighbours.

- **Length:** about two hours finds everything. No ending; the loop carries on.
- **Tone:** cosy with an undertow. Melancholy is welcome; dread and game-overs are not. Nothing supernatural.
- **Platform:** SteamOS (Steam Machine on a TV, Steam Deck), controller first.

## Pillars

1. **Home.** One rooftop you come back to: the same neighbours, the rain, the bar, your own boat getting better. Views and warmth come before things to do ([ADR 0016](adr/0016-home-is-a-new-zone.md)).
2. **Hauling.** Going out in the dark for something you can't see, and the care it takes to bring it up whole ([ADR 0015](adr/0015-sail-out-to-haul-salvage.md)).
3. **Progress shows in the place.** What you return stays beside its owner, and mended signs light the roof. No log, quest list or collection menu.

## The loop

| Part | What you do | The decision |
|---|---|---|
| **Day** | On foot at Home. Sell to Hex, give back what neighbours lost, buy work on the tug, talk. The clock stands still | What to spend the money on |
| **Dusk** | Falls when you leave Hex after a sale or a mended sign, or when you head out | - |
| **Night** | Sail out over **Washline**, find still water, and steer up to a **hold**'s worth past the wreckage on the **deck sonar** | How far to go, and what to risk on the way up |
| **Morning** | You wake at Home with the night's finds on the tug's deck | - |

- A night has eight **finds** out there. Two are **lost things**: they can't be damaged or sold, and one you miss comes up another night.
- **Salvage** loses worth with each knock on the way up. A bad haul costs money, never the night or the save.
- Leaving a night partway puts you back at dusk with nothing.
- Kinds you haven't had yet come first, so the sea keeps showing you something new.

## Money

Selling salvage to Hex is the only income. It buys a faster engine, a bigger hold, a quicker winch that's kinder to knocks, and a lamp that reaches further; the Junk and Joy kiosk sells things for the tug's deck. Everything bought shows on the tug. Hex mends neon signs for nothing.

## Presentation

- **The world** is drawn in ink, 1974 with the tech bolted on later ([style guide](style-guide.md)).
- **The UI** is the film-title look: bone-white type on near black, one hot red, hard cut-corner panels. The deck sonar is an old amber screen, and the only one the game is played on.
- **Sound and music** are our own, made in code as it plays or shipped as finished files ([0020](adr/0020-finished-audio-files-can-ship.md)).

## Controls

Every action has a gamepad binding and a keyboard mirror; the UI is driven by move, act (A) and back (B), never the mouse. Prompts show pad glyphs on a pad and keycaps on a keyboard.
