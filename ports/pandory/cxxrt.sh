#!/bin/sh
# Builds libstdc++ 13 (static) against the Pandory DX's glibc 2.26 sysroot.
# Usage: cxxrt.sh <pandorydx-toolchain folder> <gcc-13.3.0 source folder> <install folder>
set -e
TC="$1"; GS="$2"; OUT="$3"
[ -d "$TC" ] && [ -d "$GS/libstdc++-v3" ] && [ -n "$OUT" ] || { echo "usage: $0 <toolchain> <gcc13 src> <out>"; exit 1; }
SR="$TC/existing_toolchain_gcc_6.3.1_linaro/arm-linux-gnueabihf/libc"
GX=$(dirname "$(arm-linux-gnueabihf-gcc -print-file-name=include)")
ARCH="-mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard"
B="$OUT/.build"; rm -rf "$B"; mkdir -p "$B" "$OUT"
cat > "$B/cc" <<EOS
#!/bin/sh
exec arm-linux-gnueabihf-gcc --sysroot=$SR -nostdinc $ARCH -isystem $GX/include -isystem $GX/include-fixed -isystem $SR/usr/include -B$SR/usr/lib/ -L$SR/usr/lib -L$SR/lib "\$@"
EOS
cat > "$B/cxx" <<EOS
#!/bin/sh
exec arm-linux-gnueabihf-g++ --sysroot=$SR -nostdinc -nostdinc++ $ARCH -isystem $GS/libstdc++-v3/include -isystem $GX/include -isystem $GX/include-fixed -isystem $SR/usr/include -B$SR/usr/lib/ -L$SR/usr/lib -L$SR/lib "\$@"
EOS
chmod +x "$B/cc" "$B/cxx"
# gthr: threads on
mkdir -p "$B/gthr"; cp "$GS/libgcc/gthr.h" "$B/gthr/"; cp "$GS/libgcc/gthr-posix.h" "$B/gthr/gthr-default.h"
cd "$B"
CC="$B/cc" CXX="$B/cxx" CFLAGS="-O2 -fPIC -I$B/gthr -I$GS/libgcc" CXXFLAGS="-O2 -fPIC -I$B/gthr -I$GS/libgcc" \
  "$GS/libstdc++-v3/configure" --host=arm-linux-gnueabihf --build=$(sh "$GS/config.guess") \
  --disable-shared --enable-static --disable-multilib --disable-libstdcxx-pch --disable-libstdcxx-dual-abi \
  --with-default-libstdcxx-abi=new --disable-nls --prefix="$OUT/inst" --with-gxx-include-dir="$OUT/inst/include/c++/13.3.0" > configure.log 2>&1 || { tail -30 configure.log; exit 1; }
grep -q "define _GLIBCXX_HAS_GTHREADS 1" include/arm-linux-gnueabihf/bits/c++config.h || { echo "FAIL: threads are off in c++config.h"; exit 1; }
make -j$(nproc) > make.log 2>&1 || { tail -30 make.log; exit 1; }
make install > install.log 2>&1 || { tail -30 install.log; exit 1; }
echo "cxxrt OK: $OUT/inst"
