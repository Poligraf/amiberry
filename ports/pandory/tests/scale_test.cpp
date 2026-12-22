// g++ -std=c++17 -I../../../src/osdep scale_test.cpp -o scale_test && ./scale_test   (prints "scale ok")
#include "pandory_scale.h"
#include <cstdio>
using namespace pandory;
static int fails = 0;
#define CHECK(c) do { if (!(c)) { std::printf("FAIL line %d: %s\n", __LINE__, #c); ++fails; } } while (0)
int main() {
	CHECK(IntegerScale(1280, 720, 360, 284) == 2);        // lowres PAL, single line: 2x = 720x568
	CHECK(UseIntegerScale(1280, 720, 360, 284));
	CHECK(IntegerScale(1280, 720, 720, 568) == 1);        // hires, height doubled for the aspect: 1x
	CHECK(UseIntegerScale(1280, 720, 720, 568));
	CHECK(IntegerScale(1280, 720, 320, 200) == 3);        // 3x = 960x600
	CHECK(IntegerScale(1920, 1080, 360, 284) == 3);
	CHECK(!UseIntegerScale(1280, 720, 1440, 1136));       // larger than the output: SDL 2.0.7 would give scale 0
	CHECK(!UseIntegerScale(1280, 720, 1281, 100));        // one pixel too wide
	CHECK(!UseIntegerScale(1280, 720, 100, 721));         // one line too tall
	CHECK(UseIntegerScale(1280, 720, 1280, 720));         // exactly the output
	CHECK(!UseIntegerScale(640, 480, 360, 284));          // the device's own screen: not below 720p
	CHECK(!UseIntegerScale(1024, 600, 360, 284));
	CHECK(UseIntegerScale(1366, 768, 360, 284));
	CHECK(!UseIntegerScale(1280, 720, 0, 284)); CHECK(!UseIntegerScale(0, 0, 360, 284));
	if (fails) { std::printf("%d failures\n", fails); return 1; }
	std::puts("scale ok");
}
