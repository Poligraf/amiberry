#!/bin/sh
# Builds, statically, the libraries the Pandory DX does not have: libpng, FreeType, SDL2_ttf, FLAC, mpg123, libmpeg2,
# plus libserialport, and a no-hardware PortMidi replacement (portmidi_none.c): the device has no MIDI or serial hardware.
# Usage: deps.sh <pandorydx-toolchain> <cxxrt inst folder> <sdl 2.0.7 include folder> <sources folder> <install folder>
set -e
SDK="$1"; CXXRT="$2"; SDLINC="$3"; SRC="$4"; OUT="$5"
[ -d "$SDK" ] && [ -d "$CXXRT" ] && [ -f "$SDLINC/SDL.h" ] && [ -d "$SRC" ] && [ -n "$OUT" ] || { echo "usage: $0 <sdk> <cxxrt/inst> <SDL2.0.7/include> <src> <out>"; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
TC="-DCMAKE_TOOLCHAIN_FILE=$HERE/gcc13_armhf.cmake -DPANDORY_SDK=$SDK -DPANDORY_CXXRT=$CXXRT -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=$OUT -DCMAKE_POSITION_INDEPENDENT_CODE=OFF -DBUILD_SHARED_LIBS=OFF"
J=$(nproc)
b() { echo "== $1"; }
# zlib: the toolchain sysroot has neither header nor library, so build it (static)
b zlib
cmake -S "$SRC/zlib" -B "$OUT/.b/z" -G Ninja $TC -DZLIB_BUILD_EXAMPLES=OFF > "$OUT/.z.log" 2>&1 && cmake --build "$OUT/.b/z" >> "$OUT/.z.log" 2>&1 && cmake --install "$OUT/.b/z" >> "$OUT/.z.log" 2>&1 || { tail -20 "$OUT/.z.log"; exit 1; }
rm -f "$OUT/lib/libz.so"* "$OUT/lib/libzlib"*.so* 2>/dev/null
ZL="-DZLIB_ROOT=$OUT -DZLIB_LIBRARY=$OUT/lib/libz.a -DZLIB_INCLUDE_DIR=$OUT/include"
TC="$TC -DCMAKE_PREFIX_PATH=$OUT"
b libpng
cmake -S "$SRC/libpng" -B "$OUT/.b/png" -G Ninja $TC -DPNG_SHARED=OFF -DPNG_STATIC=ON -DPNG_TESTS=OFF -DPNG_TOOLS=OFF -DPNG_ARM_NEON=on $ZL > "$OUT/.png.log" 2>&1 && cmake --build "$OUT/.b/png" >> "$OUT/.png.log" 2>&1 && cmake --install "$OUT/.b/png" >> "$OUT/.png.log" 2>&1 || { tail -20 "$OUT/.png.log"; exit 1; }
b freetype
cmake -S "$SRC/freetype" -B "$OUT/.b/ft" -G Ninja $TC -DFT_DISABLE_BROTLI=ON -DFT_DISABLE_BZIP2=ON -DFT_DISABLE_HARFBUZZ=ON -DFT_DISABLE_PNG=ON -DFT_DISABLE_ZLIB=ON > "$OUT/.ft.log" 2>&1 && cmake --build "$OUT/.b/ft" >> "$OUT/.ft.log" 2>&1 && cmake --install "$OUT/.b/ft" >> "$OUT/.ft.log" 2>&1 || { tail -20 "$OUT/.ft.log"; exit 1; }
b SDL2_ttf
# SDL2_ttf 2.0.15: compile its one source file against SDL 2.0.7's headers and FreeType; archive it. (No link step: SDL2 is the device's.)
"$HERE/../../ports/pandory/cc.sh" "$SDK" "$CXXRT" -O2 -c -include math.h -DSDL_ceilf=ceilf -I"$SDLINC" -I"$OUT/include/freetype2" -I"$OUT/include" "$SRC/SDL_ttf/SDL_ttf.c" -o "$OUT/.b/SDL_ttf.o" > "$OUT/.ttf.log" 2>&1 || { tail -20 "$OUT/.ttf.log"; exit 1; }
arm-linux-gnueabihf-ar rcs "$OUT/lib/libSDL2_ttf.a" "$OUT/.b/SDL_ttf.o"; mkdir -p "$OUT/include/SDL2"; cp "$SRC/SDL_ttf/SDL_ttf.h" "$OUT/include/SDL2/"
# autotools helper: wrappers that add the device flags
W="$OUT/.b/wrap"; mkdir -p "$W"
cat > "$W/cc" <<EOS
#!/bin/sh
exec "$HERE/cc.sh" "$SDK" "$CXXRT" "\$@"
EOS
chmod +x "$W/cc"
b FLAC
cmake -S "$SRC/flac-1.4.3" -B "$OUT/.b/flac" -G Ninja $TC $ZL -DBUILD_CXXLIBS=OFF -DBUILD_PROGRAMS=OFF -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=OFF -DBUILD_DOCS=OFF -DWITH_OGG=OFF -DINSTALL_MANPAGES=OFF -DINSTALL_PKGCONFIG_MODULES=OFF -DINSTALL_CMAKE_CONFIG_MODULE=OFF > "$OUT/.flac.log" 2>&1 && cmake --build "$OUT/.b/flac" >> "$OUT/.flac.log" 2>&1 && cmake --install "$OUT/.b/flac" >> "$OUT/.flac.log" 2>&1 || { tail -20 "$OUT/.flac.log"; exit 1; }
b mpg123
mkdir -p "$OUT/.b/mpg"; ( cd "$OUT/.b/mpg" && CC="$W/cc" "$SRC/mpg123-1.32.5/configure" --host=arm-linux-gnueabihf --prefix="$OUT" --enable-static --disable-shared --disable-components --enable-libmpg123 --with-cpu=generic_fpu --disable-network --disable-id3v2 > "$OUT/.mpg.log" 2>&1 && make -j$J >> "$OUT/.mpg.log" 2>&1 && make install >> "$OUT/.mpg.log" 2>&1 ) || { tail -20 "$OUT/.mpg.log"; exit 1; }
b libmpeg2
mkdir -p "$OUT/.b/mpeg2"; ( cd "$OUT/.b/mpeg2" && CC="$W/cc" "$SRC/libmpeg2-0.5.1/configure" --host=arm-linux-gnueabihf --prefix="$OUT" --enable-static --disable-shared --disable-sdl --without-x > "$OUT/.mpeg2.log" 2>&1 && make -j$J -C libmpeg2 >> "$OUT/.mpeg2.log" 2>&1 && make -C libmpeg2 install >> "$OUT/.mpeg2.log" 2>&1 && make -C include install >> "$OUT/.mpeg2.log" 2>&1 ) || { tail -20 "$OUT/.mpeg2.log"; exit 1; }
b PortMidi-none
mkdir -p "$OUT/include"; cp "$SRC/portmidi/pm_common/portmidi.h" "$SRC/portmidi/porttime/porttime.h" "$OUT/include/"
"$HERE/cc.sh" "$SDK" "$CXXRT" -O2 -c -I"$OUT/include" "$HERE/portmidi_none.c" -o "$OUT/.b/portmidi_none.o" 2> "$OUT/.pm.log" || { cat "$OUT/.pm.log"; exit 1; }
arm-linux-gnueabihf-ar rcs "$OUT/lib/libportmidi.a" "$OUT/.b/portmidi_none.o"
b libserialport
mkdir -p "$OUT/.b/sp"; ( cd "$OUT/.b/sp" && CC="$W/cc" "$SRC/libserialport/configure" --host=arm-linux-gnueabihf --prefix="$OUT" --enable-static --disable-shared > "$OUT/.sp.log" 2>&1 && make -j$J >> "$OUT/.sp.log" 2>&1 && make install >> "$OUT/.sp.log" 2>&1 ) || { tail -20 "$OUT/.sp.log"; exit 1; }
mkdir -p "$OUT/include/SDL2"; cp "$SDLINC"/*.h "$OUT/include/SDL2/"   # SDL 2.0.7 headers, found as <SDL2/SDL.h> like on a desktop
cp "$SRC/SDL_image/SDL_image.h" "$OUT/include/"   # headers of SDL2_image 2.0.1: the device's library is that version
echo "deps OK"
