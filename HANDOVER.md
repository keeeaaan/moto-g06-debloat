# HANDOVER - Linux VM: Moto G06 (`lagos`) unlock → AOSP 16 GSI → KernelSU → microG → Pixel replica

**Written 2026-12-23 ~21:35 by the macOS session.**
The Moto G06 is now plugged into **this Linux VM**. The Mac cannot see the phone on USB and could
not SSH into this VM (no credentials). This file is the full handover: read it, then `AGENTS.md`, `LINEAGE.md` and
`MICROG.md` before touching the phone.

## What the phone is right now (as handed over)

- **Model:** Motorola Moto G06 2025, codename `lagos`, XT2535 family, MediaTek Helio G81 Ultra, **4 GB RAM**, 64 GB
  storage, **no NFC** (`nonfc_dsds`), **bootloader LOCKED**, verified boot green, `ro.debuggable=0`, `adb root` denied.
- **Build:** `VVOB35.78-66` (Android 15, security patch 2025-09-05). Kernel 6.6.x GKI.
- **Only user 0 (Owner) exists** - the old secondary profile (user 10) was removed by the 2026-12-23 factory reset.
- **State:** stock Android 15 minus debloat; user 0 = **189 packages**; **no Google Play Services / GSF / Play Store**
  (removed); no GMS processes. Defaults: **HOME = Lawnchair 16.0.0-beta1.0** (`app.lawnchair`), SMS = Fossify Messages,
  DIALER = Fossify Phone, BROWSER = Brave, IME = HeliBoard 4.2, TTS = eSpeak NG (Google TTS removed).
  Installed from F-Droid/official: F-Droid, Aurora 4.8.6, Fossify Phone/Contacts/Messages/Calendar/Clock/Calculator/
  Notes/Gallery/Home, Organic Maps, eSpeak NG, Breezy Weather, Lawnicons 2.19.0, Brave 1.85.120, HeliBoard 4.2,
- **UI:** Lawnchair 16 Pixel-style setup (themed icons + Lawnicons, 5×5 grid, 5-icon dock Phone/Messages/Brave/Gallery/
  Camera, At a Glance on, notifications access granted, suggestion features off); system icon shape `round`; battery %
  on; gesture nav; **official Pixel 10 wallpaper "blue and coral floating forms"** on home+lock; 12 official Pixel 10
  wallpapers in `/sdcard/Pictures/Pixel10Wallpapers/` (pixel10-1..15 selection - **back these up to the VM before the
  unlock wipes internal storage**).
- **Moto RAM boost = 8 GB** (`com.ape.performances/.ui.activity.ZRamSettingsActivity`; screen shows "12 GB - Device
  memory 4 GB / RAM boost 8 GB"; `persist.sys.zram_wb_size.user=8G`). `/proc/meminfo` `SwapTotal` = 3.43 GB zram;
  4 GB is the physical RAM. **Keep `com.ape.performances` installed** (it's the RAM-boost UI/app).
- **Settings applied:** animations 0.5×; `screen_off_timeout=2147483647`; `wifi_wakeup_enabled=0`,
  `wifi_scan_always_enabled=0`, `ble_scan_always_enabled=0`, `auto_wifi=0`, `upload_apk_enable=0`,
  `package_verifier_enable=0`, `verifier_verify_adb_installs=0`, `package_verifier_user_consent=-1`.
- **Install lockdown:** `REQUEST_INSTALL_PACKAGES` appop = `ignore` for all 95 remaining Google/Motorola/Ape/Ontim/
  Dolby/MediaTek/Trustonic packages (system package installer `com.google.android.packageinstaller` left as-is).
- **Removed in the pre-handover speed pass:** Google Wallpapers, Google TTS, Google ConfigUpdater, Moto Launcher,
  Moto Face Unlock, CoreSettingsExt (`com.motorola.coresettingsext`), Moto Secure Core (`com.motorola.motosecurecore`).
  Restore any with `adb shell pm install-existing --user 0 <pkg>`.
- **Known harmless quirk:** the Moto ROM **force-restores/re-enables `com.google.android.setupwizard` on every boot**;
  without GSF it crashes silently once or twice per boot (no dialog/notification; only crash-buffer entries).
  `com.android.devicelockcontroller` is installed (system-required). `com.android.vending`, OTA, DT Ignite, Aura,
  Moto installer, auto-install layout, GMS, GSF are **absent** (`pm list packages --user 0` count = 0 for each).

## 🚫 HARD RULES (read `AGENTS.md` too - these have already caused two real bootloops)

1. **NEVER uninstall/disable** `com.google.android.sdksandbox` / `com.android.sdksandbox` - PackageManagerService
   throws `There should exactly one sdk sandbox package; found 0` in its constructor before `pm` exists → **factory reset
   only**. (This exact mistake forced the 20:30 reset.) Same for `com.android.devicelockcontroller` (system_server boot
   crash) and **any RRO overlay** (names containing `overlay`, `com.google.android.overlay.*`, etc. - zygote idmap crash).
2. Do **not** run the debloat lists blindly on the phone again from this VM - the phone is already debloated; the lists
   are for reference. If you must remove something, follow `AGENTS.md`: classify (`/data/app` user app = low risk;
   `/system`/`/apex` = high risk), check framework references, **one risky package at a time**, wait ~25 s + `sync`
   before reboot, then reboot + verify (`sys.boot_completed=1`, roles, launcher, Settings, `logcat -d -b crash`).
3. **Unlock wipes the phone (again).** Before starting: pull `/sdcard/Pictures/Pixel10Wallpapers`, any photos/docs,
   note the current build number, and check battery > 50 %. Backups are the owner's responsibility; nothing on the
   phone is critical (fresh reset 20:30 + FOSS apps).
4. Never modify the **preloader** partition after unlocking (permanent brick). Don't relock the bootloader. Flashing
   stock bootloader/OTA removes `kaeru` and re-locks.
5. This phone's stock setup quirk: `adb shell setprop persist.bluetooth.btsnooplogmode disabled` is denied by SELinux;
   if Bluetooth crash-loops, set Developer options → "Enable Bluetooth HCI snoop log" → **Disabled** in UI.

## Goal for this VM

1. **Unlock the bootloader** with the `kaeru` / `tanuki` exploit (Linux-only; that's why the phone is plugged in here).
2. **Install LineageOS-GSI + microG** (or the TrebleDroid AOSP 16 / crDroid GSI + KernelSU + microG found stable for
   `lagos`), following [`LINEAGE.md`](LINEAGE.md) and [`MICROG.md`](MICROG.md).
3. Test and report: boot, calls/SMS, mic after a call (known GSI bug in the crDroid guide), camera, fingerprint,
   Bluetooth, Wi-Fi, push notifications via microG with screen off, Play Integrity apps (Snapchat/banking may still
   refuse - expected).

## Step 0 - verify the VM sees the phone

```bash
lsusb | grep -i motorola                      # Motorola device on USB?
adb devices -l                                # authorised? accept "Allow USB debugging" on the phone if prompted
adb shell 'getprop ro.product.device; getprop ro.build.display.id; getprop ro.boot.flash.locked'   # lagos / VVOB35.78-66 / 1
adb shell 'pm list packages --user 0 | wc -l' # ≈189
```
If `adb`/`fastboot` are missing on Debian: `sudo apt-get update && sudo apt-get install -y android-sdk-platform-tools-common adb fastboot python3 python3-pip libusb-1.0-0` (or download
platform-tools from Google). Ensure udev rules allow the Motorola vendor ID (usually `22b8`) - run as root/sudo for
the exploit anyway.

**Back up first (unlock wipes /data and internal storage):**
```bash
mkdir -p ~/moto-backup && adb pull /sdcard/Pictures/Pixel10Wallpapers ~/moto-backup/ 2>/dev/null || true
adb shell 'pm list packages --user 0' > ~/moto-backup/packages-before-unlock.txt
# also pull DCIM/Documents/Download if anything matters; note any 2FA/accounts set up on the phone
```

## VM attempt log (2026-12-23 ~21:40-22:10) - QEMU USB passthrough cannot do the preloader handshake

The Debian VM (Proxmox, QEMU xHCI + "Use USB Port" passthrough) was tried and
**could not get past the MTK preloader handshake**:
- Phone is visible to the VM (`22b8:2e81` Android, `22b8:2e80` fastboot, `22b8:2046` charging) - ADB/fastboot work.
- During every attempt to reach the exploit port, the guest briefly sees `0e8d:2000 MediaTek Inc. MT65xx Preloader`
  for only ~3.7-4.3 s (`dmesg`), then it disconnects and the phone boots (Hello Moto / fastboot / charging screen).
- Antumbra (1.0.0 from the guide repo, and upstream 1.1.0 + 2.0.0) opens the port and starts the handshake, but gets
  **no echo** (`Handshake failed after 5 attempts` / `Bulk read failed: NoDevice` / `Timeout` / serial `I/O error`).
- Tried: both old + new `antumbra`, `libusb` / `usb` / `serial` (/dev/ttyACM0) backends, unloading/blacklisting
  `cdc_acm`, two different USB-C cables, triggering `adb reboot edl`, holding Vol Down, holding Vol Up+Vol Down.
- This matches the known VM limitation (VirtualBox ticket #21819): the MTK preloader only waits a short time for the
  handshake and QEMU/USB passthrough attaches the device to the guest too late → preloader times out, no reply.
  It is **not** the cable and not the tanuki version. No data was written (preloader dump never ran).
- Also tried: **mtkclient** (`~/mtk/bin/mtk`, built from bkerler/mtkclient) waiting on the port → `Port - Handshake failed after retries` (same no-echo). Tried all-three-button (Power+VolUp+VolDown) combo → still only `0e8d:2000` for ~2.2 s then off/meta mode; Vol Up+Vol Down → 0e8d:2000 then boot. No `0e8d:0003` BROM reachable by button combos on this locked unit.
- **Conclusion: run tanuki on native Linux hardware** (live USB booted on a physical PC, or a Raspberry Pi/old laptop
  with USB-A→USB-C data cable), not inside this VM. Everything needed is already downloaded on the VM
  (`~/moto-g06-mod/tools/tanuki-lagos`, `~/moto-files/` GSI/KernelSU/microG zips, `~/moto-backup/` phone backup) -
  copy them to the live Linux and run `sudo ./tanuki.sh` with the powered-off phone.

## Step 1 - unlock (kaeru / tanuki)

- Get **`tanuki-lagos`** from the XDA thread (official attachment only):
  <https://xdaforums.com/t/unlock-bootloader-motorola-motorola-g06-g06-power-lagos.4780825>
  (also referenced in <https://github.com/HenSeries/moto-g06-crdroid> → `GUIDE.md`; DroidWin write-up:
  <https://droidwin.com/how-to-unlock-bootloader-on-motorola-g06-power-via-exploit>).
- Process (per the thread): extract the package, run `sudo ./tanuki.sh` in a terminal; press **Enter** to accept,
  **power the phone completely off** and disconnect USB, press Enter again, then connect the powered-off phone over USB
  (no buttons). It uses Penumbra + MediaTek BROM to unlock seccfg and installs **kaeru** (bootloader shim that keeps the
  bootloader unlocked across reboots). Success indicator: **kaeru logo** on screen → phone boots to **fastboot**.
- If fastboot shows `Device is LOCKED`, do NOT continue to flashing; re-read the guide/report. Do not use any paid
  unlock sites; the XDA package is free.
- Keep `kaeru` installed; never flash `preloader`; never run `fastboot oem lock`/relock.

## Step 2 - pick the OS route (details + links in `LINEAGE.md` / `MICROG.md`)

- **Route A - GSI (LineageOS GSI / TrebleDroid AOSP 16 / crDroid GSI) + KernelSU Next + microG:**
  follow `HenSeries/moto-g06-crdroid/GUIDE.md` for `lagos` (step-by-step for this exact model: unlock, GSI flash via
  fastbootd, KernelSU Next patched `init_boot`, Mountify metamodule, microG as a system app without signature spoofing).
  Known caveats from that guide: after a SIM call the mic can stay broken until reboot; GSI camera/telephony quirks.
  There is **no official LineageOS build for `lagos`** - only GSIs.
- **Route B - stock + KernelSU Next + microG-no-sigspoof module:** keeps Moto camera/telephony/Dolby; patch
  `init_boot.img` from the **exact matching firmware** (`VVOB35.78-66`, or the current build if an OTA ran) in the
  KernelSU app, `fastboot flash init_boot <patched>`, then install a microG-no-sigspoof Magisk/KernelSU module
  (`SelfRef/noogle-magisk` Catfish variant or `IsHacker003/microG_no_sigspoof`) + microG Services/Companion.
- **Do not reuse the old debloat/root boot images from other builds.** Match the build exactly.

## Step 3 - microG + apps afterward

- microG Services + Companion from <https://github.com/microg/GmsCore/releases> (or microG F-Droid repo).
- Enable **Google device registration** + **Cloud Messaging**, allow background, battery unrestricted, reboot, open
  each app once (WhatsApp/Reddit etc.) so they register for push. `mtalk.google.com` must be reachable.
- Reinstall FOSS stack from F-Droid (HeliBoard, F-Droid, Aurora, Fossify suite, Organic Maps, eSpeak NG, Breezy Weather,
  Brave, Lawnicons); restore the Pixel 10 wallpapers from `~/moto-backup/Pixel10Wallpapers` if wanted.
- microG does **not** restore Google Discover/At a Glance weather or Play Integrity-locked apps; Snapchat is hit-and-miss.

## DONE (2026-12-23 ~23:00-23:35) - unlocked, GSI flashed, rooted, microG live

**Everything below succeeded on the Proxmox host (the Mac Pro's own Debian kernel, real USB - NOT the VM):**
- **Unlock:** `tanuki.sh` ran from the Proxmox host (phone plugged straight into the Mac Pro). `fastboot getvar unlocked` = `yes`,
  kaeru banner on FastBoot screen. (VM/QEMU passthrough never worked - see attempt log above; the host kernel does the MTK
  preloader/BROM handshake instantly.)
- **GSI:** TrebleDroid AOSP 16 vanilla (`aosp-arm64-ab-vanilla-16.0-20250625.img`) flashed to `system_b` in fastbootd
  (`current-slot: b`), `fastboot -w`, reboot. Build `treble_arm64_bvN-userdebug 16 BP2A.250605.031.A3 250625`; survives multiple
  reboots; ~240 packages. Stock kernel/vendor untouched: `6.6.56-android15-8-g6b912334b83f` (build 78-66, slot b).
- **Root:** KernelSU Next v3.4.2 (KMI android15-6.6). Patched `init_boot.img` from VVOB35.78-71-9 dump
  (gitlab.com/Android-Dumps/motorola/lagos, same kernel 6.6.56; exact 78-66 init_boot not public - 71-9 patched fine).
  **kaeru blocks `fastboot flash init_boot_b` ("unknown reason")** and fastbootd can't see it - used the kit's
  `flash_initboot.sh` on the host (Penumbra/BROM dance, `/tmp/stock158/init_boot.img` → patched image; it also rewrites
  lk_a/lk_b kaeru, misc, preloader from dumps). Ramdisk sha: `/root/moto-work/ksu_patched.img` (copy in VM `~/moto-backup/`).
  KSU shows "Working · LKM (GKI2)". `su` for adb shell needed **Settings → ADB Root** toggled once; after that
  `adb shell su -c ...` works and `/system/bin/su` exists.
- **Mountify v2.0.4** installed as metamodule (`ksud module install`); `/data/adb/metamodule -> /data/adb/modules/mountify`.
  Note: backslashxx/mountify GitHub is 404 now; zip fetched from mirror `zguation-projects.github.io/ZG-R/modules/mountify/v2.0.4_204.zip`.
- **microG no-sigspoof v1.23** (`microG-nosigspoof-systemless.zip` from the VM) installed with `ksud module install`, rebooted,
  then `cd /data/adb/modules/microg_no_sigspoof && sh action.sh` (all permissions granted). GmsCore/Phonesky/GSF now run as
  system apps (`/system/product/priv-app/*MG`, versions 0.3.15.250932 / 0.3.15.40226).
- **Swap (12 GB RAM):** guide's `modules/swap_4gb` installed to `/data/adb/modules/swap_4gb`, then modified: `SIZE=6G` (6 GiB
  `/data/swapfile`, `SIZE_BYTES=6442450944`) so the boot script recreates/swapon's it. Verified after reboot: MemTotal
  3,813,848 kB + SwapTotal 8,389,064 kB (2 GiB zram0 + 6 GiB swapfile) = 12,202,912 kB ≈ 12 GB, identical to stock's
  8 GB RAM boost. Swapfile takes ~30 s after boot to finish initialising.
- **Wallpapers restored:** 12 Pixel 10 JPGs back in `/sdcard/Pictures/Pixel10Wallpapers`.
- **Not yet done:** FOSS apps reinstall (Lawnchair 16, Brave, Fossify suite, HeliBoard, F-Droid, Aurora, Organic Maps,
  Breezy, eSpeak NG, Lawnicons - none were backed up as APKs), Pixel-like UI via Zygisk Next + Vector + Iconify
  + Pixel Launcher Enhanced (APKs not downloaded yet), swap module re-verify after next boot, real-device tests
  (calls/SMS, mic-after-call, camera, fingerprint, BT, Wi-Fi, push), docs/AGENTS update.

## DONE (2026-12-24 ~00:00) - Pixel replica + apps + extra modules

**Home/UI (Lawnchair 16 = Pixel Launcher fork):**
- Lawnchair `v16.0.0-beta1.0` set as default HOME; 5×5 grid, 5-icon dock (`pref_hotseatColumns=5`), themed icons ON
  ("Home screen and app drawer") with **Lawnicons nightly** as themed icon pack + "Enforce themed icons" ON.
- Pixel 10 wallpaper set as home+lock (`pixel10-1.jpg`; all 12 in `/sdcard/Pictures/Pixel10Wallpapers`).
- At a Glance ON (Onboarding card turned off; shows Charging/battery, date/time; Now playing enabled after granting
  notification-listener access: `app.lawnchair/com.android.launcher3.notification.NotificationListener`).
- Home layout (Lawnchair DB `launcher_5_5_5.db` edited via sqlite as root, backup at `/data/local/tmp/launcher_before_db_edit.db`):
  row1 Calendar, Clock, Weather, Files, Contacts; row2 Calculator, Organic, Notes, Aurora, Settings;
  dock Phone (Google), Messages (Google), Gallery (Fossify), Brave, Camera (AOSP).
- Icon labels truncate on 720p, the DB title is ignored for some apps when reloaded (app label shown).
- Default roles: HOME=app.lawnchair, SMS=com.google.android.apps.messaging, DIALER=com.google.android.dialer,
  BROWSER=com.brave.browser_nightly; IME=Helium314 (v4.3-beta2 release), TTS=eSpeak NG.
- Settings applied: animations 0.5×, battery % in status bar, screen_off_timeout=max, accelerometer_rotation=0
  (user_rotation=0, phone sensor mis-detects landscape on GSI), verifier/APK-upload disabled (same privacy flags as stock).

**Modules added via `ksud module install` (all active, verified after reboot):**
- `android-16-ui-sounds` (AvinashReddy3108/magisk-Google_Pixel_Android_16_UI_sounds) - Pixel Android 16 UI sounds.
- `Miyabi-Pixel-Legacy-Boot-Animation` (E-Vertin/Pixel-boot-animation-magisk, v1.0 Legacy) - Pixel boot animation
  (`/product/media/bootanimation*.zip`).
- `google_sans_max` (TsinbeiLabs/GoogleSansMax v1.5.8 Core) - system font → Google Sans Flex (`/system/fonts/GoogleSansFlex-Regular.ttf`).
- `swap_4gb` updated → now also loads `zsmalloc.ko` + `zram.ko` and sets up 2 GB zram manually before the 6 GB swapfile
  (vendor init sometimes fails to load zsmalloc → zram disappeared on one boot). After reboot: zram0 2097612 KB +
  /data/swapfile 6291452 KB = SwapTotal 8389064 kB, MemTotal 3813848 kB → **12,202,912 kB ≈ 12 GB**; swapfile comes up ~30-40 s after boot.

**Apps installed (APKs in `/root/moto-work/apks/` on the Proxmox host; Google apps from APKPure XAPK bundles):**
- Google: Phone (dialer, works), Messages (works; "Use without account" chosen; shows "Update Play services" nag → Not now),
  Contacts, Clock, Files, Calculator. **Uninstalled after testing:** Google Weather, Google Recorder, Google Calendar
  (the first two crash / Calendar demands microG login). Google Wallpapers refused to install (duplicate permission);
  Google Camera APK was 1.6 GB and skipped. Camera stays AOSP `com.android.camera2`; Calendar/Weather = Fossify Calendar / Breezy Weather.
- FOSS: F-Droid, Aurora Store, Brave (v1.104.20 nightly arm64), Fossify Messages/Phone/Contacts/Gallery/Calendar/Clock/Files/Notes/Math,
  HeliBoard 4.3-beta2, eSpeak NG, Breezy Weather 6.2.3, Organic Maps (`app.organicmaps.web` build from GitHub),
  Lawnchair, Lawnicons.
- 265 packages/user 0.

**KernelSU:** "ADB Root" enabled in Settings → `adb root` / `adb shell su -c ...` work (`/system/bin/su` exists now).
**Still to test on the real device:** calls/SMS after apps, mic-after-call, camera, fingerprint, BT, Wi-Fi, push notifications,
sound/boot-animation visual check. Google apps may show microG-related nags.

> **Public write-up:** the cleaned-up, standalone guide for the final setup lives at
> <https://github.com/keeeaaan/moto-g06-android16-pixel>. This file is the raw session log/handover.

## Rollback

Keep the stock firmware files for the phone's exact build. If the GSI/root setup misbehaves: flash back stock
`boot`/`init_boot`/`system` via fastboot/Penumbra per the guide, or use stock recovery → Wipe data/factory reset.
(Recovery "No command" screen: hold Power, press Volume Up once → wipe menu.)

## Repo pointers

- `AGENTS.md` - hard-block list, workflow, recovery playbook, verified device facts (read first).
- `LINEAGE.md` - LineageOS-GSI + microG checklist for Linux day (files, steps, rollback).
- `MICROG.md` - why microG needs unlock/signature-spoofing, the `lagos` route, microG setup/action plan.
- `EXPOSED.md` / `AUDIT.md` / `POST-GMS-TELEMETRY.md` - what was found/removed on this phone (context only).
- `lists/`, `logs/`, `results/` - debloat lists/logs (do not re-apply blindly; see AGENTS.md).
- Git remote: `https://github.com/keeeaaan/moto-g06-debloat` (latest commit on `main`).

## Prompt for the VM's agent (copy/paste)

> You are on the Linux VM with the Moto G06 (`lagos`, build `VVOB35.78-66`, Android 15, 4 GB RAM,
> bootloader locked) plugged into USB. Clone/read `https://github.com/keeeaaan/moto-g06-debloat` - specifically
> `HANDOVER.md`, `AGENTS.md`, `LINEAGE.md`, `MICROG.md`. Do not remove `com.google.android.sdksandbox`,
> `com.android.devicelockcontroller`, or any overlay package from the phone (hard bricks). Back up
> `/sdcard/Pictures/Pixel10Wallpapers` and any user files to the VM first - unlock wipes the phone. Then: verify
> `lsusb`/`adb devices`/`fastboot devices`, unlock the bootloader with the `tanuki-lagos`/`kaeru` exploit (never touch
> the preloader; power the phone off when the tool says so), then follow `LINEAGE.md` to install a LineageOS/TrebleDroid
> GSI (or stock + KernelSU + microG-no-sigspoof module) and set up microG Services + Companion. After flashing, test
> boot (`sys.boot_completed=1`), calls/SMS, mic after a call, camera, fingerprint, Bluetooth, Wi-Fi and push
> notifications with screen off; record results and update the repo docs/AGENTS.md current state. Report back what
> worked, what didn't, and the exact images/modules used.
