#!/bin/sh
# Downloads the free/shareware Amiga games used for training from Aminet into $PGO_DIR and builds the volumes the emulator mounts.
# Needs curl, 7z, zip. The Kickstart is YOURS: symlink it as $PGO_DIR/run/bios/kick31-a1200.zip (never copied into a repo).
set -e
PGO_DIR=${PGO_DIR:-/opt/pandorydx/ports/amiberry/pgo}; mkdir -p "$PGO_DIR/dl" "$PGO_DIR/games" "$PGO_DIR/work" "$PGO_DIR/run/bios"; cd "$PGO_DIR"
for f in game/demo/Gloom3demo game/shoot/AB3D2_TKG game/demo/GloomDemo game/demo/GeneticSpecies_Demo4; do [ -f dl/$(basename $f).lha ] || curl -fsSL -o dl/$(basename $f).lha https://aminet.net/$f.lha; done
for a in Gloom3demo AB3D2_TKG GloomDemo GeneticSpecies_Demo4; do 7z x -y -ogames dl/$a.lha >/dev/null; done
chmod -R a+rwX games; find games -type f -exec chmod a+x {} +           # the Amiga "execute" flag comes from the host x bit
# Host directories do not enumerate under qemu-user: games and boot volumes are mounted as zips (see README.md)
(cd games && rm -f ../games.zip && zip -qr -X ../games.zip .)
mk() { g=$1; shift; rm -rf boot-$g; mkdir -p boot-$g/S; unzip -qo "$BOOTDATA" 'C/*' 'Libs/*' 'Devs/system-configuration' -d boot-$g
  printf '%s\n' "FailAt 21" "echo \"start $g\" >DH2:rc-$g.txt" "$@" "echo \"returned rc=\$RC\" >>DH2:rc-$g.txt" "wait 3000" > boot-$g/S/startup-sequence
  chmod -R a+rwX boot-$g; find boot-$g -type f -exec chmod a+x {} +; (cd boot-$g && rm -f ../boot-$g.zip && zip -qr -X ../boot-$g.zip .); }
BOOTDATA=${BOOTDATA:-$PGO_DIR/../src/whdboot/boot-data.zip}
mk gloom3 "Assign Gloom3: DH1:Gloom3demo" "cd DH1:Gloom3demo" "Gloom_III >DH2:out-gloom3.txt"
mk gloom "cd DH1:gloomdemo" "gloomdemo >DH2:out-gloom.txt"
for g in gloom3 gloom; do sh "$(dirname "$0")/mkconf.sh" $g; done
echo "setup done: $PGO_DIR"
