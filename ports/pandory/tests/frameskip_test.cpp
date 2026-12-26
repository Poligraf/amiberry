// Host test of src/include/pandory_frameskip.h: a simulated machine with a clock. c++ -I../../../src/include frameskip_test.cpp
#include "pandory_frameskip.h"
#include <cstdio>

static int bad;
#define CHECK(c, ...) do { if (!(c)) { bad++; printf("FAIL " __VA_ARGS__); printf("\n"); } } while (0)

struct result { double fps; unsigned skipped; bool two; int debt; };

static result run(int logic, int picture, bool on, bool allowed, int hitch_at = -1, int sound_sleep = 0, int uneven = 0)
{
	const int T = 20000;
	pandory_frameskip f; f.on = on;
	long long now = 0, due = T;
	bool skip = false, two = false; int maxdebt = 0;
	const int N = 5000;
	for (int i = 0; i < N; i++) {
		now += logic + (i & 1 ? uneven : -uneven) + (skip ? 0 : picture) + (i == hitch_at ? 3000000 : 0);
		const int slept = i % 3 == 0 ? sound_sleep : 0; // the sound card takes its buffer every third frame
		now += slept;
		const bool was = skip;
		skip = pandory_frameskip_next(f, pandory_frameskip_late(int(now - due), slept), T, allowed);
		if (was && skip) two = true;
		const int late = pandory_frameskip_late(int(now - due), slept);
		if (now < due) now = due;
		const int d = pandory_frameskip_debt(f, late, T);
		if (d > maxdebt) maxdebt = d;
		due = now - d + T;
	}
	return { N * 1e6 / double(now), f.skipped, two, maxdebt };
}

int main()
{
	result r = run(8000, 6000, true, true);
	CHECK(r.skipped == 0 && r.fps > 49.9 && r.fps < 50.1, "a fast game must not skip: %u, %.1f fps", r.skipped, r.fps);
	r = run(12000, 13000, true, true);
	CHECK(r.fps > 49.5 && r.fps < 50.1 && !r.two, "25 ms frames, 12 ms without the picture: %.1f fps", r.fps);
	CHECK(r.skipped > 1500 && r.skipped < 2600, "skips %u", r.skipped);
	r = run(12000, 13000, false, true);
	CHECK(r.skipped == 0 && r.fps > 39 && r.fps < 41, "switched off: %u, %.1f fps", r.skipped, r.fps);
	r = run(12000, 13000, true, false);
	CHECK(r.skipped == 0, "not allowed: %u", r.skipped);
	r = run(25000, 10000, true, true);
	CHECK(!r.two && r.skipped >= 2499, "too slow even so: every second picture, never two in a row (%u)", r.skipped);
	r = run(8000, 6000, true, true, 100);
	CHECK(r.debt <= 40000 && r.skipped <= 3, "a 3 s hitch: debt %d, %u skipped", r.debt, r.skipped);
	r = run(6000, 4000, true, true, -1, 26000);
	CHECK(r.skipped == 0, "waiting for the sound card is not being late: %u skipped", r.skipped);
	r = run(12000, 6000, false, true, -1, 0, 8000); // 26 ms, 10 ms, 26 ms, ...: a game that draws every other frame
	CHECK(r.fps > 49.9 && r.fps < 50.1, "skip off, a long and a short frame in turn: %.1f fps", r.fps);
	printf(bad ? "%d checks FAILED\n" : "frameskip: all checks passed\n", bad);
	return bad != 0;
}
