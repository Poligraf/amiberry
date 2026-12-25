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

The JIT works under qemu-user and is trained by `bench/`. Earlier notes said it hangs there. Two things were behind that, both fixed:
* The JIT reaches the cycle countdown (`pissoff`) as `[regs, #offset]` with a 12-bit offset. It was a separate variable, and in the instrumented
  build the linker put it out of reach, so the JIT looped forever. It is a member of `regs` now, with a compile-time check.
* The directory of a 773-file zip volume was read one byte at a time, which took very long in an instrumented build (`src/archivers/zip/unzip.cpp`).

## Speed work and training from savestates: bench/

Work folder `BENCH_DIR` (not in git: it holds your savestates and game volumes): `vol/<game>.uae` (made by `mkg.sh`), `st/<game>.uss`,
`qb/qemu-arm` (qemu-user built with plugins, only for `bench.sh`), `libprof.so` (from `prof.c`), and copies of the scripts in `bench/`.

* `build.sh <src> <build>`: normal -O3 build with the test hook (`-DPANDORY_BENCH`, never shipped).
* `hash.sh <binary> <tag> <games>` and `cmp.sh <tagA> <tagB> <games>`: hash of the picture and of chip RAM for each of 250 frames. Two builds that
  emulate the same give the same lists; run it after every change of `custom.cpp`, `drawing.cpp`, `events.cpp` or `newcpu.cpp`.
* `bench.sh <build> <tag> <games>`: instructions per emulated frame; `comb.py` lists the functions. Counts, not Cortex-A7 time.
* `train-states.sh <instrumented binary> <frames> <games>`: plays from the savestates and writes the profiles, one folder per game;
  merge them with `gcov-tool merge`, then `../pgo.sh use`.
* To check a PGO build the same way, configure `build-pgo` again with `-DPANDORY_BENCH=ON` after `pgo.sh use`, and compare its hashes too.
* The hook runs every restored game at the A1200 quickstart's 14 MHz: a state saved at "max" speed makes results depend on the PC's timing.

What does not work under qemu-user, learned the hard way:
* Host directories show up empty/nameless to the emulated Amiga: mount games and the boot volume as zips (zip volumes are read-only;
  logs go to a host dir mounted as DH2).
* Dir volumes need the Unix x bit on every file (the Amiga "execute" flag); a script on a volume only runs when it is a zip volume.
* The device's SDL asserts on quit with the dummy driver and the normal shutdown segfaults: the `quit` action writes the profile with
  `__gcov_dump()` and exits.
* Games that did not get going: Alien Breed 3D II TKG (waits forever for its screen-mode requester), Genetic Species demo, Gloom 1 demo
  (ends after the menu). Add them when someone finds how to drive them.
