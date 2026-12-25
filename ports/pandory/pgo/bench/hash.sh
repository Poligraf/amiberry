#!/bin/bash
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# hash.sh <binary> <tag> <games>: same input as bench.sh, no profiler, per-frame hashes -> h-<tag>-<game>.txt
cd $S; B=$1; T=$2; shift 2; unset QEMU; export AMIBERRY_FRAMESKIP=0 AMIBERRY_PGO_FRAMES=1 AMIBERRY_PGO_HASH=1
for g in "$@"; do (AMIBERRY_PGO_KEYS="10:79:d;40:79:u;45:4:d;50:4:u;90:82:d;110:82:u;120:4:d;130:4:u;250:quit" timeout 70 sh rung.sh $B vol/$g.b.uae 60 $S/h-$T-$g 2>/dev/null; grep -a 'pgo hash' h-$T-$g/log.txt | sed 's/.*pgo hash/hash/' > h-$T-$g.txt) & done; wait; wc -l h-$T-*.txt | tail -1
