AMIBERRY 5.7.4 for the Pandory DX  (Amiga emulator; upstream: https://github.com/BlitterStudio/amiberry)

YOU MUST ADD
  Kickstart ROMs (not included, from your own Amiga):  <card>/roms_pandory/bios/
  Games: disks (ADF/ADZ/DMS), hard files, CD images and WHDLoad games:  <card>/roms_pandory/amiga/
  The free AROS ROM is included in roms_pandory/bios/ and is used when no Kickstart is there; it runs many games but not all.
  (The launcher writes these two folders into conf/amiberry.conf at every start.)

START
  Start "amiberry" from the front end (roms_pandory/scripts/amiberry.sh). The quick-start screen opens first.

CONTROLS (cabinet)
  Player 1: arrows + A B C D E F.   Player 2: PageUp/PageDown/Home/End = up/down/left/right, K L M N O P.
  In a game, Player 1 is Amiga joystick port 1 and Player 2 is port 0 (the usual Amiga setup).
  Start 1 / Start 2 (a tap): Space / Return on the Amiga keyboard (and the CD32 pad's Play).
  Start 1 + Start 2 together: open / close the Amiberry menu.
  Select (I / 9): the on-screen keyboard (the joystick moves, button 1 types).
  In the menu: A / K = Enter, B / L = Escape (resume), arrows move. Choose "Quit" in the menu to leave.
  Mouse: when an Amiga port is set to a mouse, that player's joystick moves the pointer, button 1 (A / K) is the left mouse button and
  button 2 (B / L) the right one. In most one-player games port 0 is the mouse, so Player 2's controls work it: press K to get past an
  intro that waits for a mouse click. A USB mouse works at the same time.
  Two mice (two-player Lemmings): menu > Input, set port 1 to "Second mouse (stick)"; Player 1's joystick moves it.
  Two joysticks: menu > Input, set port 0 to "Player 2 joystick (cabinet)". The mouse is then off.
  Buttons never type letters.
  Buttons not listed do nothing.

GAME NOTES
  A black screen after start can mean the game needs another Amiga model: Chaos Engine 2 does not start on an A500 (Kickstart 1.3); choose an
  A600 or A1200 in the menu (Quickstart).
  Some games need real keys: Pinball Dreams chooses its table with F1-F4. The on-screen keyboard (Select) has them; a USB keyboard is easier.
  IPF disk images work. Some games ignore the second drive and ask for disk 2 in the first (Shadow of the Beast): change it in the menu
  (Floppy drives). Disks load at the speed of a real Amiga: a still or black picture for half a minute can be normal.

SCREEN
  640x480: as upstream. 1280x720 or bigger: Auto scaling uses the largest whole-number, sharp (nearest) scale.
  A different scaling method chosen in the menu is kept.

SPEED
  The JIT is switched on by default for 68020 or better models (A1200, A3000/4000, CD32). A500/A600 (68000) cannot use it.
  Turn it off in menu > CPU > JIT if a game misbehaves.
- Frame skip: when a game runs late, the next picture is left out (never two in a row) so that game and sound keep their speed.
  AMIBERRY_FRAMESKIP=0 in the launcher (amiberry.sh) switches it off. AMIBERRY_PROFILE=1 there writes frame timing to amiberry.log.
- At an A1200's real speed the graphics chips are the load, not the processor: measured on the device, the JIT made no real difference in
  Banshee and Alien Breed 3D, and Agony ran a little faster without it.
- The picture is drawn and sent to the screen on two other processor cores. If a game's picture looks wrong, AMIBERRY_EARLY_DRAW=0 or
  AMIBERRY_DISPLAY_THREAD=0 in the launcher switches one or the other off (slower).

FILES IT CREATES (delete to reset): amiberry.log (the launcher's log; an empty file "nolog" stops it), conf/, nvram/,
  savestates/, screenshots/.
libs/ holds SDL2_image for the Pandora Box DX 1.1, which does not have it. Every other box uses its own.

LICENCE: GPL-3.0 (see LICENSE.txt). Built with GCC 13.3 against the device's glibc 2.26 and SDL 2.0.7; libstdc++ is linked in.
