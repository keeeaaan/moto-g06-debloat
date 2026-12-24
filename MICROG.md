# Replacing Google Play Services with microG - the plan for this Moto G06 (`lagos`)

Status: **post-reset rebuild done 2026-12-23 20:51** - factory reset (forced by the sdksandbox bootloop) left user 0
stock then the safe rebuild removed GMS/GSF + Google Phone/Messages/Contacts/Clock again (user 0 = 192 packages, zero
GMS procs, Fossify defaults). microG itself still waits for Linux day. Historical (19:55-20:19): GMS/GSF were uninstalled on both profiles; microG itself waits for a Linux PC /
live-USB boot (no Linux machine at home right now) - planned for tomorrow, 2026-12-24.**
> **20:20 update:** a final purge of Moto/Google leftovers worked on-device (user 0 = 171, user 10 = 190; Fossify
> Launcher/Phone/Messages + Brave + eSpeak NG as defaults) but the reboot after removing
> `com.google.android.sdksandbox` put the phone in a system_server crash loop - that package is boot-critical
> (PackageManagerService requires exactly one sdk sandbox package before `pm` exists). The phone needs a factory reset
> via Recovery (wipes data, restores stock/GMS). After reset: redo the safe debloat lists (never sdksandbox,
> devicelockcontroller, or overlays), or go straight for the unlock → microG route when Linux is available. Everything below is the researched route for the exact phone (Moto G06 2025,
`lagos`, Android 15, build `VVOB35.78-66`). No root, no unlock attempted yet; the phone is currently debloated +
GMS-permission-hardened stock, with FOSS replacements pre-installed (see "Done now" below).

## Why it can't be done on locked stock Android (no APK will do it)

- Play Services is identified to apps by package name `com.google.android.gms`, shared UID 10144 and **Google's
  signing certificate**. Android only lets a package signed with Google's key (or a spoofed one) answer
  `com.google.android.gms.*` APIs. A homemade APK (or microG) signed by anyone else is rejected at install/update
  time while the preinstalled system GMS is present, and unmodified apps reject it without **signature spoofing**.
- FCM push needs device registration with Google's servers under that privileged identity. An ordinary sideloaded
  APK cannot hold those 283 privileged permissions or register as GMS.
- **microG (GmsCore)** is the real open-source mimic (FCM push, UnifiedNlp location, sign-in, partial Maps). It needs
  signature spoofing (ROM-level) to work for unmodified apps. The "no-sigspoof" / "Catfish" shortcut (copying
  Google's signing block into a system app) still requires a writable `/system` - i.e. root/Magisk. Stock locked
  Android has no supported signature-spoofing mechanism.
- Current state on this phone (locked bootloader, `ro.boot.flash.locked=1`, verified boot green, no OEM unlock
  command - MediaTek Moto G06 is not eligible for Motorola's official unlock programme).

## The known working route for Moto G06 / G06 Power (`lagos`)

Community guides exist and have been followed on this exact model (sources at the bottom):

1. **Unlock the bootloader - `kaeru` / `tanuki` exploit (Penumbra + MediaTek BROM)**
   - **Requires a Linux PC** (a live Linux USB booted on almost any x86 PC works). Windows and macOS are not
     supported by the tool; the exploit **wipes the phone** (factory reset) and trips warranty/verified-boot state.
   - Power the phone off, plug it in, run `sudo ./tanuki.sh`, press Enter twice; success = the **kaeru** logo then
     fastboot. `kaeru` is a bootloader shim that stops the bootloader re-locking on reboot.
   - **Never modify the preloader partition** afterwards (permanent brick risk). Reflashing stock bootloader/OTA
     can remove kaeru and re-lock.
2. **Choose the OS after unlock**
   - **Option A - GSI ROM with microG:** TrebleDroid AOSP 16 (or crDroid v11.16 / Android 15) GSI; root with
     KernelSU Next (patch `init_boot.img` from the exact stock build in KernelSU app, `fastboot flash init_boot`),
     Mountify metamodule, and microG installed as a system app with the no-signature-spoofing ("Catfish"/no-sigspoof)
     approach. Guide: `HenSeries/moto-g06-crdroid` → `GUIDE.md` (lists microG as system app, no sig spoofing needed).
     Known caveat in that guide: after a SIM call the mic can stay broken until reboot; GSI camera/telephony bugs vary.
   - **Option B - stock + KernelSU/Magisk + microG no-sigspoof module:** keeps Moto camera/telephony/Dolby; root
     `init_boot.img` from firmware matching the exact build (`VVOB35.78-66` for this unit - verify before flashing),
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

## Plan for tomorrow (2026-12-24)

1. **Backup first - the unlock wipes the phone.** Photos/videos (Fossify Gallery + DCIM/Pictures), documents/downloads,
   WhatsApp/Snapchat chats (export/chat backup), 2FA authenticator seeds/recovery codes, contacts, SMS/call logs if
   wanted, and a written list of installed apps + logins. Note anything on the dormant "Personal" profile (user 10 -
   Brave/WhatsApp/VPN etc. live there) - a factory reset wipes both profiles.
2. **Linux live USB.** Any x86 PC + a USB stick booting Ubuntu/Fedora live (nothing installed to its disk).
   Download `tanuki-lagos` (XDA thread in Sources) and verify it's the genuine attachment; copy to the live session.
3. **Unlock** with `sudo ./tanuki.sh` (phone powered off, then plugged in; Enter twice). Success = kaeru logo →
   fastboot. **Do not touch the preloader partition.** Get the exact stock firmware for `VVOB35.78-66` (or the
   matching firmware channel) downloaded in advance for `init_boot.img` / recovery.
4. **Root + microG (pick one on the day):**
   - *Stock + KernelSU Next* (keeps Moto camera/telephony/Dolby): push `init_boot.img` from the exact firmware to the
     phone, patch in KernelSU app, `fastboot flash init_boot`, boot, then install a microG-no-sigspoof module
     (Catfish) + microG Services/Companion.
   - *GSI* (HenSeries/moto-g06-crdroid guide): TrebleDroid AOSP 16 GSI + KernelSU Next + microG as system app
     (no sig spoofing needed). Caveats: mic can break after SIM calls until reboot; camera/telephony GSI quirks.
5. **microG setup:** microG Services (`com.google.android.gms`) + Companion; enable Google device registration and
   Cloud Messaging, allow background, battery unrestricted, reboot, open WhatsApp/Reddit/etc. once so they register;
   check push with screen off. `mtalk.google.com` must be reachable. Snapchat may still refuse; keep a fallback plan
   (it can be reinstalled but may not log in without GMS/Play Integrity).
6. **Restore** data/apps from backup; reinstall HeliBoard, Brave, Fossify apps, Aurora/F-Droid; verify calls, SMS,
   camera, mic, notifications, Bluetooth (remember Developer options → Enable Bluetooth HCI snoop log stays Disabled).
7. **Rollback plan:** stock firmware flash via fastboot/Penumbra if the phone won't boot; keep backups and firmware
   files on the Linux USB/Mac.

## Google is already out (2026-12-23 19:55-20:00)

- Removed from **both** profiles (user 0 + user 10): `com.google.android.gms`, `com.google.android.gsf`,
  `com.google.android.dialer`, `com.google.android.apps.messaging`, `com.google.android.contacts`,
  `com.google.android.deskclock`, `com.google.android.setupwizard` (`lists/google-out.tsv`; logs
  `results/debloat-google-out-u0.tsv`, `-u10.tsv`). Counts went 195 → **188** (u0) and 211 → **204** (u10) if
  SetupWizard stays away; 189 / 205 while this ROM force-restores SetupWizard at boot.
- Roles set on both profiles: **SMS = org.fossify.messages, DIALER = org.fossify.phone, BROWSER = com.brave.browser**,
  HOME = Moto Launcher. Runtime permissions pre-granted to the Fossify suite + Organic Maps. Contacts data stays in
  `com.android.providers.contacts` (untouched).
- Phone booted **twice** without GMS/GSF with Bluetooth ON, HeliBoard, screen auto-lock off, launcher up and zero
  GMS processes.
- **SetupWizard quirk (verified after reboot #4 at 20:12):** Motorola/MTK force-restores/re-enables
  `com.google.android.setupwizard` on every boot (`installed=true enabled=0`) - `pm uninstall -k --user 0`,
  `pm disable-user` (installed or not) and `pm suspend` are all reset at boot; `pm hide` is refused and shell cannot
  disable its `PairingBootReceiver` component. Because GSF is gone that receiver crashes **once per boot** in the
  background (`SecurityException: Failed to find provider com.google.android.gsf.gservices`) - silent, no dialog or
  notification, phone boots normally in ~20 s; it is the only crash-buffer entry. Left as-is until microG/GSI; the
  alternative is re-installing `com.google.android.gsf` only, which is not worth putting a Google framework back for.
  (Also confirmed: the earlier USB disappearance for ~7-10 min after reboot is a USB-hub re-enumeration quirk of the
  monitor hub - the phone booted fine on its own each time.)
- **Post-reboot verification (20:12):** `boot_completed=1`; counts u0 = **189**, u10 = **205** (188/204 excluding the
  ROM-restored SetupWizard); roles persist (SMS=Fossify Messages, DIALER=Fossify Phone, BROWSER=Brave); Bluetooth ON;
  HeliBoard default; screen timeout max; zero `gms`/`gsf`/`vending`/`setupwizard` processes; crash buffer = 1 silent
  SetupWizard boot crash (see quirk above); everything else clean.
- **Not removed on purpose:** mainline/OS Google-signed modules (`com.google.android.ext.services`,
  `permissioncontroller`, `providers.media.module`, `networkstack*`, `captiveportallogin`, `cellbroadcast*`,
  `sdksandbox`, `appsearch`, overlays, `mainline.telemetry`), plus Google TTS (Organic Maps voice guidance) and
  Google Wallpapers (only SET_WALLPAPER picker). They are Android plumbing, not the Google account/push stack.
- **What to expect until microG:** no FCM push (apps fall back to their own sockets if they have one; Snapchat likely
  won't work; WhatsApp on user 10 may work if battery optimisation is off). `./restore.sh -p com.google.android.gms`
  (and `com.google.android.gsf`, `com.google.android.apps.messaging`, `com.google.android.dialer`) brings the Google
  stack back any time.

## Done now (2026-12-23 evening) - ready for tomorrow

- **FOSS replacements pre-installed** on both profiles (installed alongside Google apps, defaults NOT switched yet;
  Google Dialer/Messages/Contacts/Clock remain default until we flip them):
  - `org.fossify.phone` 1.11.1 (Phone/Dialer)
  - `org.fossify.contacts` 1.6.0
  - `org.fossify.messages` 1.10.3 (SMS/MMS)
  - `org.fossify.calendar` 1.12.2
  - `org.fossify.clock` 1.6.0
  - `org.fossify.math` 1.4.0 (Calculator)
  - `org.fossify.notes` 1.7.0
  - `org.fossify.gallery` 1.14.3 (already installed earlier)
  - `app.organicmaps` 2026.12.02-5 (offline maps)
  All from the official F-Droid repo (https://f-droid.org/repo/); installed via `adb install -r`.
- **Opted out of Ads Personalisation** in Play Services: launched `com.google.android.gms/.adid.settings.AdsSettingsActivity`
  and turned the "Opt out of Ads Personalisation" switch ON (confirmed `checked=true`); the advertising ID field is
  blank. (Developer options → "Enable Bluetooth HCI snoop log" also left at Disabled from the Bluetooth fix.)
- Current counts: user 0 = **195 packages** (187 + 8 FOSS apps), user 10 = **211** (203 + 8 FOSS apps).
- Still on the manual UI list (ADB can't reach them without the Google app removed): "Usage & diagnostics" off; backup
  confirmation; RCS off in Messages. Do them when convenient - or they disappear entirely once GMS is replaced.

## Requirements checklist (what we need before doing it)

- [ ] A Linux machine, or **any x86 PC + a USB stick** to boot a live Linux image (Ubuntu/Fedora live is fine - no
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
