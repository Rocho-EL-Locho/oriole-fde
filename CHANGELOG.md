# Changelog

## 0.1.3 (2026-12-19)

- Throttle times are read as 64-bit values (`throttle64` of Android's `ReadResponse`, falling back to `throttle32`).
  From the 16th failed attempt on the Titan M2 waits longer than 2^32 ms and sets `throttle32` to 0xffffffff; the old
  32-bit arithmetic then showed a wait of 0 s.
- The unlock screen shows long waits in minutes, hours or days instead of seconds.
- `oriole-weaver timeout SLOT`: remaining throttle time of a slot (Weaver `GetTimeout`, method 5).
- How the Titan M2 throttles (reverse engineered from its firmware): wait after the 5th failed attempt 1 min, then
  5 min, 15 min, 30 min, 90 min, 4 h, 12 h, 36 h, 4 days, 13 days, 41 days, 123 days, 1, 3 and 9 years. A wrong key the
  chip still remembers from the last failed attempts (up to 16) is answered with "wrong key" but not counted again,
  so repeating the same wrong PIN never throttles. The counter is stored before the key is compared and reset by
  the right key; the wait starts again from the beginning after a restart of the chip.
- Checked on a Pixel 6 on a spare slot: the same wrong PIN twice counts once, the 5th different wrong PIN gives a
  60 s wait, the next attempt is throttled, after the wait the right PIN opens.

## 0.1.2 (2026-12-19)

- A PIN is now 4 to 16 digits (like Android's PIN); `enroll` refuses anything else. At unlock, input that is not such a
  PIN is only tried as the recovery passphrase and never sent to the Titan M2. Before, every input went to Weaver
  first, so typing the recovery passphrase counted as a failed attempt on the PIN slot and lengthened its wait time.

## 0.1.1 (2026-12-19)

- The initramfs gets a small `cryptsetup` stand-in (`/sbin/cryptsetup`, from `/usr/share/oriole-fde/cryptsetup-shim`).
  Without any `cryptsetup` in the initramfs (postmarketos-base-nofde) the postmarketOS init never switched to
  `/dev/mapper/root` after the hook had opened it and tried to mount the LUKS partition itself. The stand-in answers
  only `isLuks` and `status`; it refuses `open`, so a plain `cryptsetup open` can never map the container with the
  wrong IVs.
- README: do **not** list the root in `/etc/crypttab`. systemd's cryptsetup generator makes `dev-mapper-root.device`
  require the instance `root` of `systemd-cryptsetup@.service` even with `noauto`; that service does not recognise the inlinecrypt
  mapping as active, asks for a passphrase through Plymouth and blocks the boot forever.
- Checked on a Pixel 6 re-installed with an encrypted root (first boot through FMP, PIN bound to Weaver).

## 0.1.0 (2026-12-19)

First release.

- `oriole-fde`: LUKS2 container for the Pixel 6 root partition with Android-like key handling. PIN -> scrypt ->
  Weaver in the Titan M2 (via `/dev/gsc0`) -> HMAC chain -> LUKS2 key slot; recovery passphrase in key slot 0.
  Commands `format`, `enroll`, `add-keyfile`, `open`, `close`, `status`.
- Data path through dm-inlinecrypt on the UFS inline crypto engine (FMP), with fallback to dm-crypt; same on-disk
  format in both cases (aes-xts-plain64, 4096-byte sectors, iv_large_sectors).
- `oriole-weaver`: debug tool for the Weaver app (config, read, write, erase); shares `weaver.h` with `oriole-fde`.
- `oriole-fde-charging`: charging display for the initramfs (powered off on the cable, `androidboot.mode=charger`).
- mkinitfs hook, files and modules lists, initramfs modprobe configuration and a German keyboard layout for unl0kr.
