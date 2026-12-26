// SPDX-License-Identifier: GPL-3.0-or-later
// Pandory DX cabinet keys for Amiberry (see ports/pandory/README.md).
//
// Cabinet layout (every Pandory port): P1 arrows + A B C D E F, P2 PageUp/PageDown/Home/End (up/down/left/right) + K L M N O P,
// Start 1 / 2, Select I / 9. Amiberry maps them like this:
//   * joystick layouts (keyboard.cpp, under PANDORY_DX): P1 = joyport1, P2 = joyport0 (as in two-player Amiga games);
//   * Start (1 / 2): a tap is the Amiga Space / Return key (and the CD32 pad's Play); the first key of a 1+2 chord does nothing;
//   * 1 + 2 together: the Amiberry menu (the GUI), and the same two keys close it;
//   * Select (I / 9): the on-screen keyboard (joystick moves, button 1 types);
//   * a player whose port is set to a mouse (joyport1 for player 1, joyport0 for player 2) moves the pointer with the stick;
//     button 1 is the left mouse button, button 2 the right one. A real mouse works at the same time;
//   * a player's button that no port uses does nothing (it does not type its letter);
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

// The players' buttons (A-F, K-P) and player 2's directions belong to a joystick port. When no port uses them (port 0 is a mouse
// in most one-player games) they must not type letters on the Amiga keyboard. Decided at key-down, kept until the same key goes
// up. Scancodes are USB HID numbers; the arrows stay the Amiga's cursor keys when no port uses them.
class PlayerKeys {
public:
	static bool IsPlayerKey(int sc) {
		return (sc >= 4 && sc <= 9) || (sc >= 14 && sc <= 19) || sc == 74 || sc == 75 || sc == 77 || sc == 78;
	}
	// `mapped`: a joystick port uses this key now. Returns: the emulated machine must not see this event.
	bool Drop(int sc, bool down, bool mapped) {
		if (!IsPlayerKey(sc))
			return false;
		if (down)
			m_dropped[sc] = !mapped;
		return m_dropped[sc];
	}

private:
	bool m_dropped[80] = {};
};

// A player's stick as a mouse, for a player whose port is set to one. Key(): a key event, true when the mouse takes it (decided at
// key-down, kept until that key goes up). Step(): once per message pump, the movement since the last one and the two buttons.
class StickMouse {
public:
	struct Out { int dx, dy; bool button[2]; };
	static constexpr unsigned kSlow = 60, kFast = 260, kRamp = 800; // counts per second at first and after kRamp ms

	// HID scancodes: left, right, up, down, button 1, button 2
	static constexpr int Code(int player, int i) {
		return player == 0 ? (i == 0 ? 80 : i == 1 ? 79 : i == 2 ? 82 : i == 3 ? 81 : i == 4 ? 4 : 5)
		                   : (i == 0 ? 74 : i == 1 ? 77 : i == 2 ? 75 : i == 3 ? 78 : i == 4 ? 14 : 15);
	}
	explicit StickMouse(int player) : m_player(player) {}

	bool Key(int sc, bool down, bool mouse) {
		for (int i = 0; i < 6; i++) {
			if (sc != Code(m_player, i))
				continue;
			if (!down) {
				const bool mine = m_held[i];
				m_held[i] = false;
				return mine;
			}
			m_held[i] = mouse;
			m_new[i] = mouse;
			return mouse;
		}
		return false;
	}
	// `is_down(scancode)`: the key is really down now (a key let go while the menu was open sends no event here).
	template <class F> Out Step(unsigned now, F is_down) {
		Out o = {};
		const unsigned dt = now - m_last > 50 ? 50 : now - m_last;
		m_last = now;
		for (int i = 0; i < 6; i++)
			if (m_held[i] && !m_new[i] && !is_down(Code(m_player, i)))
				m_held[i] = false;
		for (int i = 0; i < 2; i++) // a tap shorter than one pump still counts
			o.button[i] = m_held[4 + i] || m_new[4 + i];
		for (int axis = 0; axis < 2; axis++) {
			const int a = axis * 2, b = a + 1;
			const int dir = (m_held[b] || m_new[b] ? 1 : 0) - (m_held[a] || m_new[a] ? 1 : 0);
			int n = 0;
			if (dir != m_dir[axis]) { // a new direction: one count at once, so that a tap moves the pointer by one
				m_dir[axis] = dir;
				m_since[axis] = now;
				m_rest[axis] = 0;
				n = dir != 0;
			} else if (dir) {
				const unsigned t = now - m_since[axis] < kRamp ? now - m_since[axis] : kRamp;
				m_rest[axis] += (kSlow + (kFast - kSlow) * t / kRamp) * dt;
				n = m_rest[axis] / 1000;
				m_rest[axis] %= 1000;
			}
			(axis ? o.dy : o.dx) = dir * n;
		}
		for (bool& n : m_new)
			n = false;
		return o;
	}

private:
	int m_player;
	bool m_held[6] = {}, m_new[6] = {};
	int m_dir[2] = {};
	unsigned m_since[2] = {}, m_rest[2] = {}, m_last = 0;
};

} // namespace pandory
