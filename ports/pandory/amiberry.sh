#!/bin/sh
# Amiberry launcher for Pandory DX. Lives in <card>/roms_pandory/scripts/; the game is in <card>/pandory/amiberry/.
BIN_NAME="amiberry"
GAME_DIR=""
for DIR in \
    "/media/usb0/pandory/amiberry" \
    "/media/sdcard/pandory/amiberry" \
    "/mnt/sdcard/pandory/amiberry" \
    "/media/mmcblk1p1/pandory/amiberry"
do
    if [ -x "${DIR}/${BIN_NAME}" ]; then GAME_DIR="$DIR"; break; fi
done
if [ -z "$GAME_DIR" ]; then echo "ERROR: Could not find ${BIN_NAME}" >&2; exit 1; fi
cd "$GAME_DIR" || exit 1
for GOV in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    echo performance > "$GOV" 2>/dev/null
done
# Test build: the log is written to amiberry.log in the game folder. An empty file named "nolog" in the game folder turns it off.
if [ -e "${GAME_DIR}/nolog" ]; then LOG=/dev/null; else LOG="${GAME_DIR}/amiberry.log"; fi
echo "governor: $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)" > "$LOG"
echo "stack limit: $(ulimit -s), $(grep -E 'MemAvailable|MemFree' /proc/meminfo 2>/dev/null | head -1)" >> "$LOG"
# Sound (CLAUDE.md 8.1): the stock sound setup first, then the stock card. SDL's "default" can be busy and the game would be mute.
[ -x /usr/bin/av_config_hp.sh ] && /usr/bin/av_config_hp.sh --set-playback internal >/dev/null 2>&1
amixer cset name='Playback Path' 'HP' >/dev/null 2>&1
AUDIODEV=internal; export AUDIODEV
HOLD=""; for P in $(fuser /dev/snd/pcmC*p 2>/dev/null); do case "$P" in *[!0-9]*) continue;; esac; HOLD="$HOLD $P($(cat /proc/$P/comm 2>/dev/null))"; done   # BusyBox fuser: no -v
echo "audio: /tmp/alsa_device.cfg = $(cat /tmp/alsa_device.cfg 2>/dev/null), AUDIODEV=$AUDIODEV, card held by:${HOLD:- nobody}, mixer $(amixer cget name='Master Playback Volume' 2>/dev/null | sed -n 's/.*: values=//p')" >> "$LOG"
# Amiberry keeps everything (conf, kickstarts, floppies, saves) in the folder it starts in. The device sets XDG_DATA_HOME,
# which would win over that, so point both directories at the game folder.
unset XDG_DATA_HOME
AMIBERRY_DATA_DIR="$GAME_DIR"; AMIBERRY_HOME_DIR="$GAME_DIR"; export AMIBERRY_DATA_DIR AMIBERRY_HOME_DIR
# Games and Kickstart live on the card, outside the game folder: <card>/roms_pandory/amiga/ (disks, hard files, CD images, WHDLoad)
# and <card>/roms_pandory/bios/ (Kickstart ROMs). The card's name differs per device, so write the paths into amiberry.conf each start.
CARD="${GAME_DIR%%/pandory/*}"
CONF="${GAME_DIR}/conf/amiberry.conf"
mkdir -p "$CARD/roms_pandory/amiga" "$CARD/roms_pandory/bios" "${GAME_DIR}/conf" 2>/dev/null
if [ -f "$CONF" ]; then grep -vE '^(rom_path|floppy_path|harddrive_path|cdrom_path|lha_path)=' "$CONF" > "$CONF.new" 2>/dev/null; else : > "$CONF.new"; fi
{ echo "rom_path=$CARD/roms_pandory/bios/"; echo "floppy_path=$CARD/roms_pandory/amiga/"; echo "harddrive_path=$CARD/roms_pandory/amiga/"; echo "cdrom_path=$CARD/roms_pandory/amiga/"; } >> "$CONF.new"
mv "$CONF.new" "$CONF"
echo "paths: bios $CARD/roms_pandory/bios/ ($(ls "$CARD/roms_pandory/bios" 2>/dev/null | wc -l) files), amiga $CARD/roms_pandory/amiga/ ($(ls "$CARD/roms_pandory/amiga" 2>/dev/null | wc -l) files)" >> "$LOG"
# AMIBERRY_PROFILE=1: a "profile:" line with the frame timing every 120 frames (test build). AMIBERRY_FRAMESKIP=0 switches the automatic
# frame skip off (it only leaves out pictures when the game runs late, never two in a row).
set -- ./"$BIN_NAME" "$@"
# libs/ holds SDL2_image for the Pandora Box DX 1.1 (board K6216), which does not have it. The box's own libraries come first, so every other box uses its own.
HOME="$GAME_DIR" \
LD_LIBRARY_PATH="${LD_LIBRARY_PATH:+$LD_LIBRARY_PATH:}/lib:/usr/lib:$GAME_DIR/libs" \
AMIBERRY_PROFILE=1 \
    "$@" >> "$LOG" 2>&1
EXIT_CODE=$?
echo "${BIN_NAME} exit code: $EXIT_CODE (128 + n: killed by signal n)" >> "$LOG"
unset BIN_NAME GAME_DIR DIR GOV LOG HOLD P
exit "$EXIT_CODE"
