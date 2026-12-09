# Building Minstrel's music data

`Data.lua` is generated. Don't edit it by hand: rebuild it from the game's own tables.

1. Export these WoW Forever client tables to CSV into one folder (wago.tools works):
   `AreaTable`, `ZoneMusic`, `SoundKitEntry`, `ZoneIntroMusicTable`, `WMOAreaTable`.
2. Add the community `listfile.csv` (`fileID;path` per line) to the same folder, so tracks get
   names instead of `File 123456`.
3. Run `python3 tools/build_data.py <that folder>`, then `/reload` in game.

`track_lengths.csv` holds each track's length in seconds, measured from the exported music
files. Random play uses it to know when a song has ended. New tracks without a length still
play, but random play only moves on from them when the game reports the sound has stopped.

Only file IDs, names and lengths go into the addon. No audio and no game tables are shipped.
Notes on the rules behind the data (beta entries, duplicates, manual fixes) are in CLAUDE.md.

# Building the lore pages

The `Lore*.lua` files (except `Lore.lua`, which is hand-written) are generated from the text
files in `tools/lore/`. Edit the text, then run `python3 tools/lore/build_lore.py` and `/reload`.

- `@Place | sources` starts a place. The name must match what the game shows on the minimap.
- `- text` is a lore card, `* text` is a "Did you know?" card. ` // ` starts a new paragraph.
- `= Other Name` makes another place name show the same cards.
- Lines starting with `#` are comments.

A new `Lore<Name>.lua` file must also be added to `Minstrel.toc`.
