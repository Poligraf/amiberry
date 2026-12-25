#!/bin/bash
S=${BENCH_DIR:?set BENCH_DIR to the bench work folder (README.md)}; export S
# mkg.sh <name> <gamedir> <amiga command lines...>
P=/opt/pandorydx/ports/amiberry/pgo; n=$1; d=$2; shift 2
rm -rf $S/vol/b-$n; mkdir -p $S/vol/b-$n/S $S/vol/w-$n; cp -r $P/boot-gloom3/. $S/vol/b-$n/ 
printf '%s\n' "FailAt 21" "Stack 200000" "Assign T: RAM:" "cd DH1:" "$@" "echo \"rc=\$RC\" >DH2:rc.txt" "wait 3000" > $S/vol/b-$n/S/startup-sequence
chmod -R a+rwX $S/vol/b-$n "$d"; find $S/vol/b-$n "$d" -type f -exec chmod a+x {} +
rm -f $S/vol/b-$n.zip $S/vol/$n.zip; (cd $S/vol/b-$n && zip -qr -X ../b-$n.zip .); (cd "$d" && zip -qr -X $S/vol/$n.zip .)
sed -e '/^uaehf/d' -e '/^filesystem2=/d' -e 's/^cachesize=.*/cachesize=16384/' $P/run/conf/gloom3.uae > $S/vol/$n.uae
i=0; for l in "DH0:DH0:$S/vol/b-$n.zip,10" "DH1:Games:$S/vol/$n.zip,0" "DH2:Work:$S/vol/w-$n,0"; do echo "filesystem2=rw,$l" >> $S/vol/$n.uae; echo "uaehf$i=dir,rw,$(echo $l | sed 's/\(DH.:[^:]*:\)/\1:/')" >> $S/vol/$n.uae; i=$((i+1)); done
