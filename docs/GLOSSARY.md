# Static Tide glossary

The words the game, the code and the plans use for its world and its loop. One word per thing; the words to avoid are listed so they don't creep back in.

## The world

**Ward**:
Saltlight Ward, the neon district that flooded. Home stands above it and what's left of it lies round about.
_Avoid_: Sump, city

**Home**:
The rooftop above the flood where the player lives between nights, on foot, with the tug moored alongside.
_Avoid_: hub, base

**Zone**:
A place the player lives in. Home is the only one. In code, it extends `Zone`.
_Avoid_: level, map

**Washline**:
The drowned streets west of Home where the tug goes hauling, and the cluster of roofs at the far end that gave them the name.

**Upper Halcyon**:
The dry district up the hill, where Axiom runs things and the flood was decided.
_Avoid_: the hill (fine in dialogue, not in docs)

**Axiom**:
The corporation behind Upper Halcyon. It ordered the flood.

**Barge**:
The player's boat, a tug named RHODA: how they leave Home, and what they fit upgrades to. Players see "tug"; the code says `Barge`.
_Avoid_: trawler, rig

**Regular**:
One of the six neighbours at Home, each with a name, a place on the roof and something they lost: Rui, Hex, Yuki, Pell, Ines
and Old Bo.
_Avoid_: NPC, villager

## The rhythm

**Day**:
The half of the calendar day spent at Home: talk, buy, rest. Its clock stands still until the player rests or casts off.

**Dusk**:
The moment between day and night. Casting off from Home starts it.

**Night**:
The half of the day out hauling.

**Rest**:
Sleeping, which ends the day at Home and starts the next morning.

## Hauling

**Haul**:
Lifting one find off the bottom, on the deck sonar. Also what a night brings home.
_Avoid_: catch, cast, dive

**Salvage**:
What a night brings up only to sell: a thing off the drowned streets, kept on the tug's deck until Hex buys it at a price set by
its condition.
_Avoid_: loot, treasure

**Lost thing**:
A find that belongs to a neighbour. It can't be damaged or sold, only given back. In code, a treasure.

**Find**:
Anything lying out there to haul: salvage or a lost thing. A night has eight.

**Night's hauling**:
One night out over Washline in the tug. It starts from the tug at Home and ends tied up at home.

**Still water**:
A smooth patch on the sea with something lying under it.

**Hold**:
The tug's room for what comes up: four things a night to begin with, six at most.

**Deck sonar**:
The screen, dials and levers the barge is steered and the winch is worked from out there.
_Avoid_: console
