#!/bin/sh
# oriole-fde in the initramfs (hooks-extra, runs after mount_subpartitions and before unlock_root_partition):
# opens the root itself as /dev/mapper/root - with the PIN (Weaver in the Titan M2) and FMP. postmarketOS then
# sees "root" already active and calls neither fde-unlock nor `cryptsetup open` (which would misread our format).
# Without an oriole container (subsystem oriole-inline) the hook does nothing.
log() { echo "oriole-fde: $*"; echo "oriole-fde: $*" > /dev/kmsg 2>/dev/null; }

[ -e /dev/mapper/root ] && exit 0
dev=
for d in $(blkid -t TYPE=crypto_LUKS -o device 2>/dev/null); do
	oriole-fde status "$d" >/dev/null 2>&1 && { dev=$d; break; }
done
[ -n "$dev" ] || exit 0
log "container $dev"

# ACPM mailbox first: without it ACPM waits, and with it all PMIC regulators (panel bucka, touch ldo26m) - 2026-12-19.
# Then the Titan M2 (/dev/gsc0) and the display; the touch (fts, built in) appears as soon as the panel is there.
modprobe -a exynos_mailbox gsa_aoc gs101_drm 2>/dev/null
i=0
while [ $i -lt 150 ]; do
	[ -e /dev/gsc0 ] && ls /sys/class/drm/card*-DSI-1 >/dev/null 2>&1 &&
		grep -qs fts /sys/class/input/*/name && break
	sleep 0.1; i=$((i + 1))
done
log "after $((i / 10)) s: gsc0 $([ -e /dev/gsc0 ] && echo yes || echo no), display $(ls -d /sys/class/drm/card*-DSI-1 2>/dev/null | wc -l), touch $(grep -ls fts /sys/class/input/*/name | wc -l)"
[ -e /dev/gsc0 ] || log "/dev/gsc0 missing - only the recovery passphrase works"
# Let udev finish first: if unl0kr starts while udev is still announcing the new touch, libinput sees the device
# twice (enumeration + announcement) and every tap arrives twice (2026-12-19).
udevadm settle -t 10 2>/dev/null

plymouth --ping 2>/dev/null && plymouth hide-splash
# Powered off on the cable (androidboot.mode=charger): charging display like Android, before unlocking. If it ends
# with "boot normally" (power button held 2 s), /run/oriole-charging-mode-end records that for the oriole-system
# generator (otherwise the charging display would come up once more after unlocking); cable unplugged = it powers
# off by itself. /oriole-fde-test.charging forces it (RAM test images only).
if grep -qs '^androidboot\.mode = "charger"' /proc/bootconfig || [ -e /oriole-fde-test.charging ]; then
	log "charging mode"
	# Plymouth (boot splash) would otherwise hold the display: the picture in the framebuffer would only show up
	# after off/on (2026-12-19)
	plymouth quit 2>/dev/null
	oriole-fde-charging start 2>>/run/oriole-fde-charging.log
	rc=$?
	echo "exit $rc" >> /run/oriole-fde-charging.log
	[ "$rc" = 0 ] && touch /run/oriole-charging-mode-end
fi
# Test key only in RAM images, never in the flashed initramfs. With /oriole-fde-test.fallback only after 120 s
# without valid input (PIN tests with a way back), otherwise immediately.
if [ -r /oriole-fde-test.key ] && [ -e /oriole-fde-test.fallback ]; then
	(sleep 120
	 [ -e /dev/mapper/root ] || { log "120 s without input: test key"
		oriole-fde open "$dev" root --keyfile /oriole-fde-test.key </dev/null; killall unl0kr 2>/dev/null; }) &
fi
n=0
msg="Enter the PIN"
while [ ! -e /dev/mapper/root ]; do
	if [ -r /oriole-fde-test.key ] && [ ! -e /oriole-fde-test.fallback ] && [ $n -eq 0 ]; then
		oriole-fde open "$dev" root --keyfile /oriole-fde-test.key </dev/null && break
		log "test key does not match"
	fi
	CRYPTTAB_SOURCE="$dev" CRYPTTAB_TRIED="$n" unl0kr -m "$msg" | oriole-fde open "$dev" root
	rc=$?
	[ -e /dev/mapper/root ] && break
	log "attempt $n: result $rc"
	n=$((n + 1))
	# Message for the next attempt; oriole-fde leaves the Titan M2 throttle time in /run/oriole-fde.wait
	w=$(cat /run/oriole-fde.wait 2>/dev/null); w=${w:-0}
	# the Titan M2 waits 1 min after the 5th wrong PIN, then 5 min, 15 min, 30 min ... up to years
	if [ "$w" -ge 172800 ]; then t="$(((w + 86399) / 86400)) days"
	elif [ "$w" -ge 7200 ]; then t="$(((w + 3599) / 3600)) hours"
	elif [ "$w" -ge 120 ]; then t="$(((w + 59) / 60)) minutes"
	else t="$w s"; fi
	case "$rc:$w" in
	3:*) msg="Too many attempts. Wait $t, then enter the PIN." ;;
	2:0) msg="Wrong PIN." ;;
	2:*) msg="Wrong PIN. Next attempt in $t." ;;
	*) msg="Could not unlock (error $rc). Enter the PIN or the recovery password." ;;
	esac
done
log "root unlocked"
exit 0
