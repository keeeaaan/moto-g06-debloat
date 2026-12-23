# Replacing Google Play Services with microG — the plan for this Moto G06 (`lagos`)

Status: **parked until a Linux PC / live-USB boot is available.** Everything below is the researched route
for the exact phone (Moto G06 2025, `lagos`, Android 15, build `VVOB35.78-66`). No root, no unlock was attempted
on this unit yet; the phone is currently debloated + GMS-permission-hardened stock.

## Why it can't be done on locked stock Android (no APK will do it)

- Play Services is identified to apps by package name `com.google.android.gms`, shared UID 10144 and **Google's
  signing certificate**. Android only lets a package signed with Google's key (or a spoofed one) answer
  `com.google.android.gms.*` APIs. A homemade APK (or microG) signed by anyone else is rejected at install/update
  time while the preinstalled system GMS is present, and unmodified apps reject it without **signature spoofing**.
- FCM push needs device registration with Google's servers under that privileged identity. An ordinary sideloaded
  APK cannot hold those 283 privileged permissions or register as GMS.
- **microG (GmsCore)** is the real open-source mimic (FCM push, UnifiedNlp location, sign-in, partial Maps). It needs
  signature spoofing (ROM-level) to work for unmodified apps. The "no-sigspoof" / "Catfish" shortcut (copying
  Google's signing block into a system app) still requires a writable `/system` — i.e. root/Magisk. Stock locked
  Android has no supported signature-spoofing mechanism.
- Current state on this phone (locked bootloader, `ro.boot.flash.locked=1`, verified boot green, no OEM unlock
  command — MediaTek Moto G06 is not eligible for Motorola's official unlock programme).

## The known working route for Moto G06 / G06 Power (`lagos`)

Community guides exist and have been followed on this exact model (sources at the bottom):

1. **Unlock the bootloader — `kaeru` / `tanuki` exploit (Penumbra + MediaTek BROM)**
   - **Requires a Linux PC** (a live Linux USB booted on almost any x86 PC works). Windows and macOS are not
     supported by the tool; the exploit **wipes the phone** (factory reset) and trips warranty/verified-boot state.
   - Power the phone off, plug it in, run `sudo ./tanuki.sh`, press Enter twice; success = the **kaeru** logo then
     fastboot. `kaeru` is a bootloader shim that stops the bootloader re-locking on reboot.
   - **Never modify the preloader partition** afterwards (permanent brick risk). Reflashing stock bootloader/OTA
     can remove kaeru and re-lock.
2. **Choose the OS after unlock**
   - **Option A — GSI ROM with microG:** TrebleDroid AOSP 16 (or crDroid v11.16 / Android 15) GSI; root with
     KernelSU Next (patch `init_boot.img` from the exact stock build in KernelSU app, `fastboot flash init_boot`),
     Mountify metamodule, and microG installed as a system app with the no-signature-spoofing ("Catfish"/no-sigspoof)
     approach. Guide: `HenSeries/moto-g06-crdroid` → `GUIDE.md` (lists microG as system app, no sig spoofing needed).
     Known caveat in that guide: after a SIM call the mic can stay broken until reboot; GSI camera/telephony bugs vary.
   - **Option B — stock + KernelSU/Magisk + microG no-sigspoof module:** keeps Moto camera/telephony/Dolby; root
     `init_boot.img` from firmware matching the exact build (`VVOB35.78-66` for this unit — verify before flashing),
     then a microG-no-sigspoof Magisk/KernelSU module (e.g. `IsHacker003/microG_no_sigspoof`, `SelfRef/noogle-magisk`
     Catfish variant). Less tested on `lagos` than the GSI guide, so try at your own risk.
3. **Set up microG**
   - Install microG Services (`com.google.android.gms` replacement) + Companion (fake Play Store) from
     <https://github.com/microg/GmsCore/releases> or the microG F-Droid repo.
   - microG Settings: enable **Google device registration** and **Cloud Messaging**, allow background service,
     disable battery optimisation for microG, reboot, open each app once (WhatsApp/Reddit/etc.) so it registers
     for push. Push notes: `mtalk.google.com` must be reachable.
   - **App compatibility reality:** WhatsApp works with microG push (may need battery unrestricted if push fails);
     Signal/Telegram have their own push and don't care; **Snapchat** is hit-and-miss with microG (older versions
     can log in, notifications unreliable); banking/DRM apps needing Play Integrity may still refuse. microG is a
     partial reimplementation, not a full clone; it also still talks to Google for FCM registration, just far less
     than GMS.

## Requirements checklist (what we need before doing it)

- [ ] A Linux machine, or **any x86 PC + a USB stick** to boot a live Linux image (Ubuntu/Fedora live is fine — no
      installation needed). The Mac here cannot do USB passthrough to a VM and has ~1.7 GB free disk.
- [ ] USB-C **data** cable (the one used for ADB works).
- [ ] Full backup: unlock **wipes the phone** (Aurora/F-Droid app list, WhatsApp/Snapchat chats, photos, 2FA seeds,
      account logins). Screenshots/passwords/2FA recovery codes noted down.
- [ ] Phone charged > 50%, exact stock build number noted (`VVOB35.78-66`), firmware `init_boot.img` for that build
      downloaded in advance (aftermarket firmware packages vary; verify checksum/thread).
- [ ] A free evening; don't do it on a phone you need immediately.

## What's already done on the locked phone (for reference)

- User 0: 269 → 187 packages; user 10: 292 → 203. Play Store, OTA, Gboard, Find My Device, Google Home, Google One,
  Wallet, Carrier Services, Photos, Chrome, Gmail/Drive/Maps/YouTube/etc. removed (reversible via `restore.sh`).
- GMS/GSF hardened: 23 dangerous runtime permissions revoked per profile (only location, phone state, accounts,
  activity recognition, Bluetooth connect remain); AdServices / On-Device Personalization / Federated Compute and
  the other ad-tech packages removed (they were pre-uninstalled on user 0).
- HeliBoard keyboard, Brave default browser, Fossify Gallery installed. Screen auto-lock off.
- If you ever want to try life **without any GMS right now** (no microG): uninstall `com.google.android.gms` +
  `com.google.android.gsf` for user 0 with `pm uninstall -k --user 0 …` (undo: `pm install-existing --user 0 …`).
  Expect: 12 of the 18 third-party apps on user 0 request FCM → no instant push; Snapchat likely refuses to work;
  WhatsApp (user 10) may keep working via its own socket with battery optimisation off. Core FOSS replacements for
  Phone/Contacts/Messages/Calendar/Maps (Fossify suite, Organic Maps) can be installed from F-Droid first.

## Sources (checked 2026-12-23)

- XDA unlock thread (kaeru/tanuki, Linux only, wipes): <https://xdaforums.com/t/unlock-bootloader-motorola-motorola-g06-g06-power-lagos.4780825>
- DroidWin write-up: <https://droidwin.com/how-to-unlock-bootloader-on-motorola-g06-power-via-exploit>
- Moto G06 GSI + microG + KernelSU guide: <https://github.com/HenSeries/moto-g06-crdroid> (`GUIDE.md`)
- microG GmsCore: <https://github.com/microg/GmsCore> · signature spoofing:
  <https://github.com/microg/GmsCore/wiki/Signature-Spoofing> · releases: <https://github.com/microg/GmsCore/releases>
- No-signature-spoofing microG modules (root required): <https://github.com/IsHacker003/microG_no_sigspoof>,
  <https://github.com/SelfRef/noogle-magisk>
- microG on stock without spoofing is not supported (same conclusion from the microG wiki and community threads).
