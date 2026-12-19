# Changelog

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
