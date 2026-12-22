# Amiberry 5.7.4 for the Pandory DX

Upstream: https://github.com/BlitterStudio/amiberry, tag v5.7.4, commit 6d672cd0727df7d0b075418876f49e1efd686f54 (the last SDL2 release with the 32-bit ARM JIT; master is SDL3 and refuses 32-bit).

Build (Ubuntu 24.04 host, `apt install g++-arm-linux-gnueabihf cmake ninja-build`):

    git clone --depth 1 https://github.com/Poligraf/pandorydx-toolchain          # SDK
    git clone --depth 1 --branch release-2.0.7 https://github.com/libsdl-org/SDL # SDL 2.0.7 headers
    git clone --depth 1 --branch releases/gcc-13.3.0 https://github.com/gcc-mirror/gcc
    sh ports/pandory/cxxrt.sh <SDK> <gcc> <out>/cxxrt          # static libstdc++ 13 (-fPIC)
    sh ports/pandory/deps.sh <SDK> <out>/cxxrt/inst <SDL>/include <sources> <out>/deps
    cmake -S . -B build/pandory -G Ninja -DCMAKE_TOOLCHAIN_FILE=$PWD/ports/pandory/gcc13_armhf.cmake -DPANDORY=ON \
      -DPANDORY_SDK=<SDK> -DPANDORY_CXXRT=<out>/cxxrt/inst -DPANDORY_DEPS=<out>/deps -DPANDORY_SDL2_INCLUDE=<SDL>/include -DCMAKE_BUILD_TYPE=Release
    ninja -C build/pandory

`deps.sh` expects the sources of zlib 1.3.1, libpng 1.6.43, FreeType 2.13.2, SDL_ttf 2.0.15, SDL_image 2.0.1 (headers only),
FLAC 1.4.3, mpg123 1.32.5, libmpeg2 0.5.1, libserialport 0.1.1 and PortMidi 217 (headers only) in `<sources>`.

Unit test of the Start filter: `cd ports/pandory/tests && g++ -std=c++17 -I../../../src/osdep start_test.cpp -o t && ./t`.
Controls and package contents: see the README.txt shipped in the zip.

## Building on Manjaro / Arch (what was done for the 20261222 build)

There is no GCC 13 ARM package: use the GCC 13.3 compiler of the cps2recomp builder kit (put its `sdk/gcc13/usr/bin` first in `PATH` and
its `sdk/gcc13/host-lib` in `LD_LIBRARY_PATH`). Its prebuilt `libstdc++.a` is not `-fPIC`, but `libcapsimage.so` needs that: run `cxxrt.sh`
(it builds the PIC one) and give `inst` as `-DPANDORY_CXXRT`. With CMake 4 export `CMAKE_POLICY_VERSION_MINIMUM=3.5` for `deps.sh`
(FreeType/FLAC/libpng predate CMake 3.5). The other sources (`deps.sh` expects the folder names `zlib libpng freetype SDL_ttf SDL_image
flac-1.4.3 mpg123-1.32.5 libmpeg2-0.5.1 libserialport portmidi`; libserialport needs `sh autogen.sh` first) are the upstream tarballs.
Package: `ports/pandory/amiberry.sh` goes to `roms_pandory/scripts/`, the build's `amiberry`, `plugins/`, `data/`, `whdboot/`, `conf/`
(with `ports/pandory/amiberry.conf`) and `ports/pandory/README.txt` to `pandory/amiberry/`.
