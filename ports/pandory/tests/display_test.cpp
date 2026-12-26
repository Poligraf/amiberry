// g++ -std=c++17 -O2 -pthread -fsanitize=thread -I../../../src/osdep display_test.cpp -o display_test && ./display_test   (prints "display thread ok")
#include "pandory_display.h"
#include <chrono>
#include <cstdio>
#include <vector>
using namespace pandory;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)
static void ms(int n) { std::this_thread::sleep_for(std::chrono::milliseconds(n)); }
static DisplayThread* D;
static int twice(int x) {
	if (!D->here()) { int r = 0; D->call([&] { r = twice(x); }); return r; }
	return 2 * x;
}
int main() {
	{ // everything on one thread, never the caller's; nested calls do not lock up
		DisplayThread d(true); D = &d; std::thread::id a, b; const auto me = std::this_thread::get_id();
		CHECK(!d.here());
		d.call([&] { a = std::this_thread::get_id(); d.call([&] { b = std::this_thread::get_id(); }); });
		CHECK(a == b && a != me); CHECK(twice(21) == 42);
		d.stop(); d.stop();
	}
	{ // pictures arrive in order, whole, and the sender does not wait for them to be shown
		DisplayThread d(true); std::vector<int> buf(20000), shown; int torn = 0;
		const auto t0 = std::chrono::steady_clock::now(); double post = 0;
		for (int n = 1; n <= 40; n++) {
			d.wait_uploaded();
			for (int& p : buf) p = n; // the next picture
			ms(5);
			const auto t = std::chrono::steady_clock::now();
			d.post_picture([&] { ms(1); for (int p : buf) torn += p != buf[0]; shown.push_back(buf[0]); }, [&] { ms(3); });
			post += std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t).count();
		}
		d.wait_idle();
		const double all = std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - t0).count();
		CHECK(torn == 0); CHECK(shown.size() == 40);
		for (size_t i = 0; i < shown.size(); i++) CHECK(shown[i] == (int)i + 1);
		CHECK(post < 40); CHECK(all < 40 * 8.5); // one after the other it would be 40 * 9 ms
		int last = 0; d.post_picture([] { ms(5); }, [&] { ms(5); last = 1; }); d.call([&] { CHECK(last == 1); }); // a call comes after the picture
		d.stop();
	}
	{ // two threads call at the same time (the emulator and the drawing thread)
		DisplayThread d(true); int n = 0;
		auto f = [&] { for (int i = 0; i < 2000; i++) d.call([&] { n++; }); };
		std::thread a(f), b(f); a.join(); b.join(); CHECK(n == 4000); d.stop();
	}
	{ // switched off: the caller's own thread
		DisplayThread d(false); std::thread::id a; d.call([&] { a = std::this_thread::get_id(); });
		CHECK(a == std::this_thread::get_id()); CHECK(d.here()); d.wait_uploaded(); d.stop();
	}
	if (fails) { std::printf("%d failures\n", fails); return 1; }
	std::puts("display thread ok");
}
