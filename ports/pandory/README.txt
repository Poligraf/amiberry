AMIBERRY 5.7.4 for the Pandory DX  (Amiga emulator; upstream: https://github.com/BlitterStudio/amiberry)

YOU MUST ADD
  Kickstart ROMs (not included, from your own Amiga):  <card>/pandory/amiberry/kickstarts/
  Games / disks:  ADF/DMS disks in floppies/, hard files and folders in harddrives/, CD images in cdroms/,
  WHDLoad games in <card>/pandory/amiberry/  (see Amiberry's own documentation).
  Without a Kickstart file Amiberry falls back to the free AROS ROM, which runs many games but not all.

START
  Start "amiberry" from the front end (roms_pandory/scripts/amiberry.sh). The quick-start screen opens first.

CONTROLS (cabinet)
  Player 1: arrows + A B C D E F.   Player 2: PageUp/PageDown/Home/End = up/down/left/right, K L M N O P.
  In a game, Player 1 is Amiga joystick port 1 and Player 2 is port 0 (the usual Amiga setup).
  Start 1 / Start 2 (a tap): Space / Return on the Amiga keyboard (and the CD32 pad's Play).
  Start 1 + Start 2 together: open / close the Amiberry menu.
  Select (I / 9): the on-screen keyboard (the joystick moves, button 1 types).
  In the menu: A / K = Enter, B / L = Escape (resume), arrows move. Choose "Quit" in the menu to leave.
  Buttons not listed do nothing.

SCREEN
  640x480: as upstream. 1280x720 or bigger: Auto scaling uses the largest whole-number, sharp (nearest) scale.
  A different scaling method chosen in the menu is kept.

SPEED
  The JIT is switched on by default for 68020 or better models (A1200, A3000/4000, CD32). A500/A600 (68000) cannot use it.
  Turn it off in menu > CPU > JIT if a game misbehaves.

FILES IT CREATES (delete to reset): amiberry.log (the launcher's log; an empty file "nolog" stops it), conf/, nvram/,
  savestates/, screenshots/.

LICENCE: GPL-3.0 (see LICENSE.txt). Built with GCC 13.3 against the device's glibc 2.26 and SDL 2.0.7; libstdc++ is linked in.
