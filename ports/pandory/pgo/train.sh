#!/bin/sh
# usage: train.sh <name> <keys> <seconds> [prefix]   runs the instrumented Amiberry headless under qemu
N="$1"; KEYS="$2"; SECS="$3"; D=${PGO_DIR:-/opt/pandorydx/ports/amiberry/pgo}
RUN=$D/run-$N; rm -rf $RUN; mkdir -p $RUN; (cd $D/run && cp -a amiberry plugins conf $RUN/ && for x in data whdboot kickstarts bios; do ln -s $(readlink -f $x) $RUN/$x; done); for x in nvram savestates screenshots floppies cdroms harddrives inputrecordings lha controllers; do mkdir -p $RUN/$x; done
cd $RUN || exit 1
export SDL_ASSERT=always_ignore SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=disk SDL_DISKAUDIOFILE=/dev/null SDL_RENDER_DRIVER=software
mkdir -p $D/shots-$N; rm -f $D/shots-$N/*
( last=""; i=0; while :; do sleep 3; m=$(stat -c %Y screenshots/default.png 2>/dev/null); if [ -n "$m" ] && [ "$m" != "$last" ]; then last=$m; i=$((i+1)); sleep 2; cp screenshots/default.png $D/shots-$N/$(printf %02d $i).png; fi; done ) &
WATCH=$!
timeout $SECS qemu-arm-static -L /opt/pandorydx/ports/.sysroot -E LD_LIBRARY_PATH=/opt/pandorydx/libraries_from_pandoradx \
  -E GCOV_PREFIX=$D/gcda-$N -E GCOV_PREFIX_STRIP=0 -E AMIBERRY_DATA_DIR=$RUN -E AMIBERRY_HOME_DIR=$RUN -E HOME=$RUN \
  -E SDL_ASSERT=always_ignore -E AMIBERRY_PGO_KEYS="$KEYS" ./amiberry --log -f $RUN/conf/${CONF:-pgo.uae} -G > $D/run-$N.log 2>&1
RC=$?; kill $WATCH 2>/dev/null; echo "rc=$RC"
