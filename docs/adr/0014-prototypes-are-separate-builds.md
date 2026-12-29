# Prototypes are separate builds, picked on a start screen

Status: ended (2026-12-29). The prototypes have been played and retired, so the start screen is gone and the game opens at Home.

Toby wants to play prototypes on the Steam Deck and Steam Machine without filling the Steam library, so Static Tide stays the only entry. It opens on a plain screen listing the main game and any prototypes. The game doesn't contain them: it asks steam-tools' launcher for one and quits, and the launcher runs that build and then starts the game again.

The alternatives were a Steam entry for each prototype, which clutters the library, and merging prototypes into the game behind a menu, which puts throwaway code in `main` and in every release.

What follows from it: each `proto/<name>` branch publishes its own prerelease, `proto-<name>`, on every push. It has its own `config/name`, so its saves and settings are separate. With no prototypes to offer, or run from source, the game skips the screen.
