#!/bin/sh
# Profile-guided build of Amiberry (GCC 13). Training runs on the host PC under qemu (see pgo-train.sh), no device needed.
#   sh pgo.sh gen            instrumented build  -> $WORK/build-pgo/amiberry (+ plugins/)
#   sh pgo.sh use <folder>   <folder> = GCOV_PREFIX output of the training runs; rebuilds optimized in the SAME build folder
# Paths (override with the environment): WORK (default /opt/pandorydx/ports/amiberry), PDX (/opt/pandorydx), KIT (the cps2 builder kit with GCC 13.3).
set -e
HERE=$(cd "$(dirname "$0")" && pwd); SRC=$(cd "$HERE/../.." && pwd)
PDX=${PDX:-/opt/pandorydx}; WORK=${WORK:-$PDX/ports/amiberry}; KIT=${KIT:-$PDX/ports/.cache/cps2-kit/pandory-cps2-builder}
export PATH="$KIT/sdk/gcc13/usr/bin:$PATH" LD_LIBRARY_PATH="$KIT/sdk/gcc13/host-lib"
B=$WORK/build-pgo
cfg() { # $1 = gen|use
  SHIM=""; if [ "$1" = gen ]; then arm-linux-gnueabihf-gcc -O2 -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -c "$HERE/pgo_shim.c" -o "$WORK/pgo_shim.o"; SHIM=$WORK/pgo_shim.o; fi
  cmake -S "$SRC" -B "$B" -G Ninja -DCMAKE_TOOLCHAIN_FILE="$HERE/gcc13_armhf.cmake" -DPANDORY=ON -DPANDORY_SDK="$PDX" -DPANDORY_CXXRT="$WORK/build/cxxrt/inst" \
    -DPANDORY_DEPS="$WORK/build/deps" -DPANDORY_SDL2_INCLUDE="$PDX/ports/.cache/sdl207/include" -DCMAKE_BUILD_TYPE=Release \
    -DPANDORY_PGO="$1" -DPANDORY_PGO_SHIM="$SHIM" -DCMAKE_C_COMPILER_LAUNCHER=ccache -DCMAKE_CXX_COMPILER_LAUNCHER=ccache > "$WORK/logs/pgo-$1-configure.log" 2>&1
  cmake --build "$B" > "$WORK/logs/pgo-$1-build.log" 2>&1
}
case "$1" in
gen) export CMAKE_POLICY_VERSION_MINIMUM=3.5; rm -rf "$B"; cfg gen; echo "instrumented build: $B/amiberry" ;;
use) [ -d "$2" ] || { echo "usage: pgo.sh use <folder with the .gcda files>"; exit 1; }
  export CMAKE_POLICY_VERSION_MINIMUM=3.5
  G=$(find "$2" -type d -name build-pgo | head -1); [ -n "$G" ] || { echo "no build-pgo tree in $2 (GCOV_PREFIX layout)"; exit 1; }
  rm -rf "$B"; mkdir -p "$B"; cp -r "$G"/. "$B"/     # the objects must sit at the same paths: rebuild in the same folder
  echo "profile files: $(find "$B" -name '*.gcda' | wc -l)"; cfg use; echo "optimized build: $B/amiberry" ;;
*) echo "usage: pgo.sh gen | use <folder>"; exit 1 ;;
esac
