/* SDL 2.0.7 compatibility for the Pandory DX (force-included with -include).
 * Amiberry 5.7.4 expects a few names from later SDL2 releases. */
#pragma once
#include <SDL.h>
#ifndef SDL_DISPLAYEVENT
/* SDL 2.0.9's display-change event. SDL 2.0.7 never sends it; the value only has to exist for "case" labels
 * in the GUI event loops, which ignore it. 0x150 is the number SDL 2.0.9 gave it. */
#define SDL_DISPLAYEVENT 0x150
#endif
#ifndef SDL_FALLTHROUGH
#define SDL_FALLTHROUGH __attribute__((fallthrough))
#endif
