/*
 * Automatic frame skip for the Pandory DX (Cortex-A7). Pure functions with the clock passed in: ports/pandory/tests/frameskip_test.cpp.
 *
 * The rule: a frame that ends more than half a frame late leaves the picture of the NEXT frame undrawn, never two in a row.
 * The emulated machine, its sound and its input run on; the previous picture stays on the screen.
 */
#pragma once

#include <cstdint>

struct pandory_frameskip
{
	bool on = true;         // AMIBERRY_FRAMESKIP=0 switches it off
	bool skipping = false;  // the picture of the frame being emulated is not drawn
	unsigned frames = 0, skipped = 0;
};

/* Late because of work? Upstream also sleeps in the middle of a frame until the sound card has taken its buffer (46 ms at a time by
   default), which ends the frame late with the CPU idle. Leaving pictures out does not help there: slept does not count. */
static inline int pandory_frameskip_late(int late, int slept)
{
	return late > 0 ? (late > slept ? late - slept : 0) : late;
}

/* At the end of an emulated frame. late: how long after its due time it ended (negative: early). allowed: nothing on the screen or in
   the game needs every picture. Returns true when the next frame's picture is to be left out. */
static inline bool pandory_frameskip_next(pandory_frameskip& f, int late, int frame_time, bool allowed)
{
	f.frames++;
	f.skipping = f.on && allowed && !f.skipping && late > frame_time / 2;
	if (f.skipping)
		f.skipped++;
	return f.skipping;
}

/* How much of the lateness the next frame has to make up for. Upstream forgets it every time, so a skipped (short) frame would only be
   followed by a longer wait. At most two frames: after a hitch the game goes on from there instead of running fast. */
static inline int pandory_frameskip_debt(const pandory_frameskip& f, int late, int frame_time)
{
	(void)f; // also with the skip off: games that draw every other frame have a long and a short frame in turn
	if (late <= 0)
		return 0;
	return late < 2 * frame_time ? late : 2 * frame_time;
}
