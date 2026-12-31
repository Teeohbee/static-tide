# Static Tide

A small, cosy cyberpunk salvage game. Home is a rooftop above the flood in the Saltlight Ward, where it hardly ever stops
raining: Auntie Rui's bar, Hex's workshop, a few neighbours, and your tug moored at the edge. Take the tug out at night to
haul up what the water kept.

Built with Godot 4.8 for SteamOS, controller first. It takes about two hours to find everything, and there's no ending.

## Download

Get it from [the latest release](https://github.com/Teeohbee/static-tide/releases/latest). There's nothing to install.

- **Windows:** `StaticTide.exe`. Windows may warn that it doesn't know the app: choose "More info", then "Run anyway".
- **Mac:** `StaticTide-macOS.zip`, for Apple and Intel Macs. macOS blocks it the first time: open it once, then go to System
  Settings, Privacy & Security, and choose "Open Anyway".
- **Linux:** `StaticTide.x86_64`.

The warnings are because the app isn't signed by a registered developer.

## How it plays

1. **Sail out** from Home. It's always dusk when you leave, and the sea follows the day's weather.
2. **Look for still water** with the lamp, and stop over it.
3. **Haul.** Lower the hook, then steer the load up through the gaps. Knocks cost some of its worth.
4. **Head for the flashing buoy** when the hold's full or you've had enough. You wake at Home with your finds on deck.
5. **Sell to Hex**, give back what the neighbours lost, and spend the money on the tug.

Storms are rough but never cost you anything. Leaving a night partway puts you back at dusk with nothing.

The game saves after every sale, purchase, conversation and night out, to
`~/.local/share/godot/app_userdata/Static Tide/save.json` on Linux,
`%APPDATA%\Godot\app_userdata\Static Tide\save.json` on Windows and
`~/Library/Application Support/Godot/app_userdata/Static Tide/save.json` on a Mac.

## Controls

| | Controller | Keyboard |
|---|---|---|
| Walk | Left stick or D-pad | WASD or arrow keys |
| Jog | Hold RT or R1 | Hold Shift |
| Look round | Right stick | Q / E, Page Up / Page Down |
| First person (on foot, standing still) | Press the right stick in | F |
| Talk / choose | A | Space or Enter |
| Pick the next thing in reach | LB (L1) | C |
| Back | B | Backspace or B |
| Pause | Menu (Start) | Escape |
| Steer the tug | Left stick or D-pad, left and right | A / D or left / right |
| Throttle / astern | RT / LT | W / S or up / down |
| Sweep the lamp | Right stick | Q / E |
| Lower the hook, then lift | Hold A (or press it on and off: Settings, Controls, Winch) | Hold Space |
| Fill the screen with the sonar | LB (L1) | C |

## Development

    tools/setup.sh      # a new clone or worktree: installs gdUnit4 and builds the caches
    tests/lint.sh       # compile every script with the lint rules
    tests/run.sh        # all tests, headless

- [Development](docs/development.md): the tools, releases, and where things are in the code
- [Spec](docs/spec.md): what the game is and what it's for
- [Glossary](docs/GLOSSARY.md): its words
- [Decisions](docs/adr/): what was decided, and why

The sound and music are our own. Credits for the sources are in [audio/CREDITS.md](audio/CREDITS.md).
