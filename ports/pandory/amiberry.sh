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
set -- ./"$BIN_NAME" "$@"
HOME="$GAME_DIR" \
    "$@" >> "$LOG" 2>&1
EXIT_CODE=$?
echo "${BIN_NAME} exit code: $EXIT_CODE (128 + n: killed by signal n)" >> "$LOG"
unset BIN_NAME GAME_DIR DIR GOV LOG HOLD P
exit "$EXIT_CODE"
