# Profile-guided build of Amiberry on the PC (no device needed)

`../pgo.sh gen` builds an instrumented Amiberry; `train.sh <name> "$(python3 scen.py scen/<name>.scn)" <seconds>` runs it headless under
qemu-user and *plays* a game from a scenario file (timed key presses, screenshots, a final `quit` that writes the profile);
`../pgo.sh use <gcda folder>` rebuilds optimized from that profile.

* `setup-games.sh` downloads the free/shareware games from Aminet and builds the boot/games volumes. The Kickstart is yours:
  symlink it as `$PGO_DIR/run/bios/kick31-a1200.zip` (read in place, never copied).
* `scen/gloom3.scn`: Gloom 3 demo: menu, one-player game, walk, turn, shoot for about 8 minutes (qemu runs the emulator at about 0.3x).
* Scenario files: `<sec> tap|hold KEY [ms]`, `every <from> <to> <step> tap|shot ...`, `<sec> shot`, `<sec> quit` (see the top of `scen.py`).
  Look at the screenshots (`sheet.py` makes a contact sheet) before trusting a scenario; PC samples (`pgo pc:` lines in the log) show whether the
  emulated CPU is in the game (RAM) or idle in ROM (`00f81476`).
* The hook that feeds the keys exists only in the instrumented build (`-DPANDORY_PGO_KEYS`).

What does not work under qemu-user, learned the hard way:
* The JIT hangs, so training runs the interpreter (`cachesize=0`). `-fprofile-partial-training` keeps the untrained JIT code at -O3.
* Host directories show up empty/nameless to the emulated Amiga: mount games and the boot volume as zips (zip volumes are read-only;
  logs go to a host dir mounted as DH2).
* Dir volumes need the Unix x bit on every file (the Amiga "execute" flag); a script on a volume only runs when it is a zip volume.
* The device's SDL asserts on quit with the dummy driver and the normal shutdown segfaults: the `quit` action writes the profile with
  `__gcov_dump()` and exits.
* Games that did not get going: Alien Breed 3D II TKG (waits forever for its screen-mode requester), Genetic Species demo, Gloom 1 demo
  (ends after the menu). Add them when someone finds how to drive them.
