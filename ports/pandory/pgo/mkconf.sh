#!/bin/sh
# mkconf.sh <game> -> run/conf/<game>.uae  (A1200 AGA, 68020, no JIT: trains the interpreter; bench/ trains the JIT)
# Host directories do not enumerate under qemu-user (names come back empty), zip volumes do: boot and games are zips, DH2 is a host dir for logs only.
P=${PGO_DIR:-/opt/pandorydx/ports/amiberry/pgo}; C=$P/run/conf/$1.uae
sed -e '/^uaehf0=/d' -e '/^filesystem2=/d' -e 's/cachesize=16384/cachesize=0/' $P/run/conf/pgo.uae > $C
for l in "DH0:DH0:$P/boot-$1.zip,10" "DH1:Games:$P/games.zip,0" "DH2:Work:$P/work,0"; do
  echo "filesystem2=rw,$l" >> $C
done
echo "uaehf0=dir,rw,DH0:DH0::$P/boot-$1.zip,10" >> $C
echo "uaehf1=dir,rw,DH1:Games:$P/games.zip,0" >> $C
echo "uaehf2=dir,rw,DH2:Work:$P/work,0" >> $C
