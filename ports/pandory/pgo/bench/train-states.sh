#!/bin/bash
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# train-states.sh <instrumented amiberry> <frames> <games...>: plays each game from its savestate, JIT on, in parallel; profiles in $S/gcda/<game>
cd $S; B=$1; N=$2; shift 2; unset QEMU; export AMIBERRY_PGO_FRAMES=1; mkdir -p gcda
K=""; for ((f=20; f<N-60; f+=100)); do # walk, turn both ways, fire
	K+="$f:82:d;$((f+30)):82:u;$((f+32)):79:d;$((f+44)):79:u;$((f+46)):4:d;$((f+52)):4:u;$((f+56)):80:d;$((f+66)):80:u;$((f+70)):81:d;$((f+80)):81:u;$((f+84)):4:d;$((f+94)):4:u;"; done
i=0; for g in "$@"; do rm -rf gcda/$g; i=$((i+1)) # every second game with the frame skip's late frames in its profile
(AMIBERRY_FRAMESKIP=$((i%2)) AMIBERRY_PGO_KEYS="$K$N:shot;$((N+3)):quit" GCOV_DIR=$S/gcda/$g timeout ${SECS:-110} sh rung.sh $B vol/$g.b.uae ${SECS:-105} $S/t-$g 2>/dev/null; echo "$g: $(find gcda/$g -name '*.gcda' 2>/dev/null | wc -l) profile files, $(grep -a 'pgo keys' t-$g/log.txt | tail -1)") & done; wait
