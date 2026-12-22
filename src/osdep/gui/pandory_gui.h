// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX: the cabinet's keys in every Amiberry menu and dialog (force-included into src/osdep/gui/*.cpp, CMakeLists.txt).
//   A / K = Enter, B / L = Escape (the menu's own "resume"), 1 + 2 together = Escape, a lone 1 or 2 does nothing.
// Wraps SDL_PollEvent, so each of the GUI's own event loops gets the same keys.
#pragma once
#include <SDL.h>
#include "pandory_keys.h"

static inline int pandory_gui_poll(SDL_Event* e)
{
	static bool latched = false;
	for (;;) {
		const int r = SDL_PollEvent(e);
		if (r <= 0 || (e->type != SDL_KEYDOWN && e->type != SDL_KEYUP))
			return r;
		const SDL_Scancode sc = e->key.keysym.scancode;
		const bool down = e->type == SDL_KEYDOWN;
		if (sc == SDL_SCANCODE_1 || sc == SDL_SCANCODE_2) {
			const Uint8* ks = SDL_GetKeyboardState(nullptr);
			if (!down) {
				pandory::ChordRelease(ks[SDL_SCANCODE_1] != 0, ks[SDL_SCANCODE_2] != 0, latched);
				continue;
			}
			const bool other = ks[sc == SDL_SCANCODE_1 ? SDL_SCANCODE_2 : SDL_SCANCODE_1] != 0;
			if (pandory::ChordDown(true, e->key.repeat != 0, other, latched)) {
				e->key.keysym.scancode = SDL_SCANCODE_ESCAPE;
				e->key.keysym.sym = SDLK_ESCAPE;
				SDL_Event up = *e;
				up.type = SDL_KEYUP;
				up.key.state = SDL_RELEASED;
				SDL_PushEvent(&up);
				return r;
			}
			continue;
		}
		if (sc == SDL_SCANCODE_A || sc == SDL_SCANCODE_K) {
			e->key.keysym.scancode = SDL_SCANCODE_RETURN;
			e->key.keysym.sym = SDLK_RETURN;
		} else if (sc == SDL_SCANCODE_B || sc == SDL_SCANCODE_L) {
			e->key.keysym.scancode = SDL_SCANCODE_ESCAPE;
			e->key.keysym.sym = SDLK_ESCAPE;
		}
		return r;
	}
}
#define SDL_PollEvent pandory_gui_poll
