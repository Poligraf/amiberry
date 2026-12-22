// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX cabinet keys for Amiberry (see ports/pandory/README.md).
//
// Cabinet layout (every Pandory port): P1 arrows + A B C D E F, P2 PageUp/PageDown/Home/End (up/down/left/right) + K L M N O P,
// Start 1 / 2, Select I / 9. Amiberry maps them like this:
//   * joystick layouts (keyboard.cpp, under PANDORY_DX): P1 = joyport1, P2 = joyport0 (as in two-player Amiga games);
//   * Start (1 / 2): a tap is the Amiga Space / Return key (and the CD32 pad's Play); the first key of a 1+2 chord does nothing;
//   * 1 + 2 together: the Amiberry menu (the GUI), and the same two keys close it;
//   * Select (I / 9): the on-screen keyboard (joystick moves, button 1 types);
//   * in the menu: A / K = Enter, B / L = Escape (resume).
// The Start filter is pure (the clock is passed in) so that it can be unit-tested: ports/pandory/tests/start_test.cpp
#pragma once

namespace pandory {

// One Start key. A press is held back kHoldBack ms (so a chord's first key comes to nothing), then the game's key is down
// for as long as Start is held, and for at least kPulse ms (a quick tap still reaches the game).
class StartTap {
public:
	static constexpr unsigned kHoldBack = 100;
	static constexpr unsigned kPulse = 80;

	// `down`: the Start key now. `now`: milliseconds. Returns: the game's key is down now.
	bool Step(bool down, unsigned now) {
		const bool pressed = down && !m_was;
		m_was = down;
		if (m_blocked) {
			m_blocked = down; // after a chord: nothing until the key is let go
			return false;
		}
		if (!m_active) {
			if (!pressed)
				return false;
			m_active = true;
			m_t0 = now;
		}
		const unsigned age = now - m_t0;
		if (age < kHoldBack)
			return false;
		if (down || age < kHoldBack + kPulse)
			return true;
		m_active = false; // done: the next press starts again
		return false;
	}
	// The chord came (or the menu is open): what was pressed comes to nothing, and nothing more until let go.
	void Cancel() {
		m_active = false;
		m_blocked = true;
	}
	bool Busy() const { return m_active; }

private:
	bool m_active = false, m_was = false, m_blocked = false;
	unsigned m_t0 = 0;
};

// Is this key-down the second of a 1+2 chord? (`other`: the other Start key is held now.) Once, until both are let go.
inline bool ChordDown(bool isStartKey, bool repeat, bool other, bool &latched) {
	if (!isStartKey || repeat || latched || !other)
		return false;
	latched = true;
	return true;
}
inline void ChordRelease(bool oneHeld, bool twoHeld, bool &latched) {
	if (!oneHeld && !twoHeld)
		latched = false;
}

} // namespace pandory
