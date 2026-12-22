#!/bin/sh
# cc.sh <sdk> <cxxrt/inst> <gcc args...>: the device C compiler with the project's flags.
SDK="$1"; CXXRT="$2"; shift 2
SR="$SDK/existing_toolchain_gcc_6.3.1_linaro/arm-linux-gnueabihf/libc"
GX=$(dirname "$(arm-linux-gnueabihf-gcc -print-file-name=include)")
exec arm-linux-gnueabihf-gcc --sysroot=$SR -nostdinc -mcpu=cortex-a7 -mfpu=neon-vfpv4 -mfloat-abi=hard -fsigned-char -isystem $GX/include -isystem $GX/include-fixed -isystem $SR/usr/include -B$SR/usr/lib/ -L$SR/usr/lib -L$SR/lib "$@"
