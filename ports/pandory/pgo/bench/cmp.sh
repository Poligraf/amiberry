#!/bin/bash
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# cmp.sh <tagA> <tagB> <games>
cd $S; A=$1; B=$2; shift 2
for g in "$@"; do echo "$g: frames $(wc -l < h-$B-$g.txt), picture differs in $(diff <(cut -d' ' -f2-4 h-$A-$g.txt) <(cut -d' ' -f2-4 h-$B-$g.txt) | grep -c '^<'), ram in $(diff <(cut -d' ' -f2,6 h-$A-$g.txt) <(cut -d' ' -f2,6 h-$B-$g.txt)| grep -c '^<'), first pic diff $(diff <(cut -d' ' -f2-4 h-$A-$g.txt) <(cut -d' ' -f2-4 h-$B-$g.txt) | grep '^<' | head -1 | cut -d' ' -f2)"; done
