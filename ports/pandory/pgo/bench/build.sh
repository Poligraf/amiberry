#!/bin/sh
# bench-build.sh <srcdir> <builddir>: -O3 build with the bench hook (never shipped)
PDX=/opt/pandorydx; W=$PDX/ports/amiberry; KIT=$PDX/ports/.cache/cps2-kit/pandory-cps2-builder
export PATH="$KIT/sdk/gcc13/usr/bin:$PATH" LD_LIBRARY_PATH="$KIT/sdk/gcc13/host-lib" CMAKE_POLICY_VERSION_MINIMUM=3.5
[ -f $2/build.ninja ] || cmake -S $1 -B $2 -G Ninja -DCMAKE_TOOLCHAIN_FILE=$1/ports/pandory/gcc13_armhf.cmake -DPANDORY=ON -DPANDORY_BENCH=ON -DPANDORY_SDK=$PDX -DPANDORY_CXXRT=$W/build/cxxrt/inst -DPANDORY_DEPS=$W/build/deps -DPANDORY_SDL2_INCLUDE=$PDX/ports/.cache/sdl207/include -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache > $2.conf.log 2>&1
cmake --build $2 -j14 > $2.log 2>&1; grep -E 'error|FAILED' $2.log | head; ls -la $2/amiberry
