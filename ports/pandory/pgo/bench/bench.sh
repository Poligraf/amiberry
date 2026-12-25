#!/bin/bash
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# bench.sh <builddir> <tag> <games...>: restores each game's state, plays 60 frames, profiles 100 frames, prints Minsn/frame
cd $S; B=$1; T=$2; shift 2
MK=0x$(nm $B/amiberry | awk '$3=="pandory_bench_mark"{print $1}'); export AMIBERRY_FRAMESKIP=${AMIBERRY_FRAMESKIP:-0} QEMU=$S/qb/qemu-arm AMIBERRY_PGO_FRAMES=1
for g in "$@"; do ( [ -f vol/$g.b.uae ] || { sed -e 's/^cpu_speed=.*/cpu_speed=real/' vol/$g.uae; echo "statefile=$S/st/$g.uss"; } > vol/$g.b.uae
AMIBERRY_PGO_KEYS="10:79:d;40:79:u;45:4:d;50:4:u;60:mark;90:82:d;110:82:u;120:4:d;130:4:u;160:mark;161:shot;165:quit" timeout 75 sh rung.sh $B/amiberry vol/$g.b.uae 60 $S/b-$T-$g -plugin $S/libprof.so,out=$S/b-$T-$g/p,mark=$MK 2>/dev/null; cp b-$T-$g/screenshots/default.png b-$T-$g.png 2>/dev/null ) & done; wait
for g in "$@"; do printf '%-9s %-8s ' $T $g; python3 top.py $B/amiberry b-$T-$g/p.m1 b-$T-$g/p.m0 0 100; done
