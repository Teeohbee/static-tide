# Finished audio files can ship

Status: accepted (2026-12-30).

Every sound used to be made in code as the game started, short enough to render without holding up the start. That rules out real instruments, recorded water and an engine you can listen to for minutes: the tug's was a one-second loop, and you could hear it come round.

Now a sound can be a finished file in `audio/`. We still make each one ourselves, from code, CC0 recordings and MIT licensed instruments. A cue names its files, and is played as before.

The alternatives were to keep making everything as the game starts, or to buy a sound library. The first is limited by how long a player will wait. The second is somebody else's work, with terms that seldom allow a public repo.

## Consequences

- Files are OGG, never MP3, which leaves a gap where a loop comes round.
- Everything in `audio/` has its source and licence in `audio/CREDITS.md`. MIT asks for its notice in every copy, so the licences are in the exported game too.
- The scripts that make the files are in `tools/audio/`, left out of the export. The soundfont is too big for git, so a note there says where to get it.
- Sounds already made in code stay that way until something better replaces them.
- The repo and the download grow by some 15 to 20 MB once all the sound and music is in.
