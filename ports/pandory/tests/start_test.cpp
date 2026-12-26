// g++ -std=c++17 -I../../../src/osdep start_test.cpp -o start_test && ./start_test   (prints "start keys ok")
#include "pandory_keys.h"
#include <cstdio>
#include <cstdlib>
#include <initializer_list>
using namespace pandory;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)

// Plays a key held for `hold` ms from t=0, stepping every 16 ms for `total` ms. Returns {first ms down, total ms down}.
struct R { int first; int ms; };
static R Play(StartTap &f, int hold, int total, int t0 = 0) {
	R r{-1, 0};
	for (int t = t0; t < t0 + total; t += 16) {
		const bool k = f.Step(t - t0 < hold, (unsigned)t);
		if (k) { if (r.first < 0) r.first = t - t0; r.ms += 16; }
	}
	return r;
}
int main() {
	{ StartTap f; R r = Play(f, 600, 1500); CHECK(r.first >= 96 && r.first <= 128); CHECK(r.ms >= 480 && r.ms <= 560); } // a long press
	for (int hold = 1; hold <= 200; hold += 7) { // a quick tap of any length still reaches the game, never before the hold-back
		StartTap f; R r = Play(f, hold, 1000);
		CHECK(r.first >= 96); CHECK(r.ms >= 64);
	}
	{ StartTap f; // a chord: the first key is cancelled 48 ms after its press: nothing for it, ever, until it is let go
		bool any = false;
		for (int t = 0; t < 1000; t += 16) {
			if (t == 48) f.Cancel();
			any |= f.Step(t < 600, (unsigned)t);
		}
		CHECK(!any);
		R r = Play(f, 300, 1000, 2000); CHECK(r.ms > 0); // presses work again afterwards
	}
	{ StartTap f; // a key held through a cancel stays dead, even if the cancel and the press are in the same step
		f.Step(true, 0); f.Cancel(); bool any = false;
		for (int t = 16; t < 500; t += 16) any |= f.Step(true, (unsigned)t);
		CHECK(!any);
	}
	{ StartTap f; // the cancel comes in the same step in which the key goes down (the chord's second key): dead until let go
		f.Cancel(); bool any = false;
		for (int t = 0; t < 600; t += 16) any |= f.Step(true, (unsigned)t);
		CHECK(!any);
		for (int t = 600; t < 700; t += 16) f.Step(false, (unsigned)t);
		R r = Play(f, 300, 1000, 2000); CHECK(r.ms > 0);
	}
	{ bool latched = false; // the chord latches once, until both keys are up
		CHECK(!ChordDown(true, false, false, latched));
		CHECK(ChordDown(true, false, true, latched));
		CHECK(!ChordDown(true, false, true, latched));
		ChordRelease(true, false, latched); CHECK(latched);
		ChordRelease(false, false, latched); CHECK(!latched);
		CHECK(!ChordDown(false, false, true, latched)); CHECK(!ChordDown(true, true, true, latched));
	}
	{ PlayerKeys k; // A-F and K-P: with a joystick port they reach it, without one they do nothing
		for (int sc = 0; sc < 512; sc++) {
			const bool player = (sc >= 4 && sc <= 9) || (sc >= 14 && sc <= 19) || sc == 74 || sc == 75 || sc == 77 || sc == 78;
			CHECK(!k.Drop(sc, true, true)); CHECK(!k.Drop(sc, false, true));
			CHECK(k.Drop(sc, true, false) == player); CHECK(k.Drop(sc, false, false) == player);
			CHECK(!k.Drop(sc, true, true)); CHECK(!k.Drop(sc, false, false)); // the port changes while the key is held: it still goes up
			CHECK(k.Drop(sc, true, false) == player); CHECK(k.Drop(sc, false, true) == player);
		}
	}
	{ const int want[2][6] = { { 80, 79, 82, 81, 4, 5 }, { 74, 77, 75, 78, 14, 15 } }; // arrows A B; Home End PageUp PageDown K L
		for (int p = 0; p < 2; p++) for (int i = 0; i < 6; i++) CHECK(StickMouse::Code(p, i) == want[p][i]); }
	for (int p = 0; p < 2; p++) { // the sticks as mice
		bool down[512] = {}; auto is = [&](int sc) { return down[sc]; };
		StickMouse m(p), other(1 - p); unsigned t = 1000; m.Step(t, is);
		auto key = [&](int i, bool d, bool mouse = true) { const int sc = StickMouse::Code(p, i); down[sc] = d; return m.Key(sc, d, mouse); };
		for (int i = 0; i < 6; i++) { // each key alone does its own thing, and is the other player's never
			CHECK(!other.Key(StickMouse::Code(p, i), true, true));
			CHECK(key(i, true)); auto o = m.Step(t += 20, is);
			CHECK(o.dx == (i == 0 ? -1 : i == 1 ? 1 : 0)); CHECK(o.dy == (i == 2 ? -1 : i == 3 ? 1 : 0));
			CHECK(o.button[0] == (i == 4)); CHECK(o.button[1] == (i == 5));
			CHECK(key(i, false)); o = m.Step(t += 20, is); CHECK(!o.dx && !o.dy && !o.button[0] && !o.button[1]);
			CHECK(key(i, true)); CHECK(key(i, false)); o = m.Step(t += 20, is); // down and up between two pumps: still one press
			CHECK(o.dx || o.dy || o.button[0] || o.button[1]); o = m.Step(t += 20, is); CHECK(!o.dx && !o.dy && !o.button[0] && !o.button[1]);
			CHECK(!key(i, true, false)); o = m.Step(t += 20, is); CHECK(!o.dx && !o.dy && !o.button[0] && !o.button[1]); CHECK(!key(i, false)); // the port is no mouse
		}
		for (int ms : { 5, 10, 20, 33 }) { // one second right: the same way at any pump rate, slow first
			key(1, true); int half = 0, all = 0; const unsigned t0 = t;
			while (t - t0 < 1000) { const int d = m.Step(t += ms, is).dx; CHECK(d >= 0 && d < 20); all += d; if (t - t0 <= 300) half += d; }
			CHECK(all > 165 && all < 195); CHECK(half > 20 && half < 40); key(1, false); CHECK(m.Step(t += ms, is).dx == 0);
		}
		key(0, true); key(1, true); CHECK(m.Step(t += 20, is).dx == 0); key(0, false); CHECK(m.Step(t += 20, is).dx == 1); key(1, false); m.Step(t += 20, is);
		key(4, true); key(3, true); m.Step(t += 20, is); down[StickMouse::Code(p, 4)] = down[StickMouse::Code(p, 3)] = false; // let go in the menu
		auto o = m.Step(t += 9000, is); CHECK(!o.button[0] && !o.dy);
	}
	if (fails) { std::printf("%d failures\n", fails); return 1; }
	std::puts("start keys ok");
}
