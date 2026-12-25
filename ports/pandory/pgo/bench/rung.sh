#!/bin/sh
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# run.sh <binary> <uae> <secs> <dir> [qemu args]
B=$1; U=$2; T=$3; R=$4; shift 4
P=/opt/pandorydx/ports/amiberry/pgo
rm -rf $R; mkdir -p $R; cp $B $R/amiberry; cp -a $P/run/plugins $P/run/conf $R/; for x in data whdboot kickstarts bios; do ln -s $(readlink -f $P/run/$x) $R/$x; done
for x in nvram savestates screenshots floppies cdroms harddrives inputrecordings lha controllers; do mkdir -p $R/$x; done
cp $U $R/conf/run.uae; cd $R
export SDL_ASSERT=always_ignore SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=disk SDL_DISKAUDIOFILE=/dev/null SDL_RENDER_DRIVER=software AMIBERRY_DATA_DIR=$R AMIBERRY_HOME_DIR=$R HOME=$R
export AMIBERRY_PGO_KEYS AMIBERRY_PGO_STATE GCOV_PREFIX=${GCOV_DIR:-$S/gj}; exec timeout $T ${QEMU:-qemu-arm-static} "$@" -L /opt/pandorydx/ports/.sysroot -E LD_LIBRARY_PATH=/opt/pandorydx/libraries_from_pandoradx ./amiberry --log -f $R/conf/run.uae -G > $R/log.txt 2>&1
