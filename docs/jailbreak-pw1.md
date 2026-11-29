# Jailbreaking a Kindle Paperwhite 1 on firmware 5.6.1.1

What actually worked on a **Paperwhite 1 (2012, serial prefix B024)** that
shipped on **5.6.1.1**. There is no usable open-source firmware for this
device; the jailbreak plus KUAL extensions is the practical route.

> ⚠️ You do this at your own risk. Make a full copy of the Kindle's USB drive
> first. Keep the Kindle charged above 50%.

Throughout: "copy to the Kindle" means copy to the root of the USB drive that
appears when you plug the Kindle into a computer. "Update Your Kindle" is under
**Menu → Settings → Menu → Update Your Kindle**.

## Downloads

| File | Source |
|---|---|
| `update_kindle_5.3.3.bin` (official, for downgrade) | https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.3.3.bin |
| `update_kindle_5.6.1.1.bin` (official, to go back up) | https://s3.amazonaws.com/G7G_FirmwareUpdates_WebDownloads/update_kindle_5.6.1.1.bin |
| K5 jailbreak 1.16.N | [MobileRead: K5 jailbreak thread](https://www.mobileread.com/forums/showthread.php?t=186645) (`kindle-jailbreak-1.16.N-r*.tar.xz`) |
| Universal hotfix | https://github.com/KindleModding/Hotfix/releases/latest (`Update_hotfix_universal.bin`) |
| KUAL + MRPI | [MobileRead: KUAL](https://www.mobileread.com/forums/showthread.php?t=203326), [MRPI](https://www.mobileread.com/forums/showthread.php?t=251143) |
| USBNetwork 0.22.N | [MobileRead: snapshots thread](https://www.mobileread.com/forums/showthread.php?t=225030) (`kindle-usbnet-0.22.N-r*.tar.xz`) |

## 1. Downgrade to 5.3.3

1. Turn on **airplane mode** so the Kindle doesn't auto-update.
2. Copy `update_kindle_5.3.3.bin` to the Kindle.
3. **Keep the USB cable plugged in** and hold the power button ~40 s until the
   Kindle restarts and installs the update. On a PW1, "Update Your Kindle"
   refuses to downgrade, but a forced restart picks the file up.
   *If you unplug it, the Kindle may delete the file before it installs; just
   copy it again.*
4. It boots into 5.3.3.

## 2. Jailbreak

1. Extract the jailbreak archive and copy the contents of
   `kindle-5.4-jailbreak.zip` to the Kindle root.
2. Eject, then run **Update Your Kindle**. The screen shows `**** JAILBREAK ****`.

## 3. Hotfix, then back to 5.6.1.1

On 5.3.3, KUAL fails with *"Class not signed by valid developer certificate"*,
and custom `.bin` packages are rejected. The way out:

1. Copy `Update_hotfix_universal.bin` to the Kindle and run **Update Your Kindle**.
2. Copy the official `update_kindle_5.6.1.1.bin` and run **Update Your Kindle**.
   The jailbreak survives this update thanks to the hotfix.

## 4. KUAL, MRPI, USBNetwork

1. Copy `KUAL-KDK-2.0.azw2` (from the KUAL archive) into `documents/` and
   copy the MRPI `extensions/` and `mrpackages/` folders to the Kindle root.
2. Open KUAL from the library. On 5.6.1.1 (after the hotfix) it starts normally.
3. Copy `Update_usbnet_0.22.N_install_touch_pw.bin` (the PW1 uses the
   `touch_pw` build) into `mrpackages/`, then in KUAL:
   **Helper → Install MR Packages**.

### SSH over WiFi

Edit `/mnt/us/usbnet/etc/config` (`usbnet/etc/config` on the USB drive):

```sh
USE_WIFI="true"
USE_WIFI_SSHD_ONLY="true"
```

Put your public key in `usbnet/etc/authorized_keys`. The PW1's dropbear is old:
use an RSA key and connect with

```sh
ssh -o PubkeyAcceptedAlgorithms=+ssh-rsa -o HostKeyAlgorithms=+ssh-rsa root@<kindle-ip>
```

Then **unplug the USB cable** and toggle USBNetwork in KUAL. It refuses with
*"must not be plugged in"* while the cable is connected.

## Useful references

- https://blog.macleod.systems/jailbreaking-a-kindle-paperwhite-1-5th-gen-model-ey21-on-firmware-5-6-1-1-what-actually-worked/
- https://d0048.github.io/blog/2017/02/16/downgrade-kindle-paper-white1-pw-from-the-system-version-5-6-1-1-for-jailbreak/
- https://wiki.mobileread.com/wiki/Kindle_Serial_Numbers
