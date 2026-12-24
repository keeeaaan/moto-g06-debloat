<div align="center">

<img src="docs/banner.svg" alt="Moto G06 Debloat & Privacy Audit" width="100%">

# Moto G06 Debloat & Privacy Audit

**No-root ADB debloat, FOSS replacements and a full privacy audit for the Motorola Moto G06 (2025, codename `lagos`).**

[![Device](https://img.shields.io/badge/device-Moto%20G06%202025%20(lagos)-0078D4?style=flat-square)](#)
[![Android 15](https://img.shields.io/badge/Android-15%20stock-3DDC84?style=flat-square&logo=android&logoColor=white)](#)
[![No root](https://img.shields.io/badge/debloat-no%20root%20needed-2ea44f?style=flat-square)](#)
[![Reversible](https://img.shields.io/badge/restore-reversible-8E44AD?style=flat-square)](#)
[![Audit](https://img.shields.io/badge/audit-privacy%20%26%20telemetry-167C80?style=flat-square)](#)
[![License](https://img.shields.io/badge/license-MIT-lightgrey?style=flat-square)](LICENSE)

</div>

---

This is the full record of stripping down a stock Motorola Moto G06 (Android 15, build `VVOB35.78-66`, 4 GB RAM) using
only ADB - no root, no unlock - and what we found along the way. It covers the safe debloat lists, the scripts that
apply and undo them, a privacy audit of what Google and Motorola had on the phone, and the FOSS setup that replaced
them. Two real bootloops happened during testing; both are documented, and the script now refuses the packages that
caused them.

> **Where the story went next:** after this stock-Android-15 phase was finished, the phone was unlocked with kaeru and
> rebuilt on **Android 16** with KernelSU Next, microG and a Pixel 10-style UI. That part has its own cleaned-up guide:
> **[keeeaaan/moto-g06-android16-pixel](https://github.com/keeeaaan/moto-g06-android16-pixel)**. This repo stays as the
> detailed reference for the debloat lists, the audit and the stock-era setup.

## What's in the repo

- **Guarded debloat lists** (`lists/`) - heavy, deep, aggressive, sneaky, google-audit, google-out, preload-bloat, plus a historical Moto/Google purge and optional candidates. Every row has a reason.
- **Scripts** - `debloat.sh` (dry-run by default, refuses boot-critical packages), `restore.sh`, `privacy.sh`, `gms_privacy.sh`, `tweaks.sh`.
- **Audit docs** - `EXPOSED.md` (shareable findings), `AUDIT.md` (raw evidence), `POST-GMS-TELEMETRY.md` (what was left after removing Play Services).
- **The write-ups** - `HANDOVER.md` (raw session log through the Android 16 rebuild), `AGENTS.md` (hard-block list and operating rules), `LINEAGE.md` / `MICROG.md` (the original Linux-day plan).
- **Evidence** - `results/` and `snapshots/VVOB35.78-66/` (package counts, logs and pre-debloat snapshots; no personal data).

---

> ### Stock phase status: post-reset rebuild done (2026-12-23 20:51, reboot-verified)
> The phone was factory-reset at ~20:30 (Recovery → Wipe data) because the 20:19 purge had removed the boot-critical
> `com.google.android.sdksandbox`. The reset also removed the secondary profile: **only user 0 exists now**. The safe
> rebuild was then applied in reboot-verified batches (full rules: [`AGENTS.md`](AGENTS.md); logs:
> `results/postreset-*.tsv`):
> - Installed from F-Droid/official sources: **HeliBoard 4.2, F-Droid, Aurora 4.8.6, Fossify Phone/Contacts/Messages/
>   Calendar/Clock/Calculator/Notes/Gallery/Home, Organic Maps, eSpeak NG, Brave 1.85.120**.
> - Defaults: **HOME = Fossify Home, SMS = Fossify Messages, DIALER = Fossify Phone, BROWSER = Brave, IME = HeliBoard,
>   TTS = eSpeak NG**; Fossify + Organic Maps runtime permissions pre-granted.
> - Removed & verified across reboots: Play-Store preload `com.facebook.katana`, **heavy 67**, **deep 11**,
>   **sneaky 12** (all re-installed by the reset, now gone again), **aggressive 3** (Play Store, Moto OTA, Gboard),
>   **google-audit** (Carrier Services - others were not installed), **google-out 6** (GMS, GSF, Google Dialer,
>   Messages, Contacts, Clock; `setupwizard` refused by the guard and left installed). `privacy.sh --apply` → all five
>   keys 0; screen timeout = 2147483647 (no auto-lock).
> - **UI / Pixel-like look (21:07, reboot-verified):** **Lawnchair 16.0.0-beta1.0** (Material 3 Expressive, based on
>   Android 16 Launcher3) is HOME - configured: **Themed icons = Home screen & app drawer**, **themed icon pack =
>   Lawnicons 2.19.0**, **Enforce themed icons ON** (all icons monochrome teal from wallpaper), **grid 5x5**, **5 dock
>   icons** (Fossify Phone, Fossify Messages, Brave, Fossify Gallery, Fossify Contacts), **top widget ON** (Onboarding
>   off; Battery/Flashlight/Date/Time; provider Lawnchair - weather & Discover need Google app, so not 1:1 there),
>   notification-listener access granted (notification dots), **Breezy Weather 6.2.3** installed as weather widget,
>   round icon-shape overlay, battery % in status bar, gesture nav, Brave search bar. Lock screen is stock Moto (needs a
>   SystemUI overlay/ROM for full Pixel lock-screen parity; LineageOS-GSI later). Fossify Home kept as backup launcher.
>   **Wallpaper (21:15):** official **Pixel 10 "blue and coral floating forms"** wallpaper set on both home + lock via
>   Fossify Gallery; 12 official Pixel 10 wallpapers saved at `/sdcard/Pictures/Pixel10Wallpapers/` for switching.
>   Lawnchair suggestions OFF (stable dock): Fossify Phone · Fossify Messages · Brave · Fossify Gallery · Camera.
> - **Verified final state (21:00):** user 0 = **195 packages**, 18 third-party, **zero GMS/GSF processes**;
>   `logcat -b crash` has only the one silent `com.google.android.setupwizard` boot crash (ROM force-restores it;
>   harmless). Bluetooth ON, no BT crash.
> - **Not re-removed on purpose:** `com.motorola.launcher3` (now non-default HOME backup) and the unverified Moto/Google
>   rows of `lists/moto-google-purge.tsv` - do not batch-run; test one at a time before Linux day.
> - **Lesson recorded in AGENTS.md:** wait ~20-25 s + `sync` after `pm uninstall` before rebooting - package-restrictions
>   writes are lazy and fast reboots reverted 12/12 sneaky + 16 heavy + 6 deep packages until re-applied with the wait.

### Speed & RAM at the end of the stock phase (21:29, reboot-verified)
- **Moto RAM boost = 8 GB** (`com.ape.performances/.ui.activity.ZRamSettingsActivity` → 8 GB → Restart): screen reads
  **"12 GB - Device memory 4 GB / RAM boost 8 GB"**, persisted (`persist.sys.zram_wb_size.user=8G`). Physical RAM is
  4 GB; `/proc/meminfo` reports `SwapTotal` 3.43 GB (zram; the 8 GB boost is zram writeback to storage). True hardcoded
  zram/swapfile resizing needs root (Linux day). **Keep `com.ape.performances` installed.**
- Removed for speed: Google Wallpapers (was +2 WebView sandboxes), Google TTS (eSpeak NG default), ConfigUpdater, Moto
  Launcher (Lawnchair HOME), Face Unlock (~124 MB), CoreSettingsExt (~117 MB), Moto Secure Core (~113 MB) - logs
  `results/speed-trim*-u0.tsv`. Animation scales 0.5× (`tweaks.sh --apply`). `MemAvailable` ≈2.1-2.4 GB after boot
  (≈1.66 GB before); user 0 = **189 packages**; Settings opens; crash buffer = only silent SetupWizard entries.

## Read these first

| File | What it is |
|---|---|
| [`AGENTS.md`](AGENTS.md) | **Operating rules for agents/anyone editing lists**: HARD BLOCK packages, verification workflow, recovery playbook, verified device facts. Read before any change. |
| [`HANDOVER.md`](HANDOVER.md) | **Session handover / log**: unlock → AOSP 16 GSI → KernelSU → microG → Pixel replica. The cleaned-up standalone write-up is [`keeeaaan/moto-g06-android16-pixel`](https://github.com/keeeaaan/moto-g06-android16-pixel). |
| [`EXPOSED.md`](EXPOSED.md) | Shareable write-up of what Google and Motorola had on the phone (283 privileged GMS permissions, auto-granted SMS/call-log/camera/mic/location, tracker SDKs in remaining APKs, Branch in Moto Launcher, protected Firebase Moto package, pre-installed ad-tech). |
| [`AUDIT.md`](AUDIT.md) | Raw audit evidence, per-package findings, incident timelines (Devicelock bootloop, RRO idmap, sdk sandbox), applied waves. |
| [`POST-GMS-TELEMETRY.md`](POST-GMS-TELEMETRY.md) | What telemetry remained after Play Services removal (Google leftovers, Moto/MTK network-capable packages, third-party SDK scan, candidate cuts). |
| [`MICROG.md`](MICROG.md) | Why an APK can't replace GMS on locked stock; the working Linux unlock → microG route for `lagos`; action plan. |
| [`LINEAGE.md`](LINEAGE.md) | LineageOS-GSI + microG checklist for Linux day (file checklist, step order, rollback). |

## 🚫 Never uninstall these (hard block - enforced by `debloat.sh`)

| Package(s) | Failure if removed | Rescue |
|---|---|---|
| `com.google.android.sdksandbox` / `com.android.sdksandbox` | `PackageManagerService` constructor crash: `There should exactly one sdk sandbox package; found 0: matches=[]`; system_server loops **before `pm` exists** | **Factory reset / ROM flash only** |
| `com.android.devicelockcontroller` | system_server boot crash: `Service with android.app.action.DEVICE_LOCK_CONTROLLER_SERVICE not found` | Loop `pm install-existing --user 0 com.android.devicelockcontroller` while system_server is briefly alive, then reboot |
| Any RRO overlay (names containing `overlay`, `com.google.android.overlay.*`, launcher overlays, `android.auto_generated_rro_product__`, `/product|vendor|system` overlay APKs) | Uninstalling for the last user deletes `/data/resource-cache/<apk>@idmap` → zygote aborts on next app fork (`Failed open(...@idmap)`) | `pm install-existing --user 0/10 <overlay>` + reboot |
| Core OS/mainline: SystemUI, Settings, settings provider, Phone, Shell, `com.google.android.permissioncontroller`, `providers.media.module`, `networkstack*`, `ext.services`, `packageinstaller`, `webview`, `cellbroadcast*`, `captiveportallogin`, `photopicker`, `documentsui`, `appsearch.apk`, `modulemetadata`, `mainline.telemetry`, certificate/keychain/externalstorage/providers | Breaks OS/boot/telephony | never touch |
| `com.motorola.paks`, `com.motorola.paks.notification` | Protected: system refuses uninstall/disable/suspend | leave (paks stock-disabled) |

- `com.google.android.setupwizard` is force-restored/re-enabled by the Moto ROM every boot; it crashes once per boot
  silently when GSF is gone. Harmless; leave it (script refuses it too).
- Play Services/GSF (`com.google.android.gms` / `com.google.android.gsf`) **are** removable per-user (they booted fine
  twice without them), but many apps depend on them for push/location; only remove deliberately (see `MICROG.md`).
- Do not `pm disable-user` or `pm suspend` `com.google.android.sdksandbox` either - same boot failure.
- Do not trust random "safe to debloat" sites for boot safety. Check framework code (`PackageManagerService`,
  `SystemServer`, `framework-res` config strings) and reboot-test one risky package at a time.

## Lists

| List | Rows | Status / notes |
|---|---:|---|
| [`lists/heavy.tsv`](lists/heavy.tsv) | 67 | Wave 1: ads/promo, Meta, Moto extras, Google apps, AOSP extras, telemetry. `devicelockcontroller` removed + guarded. |
| [`lists/deep.tsv`](lists/deep.tsv) | 11 | Wave 2: idle Google/AOSP extras, `com.ape.personalize`. |
| [`lists/aggressive.tsv`](lists/aggressive.tsv) | 3 | Wave 3 (user 0): Play Store, Moto OTA, Gboard - apply only **after** HeliBoard is installed + selected. |
| [`lists/sneaky.tsv`](lists/sneaky.tsv) | 12 | Telemetry/ad-tech already uninstalled on user 0; applied to user 10. RRO overlay excluded + guarded. |
| [`lists/google-audit.tsv`](lists/google-audit.tsv) | 5 | Wave 4: Find My Device, Google Home, Google One, Wallet (no NFC), Carrier Services. |
| [`lists/google-out.tsv`](lists/google-out.tsv) | 7 | Wave 5: GMS, GSF, Google Phone/Messages/Contacts/Clock/SetupWizard (setupwizard row is refused by the guard now; ROM restores it anyway). |
| [`lists/preload-bloat.tsv`](lists/preload-bloat.tsv) | 5 | Play-Store preloads on user 0: Perplexity, Copilot, LinkedIn, Adobe Scan + **Facebook** (`com.facebook.katana`, auto-installed at the 2026-12-23 reset; user-space `/data/app` - low risk). |
| [`lists/moto-google-purge.tsv`](lists/moto-google-purge.tsv) | 19 | **HISTORICAL / DO NOT BATCH-RUN.** The 20:19 purge that included `sdksandbox` (now removed + guarded). Other Moto/Google rows were verified working in-session but **never reboot-verified** - test one at a time. |
| [`lists/optional.tsv`](lists/optional.tsv) | 10 | Candidates with trade-offs; never applied automatically. |

Every row has its own reason in the TSV. **Re-run order for a future safe pass (after the reset):** FOSS apps +
HeliBoard first (`HELBOARD` / `FOSS` setup notes below), then user-space preloads (`preload-bloat.tsv`), then waves
1-5 one batch at a time with a **reboot + `logcat -b crash` check after each**, then GMS removal only if intended.
System/Moto purge rows only one-by-one with reboot verification.

## Historical results (before the 2026-12-23 ~20:30 reset)

| Milestone | user 0 | user 10 | Notes |
|---|---:|---:|---|
| Stock | 269 | 292 | pre-debloat snapshots in `snapshots/VVOB35.78-66/` |
| Waves 1-2 | 190 | - | 79 removed; logged in `results/debloat-log.tsv`, `debloat-wave2-log.tsv` |
| User 10 waves 1-3 | - | 201 | heavy 68 + deep 11 + sneaky 13 (incl. overlay later restored) |
| Wave 3 aggressive (u0) | 188 | - | Play Store, OTA, Gboard; +HeliBoard |
| Wave 4 google-audit | 185 | 202 | Find My Device, Home, One, Wallet, Carrier Services |
| FOSS prep + Brave + Fossify + wave 4/5 | 195 / 187 | 211 / 203 | Fossify suite, Organic Maps, Brave role, eSpeak later |
| GMS out (wave 5) | 189 | 205 | GMS, GSF, Google Phone/Messages/Contacts/Clock/SetupWizard removed; booted twice without GMS |
| 20:19 purge (pre-reboot) | 171 | 190 | 4 preloads + 16 Moto/Google leftovers; worked until reboot exposed `sdksandbox` |
| **After 20:30 factory reset** | stock + FOSS | - | user 10 removed by reset; preload: Facebook only |
| **20:51 post-reset rebuild** | **192** | - | 15 third-party apps; GMS/GSF/Google apps gone; all rebuild steps reboot-verified |
| **21:00 UI pass** | **195** | - | +Lawnchair, Lawnicons, Breezy Weather; HOME=Lawnchair; round icon overlay; battery % |

### What the waves did (when applied on the reference unit)

- **Wave 1 `heavy.tsv` (67):** Google apps & background services (Gmail, Drive, Maps, Photos, YouTube, YT Music, Google
  TV, Meet, Gemini, Google app/Search, Files, Android Auto, Personal Safety, Digital Wellbeing, Device Health, Android
  System Intelligence, Location History, carrier Wi-Fi, GMS Supervision); Moto extras (Device Help, MotoCare, Moto
  Help, Game Mode, Security Hub, Moto Signature, Moto Account, Moto Installer, ThinkShield enterprise services, both
  CIT apps, Time & Weather widget, sidebar, FM Radio); AOSP extras (Chrome, easter egg, Daydream, System Tracing,
  Device Diagnostics, Device-as-Webcam, SIM Toolkit, Print Spooler, Built-in Print Service); setup/partner junk
  (partner bookmarks, Chrome homepage override, print recommendations, Pixel customization, Google feedback, one-time
  initializer, partner setup, Restore stub, setup-wizard search selector); telemetry (Lenovo Service Framework,
  modem stats, Wi-Fi metrics); Meta (App Manager/Installer/Services); adware (InMobi Weather/Installer, Taboola
  lockscreen feed); ads (Aura/MotoApps, DT Ignite); accessibility (TalkBack, Switch Access).
- **Wave 2 `deep.tsv` (11):** Health Connect UI + backup hook, Hotspot 2.0 / Passpoint login, legacy USB backup,
  legacy bookmark provider, live-wallpaper picker, legacy AudioFX, HTML viewer, DSU, work-profile provisioning,
  `com.ape.personalize`.
- **Wave 3 `aggressive.tsv` (3, user 0):** `com.android.vending` (Play Store, ~290 MB RSS), `com.motorola.ccc.ota`
  (~139 MB), `com.google.android.inputmethod.latin` (Gboard, ~252 MB, only after HeliBoard selected).
- **Wave 4 `google-audit.tsv` (5):** Find My Device, Google Home, Google One, Wallet (no NFC - `nonfc_dsds`),
  Carrier Services (its `CheckinService` ran at boot; APK had Clearcut ×37, Phenotype ×33, Firebase Installations).
  Trade-off: RCS in Google Messages stops; SMS/MMS unaffected. Restore with `./restore.sh -p com.google.android.carrier`.
- **Wave 5 `google-out.tsv` (7):** Google Play Services + GSF (shared UID 10144, 283 install perms, 41 services,
  ~733 MB across 3 processes, 28 auto-granted dangerous perms - see `EXPOSED.md`/`AUDIT.md`), Google Dialer,
  Messages, Contacts, Clock, SetupWizard. GMS permission hardening (`gms_privacy.sh`) had revoked 25 dangerous runtime
  permissions per profile first (leaving only location, phone state, accounts, activity recognition, Bluetooth connect).
- **`sneaky.tsv` (12):** Privacy Sandbox AdServices (`adservices.api`, `mainline.adservices`), Federated Compute,
  On-Device Personalization, Ambient Streaming / Cross-Device Services, MediaTek Wi-Fi metrics & GBA, Motorola CCC
  device-management/PLM/notification, Google call-log backup, Moto auto-install layout.
- **`preload-bloat.tsv` (5):** Perplexity, Copilot, LinkedIn, Adobe Scan (3-4 Dec 2025) + Facebook (`com.facebook.katana`, auto-installed at the 23 Dec 2026 reset)
  (Motorola partner preloads; user apps in `/data/app`, not touched by system lists). Reddit/Snapchat/TikTok/Amazon/eBay
  were installed via Aurora Store by the owner and left alone.
- **`moto-google-purge.tsv` (19 after removing sdksandbox):** MotoSetupWizard, Moto Secure Core, CoreSettingsExt,
  MotoLegalSettings, OntimGesture, Dolby UI, Face Unlock, Sound Recorder, Moto Launcher (+config), ConfigUpdater,
  Google Wallpapers, Google TTS, SetupWizard (auto-restored), plus eSpeak NG → TTS and Fossify Launcher → HOME.
  Live-session verified; **reboot safety of these Moto/Google system rows is unverified** (the reboot only proved
  `sdksandbox` fatal). Keep them in `optional.tsv`-style one-by-one tests if ever revisited.

## FOSS replacement setup (as done on the reference unit, from official F-Droid)

- Keyboard: **HeliBoard 4.2** (`helium314.keyboard`, sha256 `69b2b2fb349934371b1ed2d3569541cc0bda987f8aaf5eb5f5b157961f76de86`, no
  INTERNET). Install it and select it **before** removing Gboard. Quirk: `ime set` reverts while Gboard stays enabled;
  disable Gboard (`pm disable-user --user 0 com.google.android.inputmethod.latin`) then set HeliBoard, then uninstall.
  Recovery: `./restore.sh -p com.google.android.inputmethod.latin`.
- Defaults (set before removing Google apps): `org.fossify.phone` (DIALER), `org.fossify.messages` (SMS),
  `com.brave.browser` (BROWSER), `org.fossify.home` (HOME, if removing Moto Launcher), TTS `com.reecedunn.espeak` via
  `settings --user 0/10 put secure tts_default_synth com.reecedunn.espeak`. Grant the Fossify apps their runtime
  permissions (`pm grant --user N …`) or accept the in-app prompts.
- Apps installed from F-Droid: `org.fossify.phone` 1.11.1, `org.fossify.contacts` 1.6.0, `org.fossify.messages`
  1.10.3, `org.fossify.calendar` 1.12.2, `org.fossify.clock` 1.6.0, `org.fossify.math` 1.4.0, `org.fossify.notes`
  1.7.0, `org.fossify.gallery` 1.14.3, `org.fossify.home` 1.10.0, `app.organicmaps` 2026.12.02-5, `com.reecedunn.espeak`
  1.52.0, `helium314.keyboard` 4.2, `com.aurora.store`, `org.fdroid.fdroid`, `com.brave.browser`.
- Screen auto-lock off: `settings put system screen_off_timeout 2147483647` (stock 60000).

## Known issues from testing

- **Bluetooth crash-loop when Bluetooth is on - fixed by setting Developer options → "Enable Bluetooth HCI snoop
  log" → Disabled.** With it set to "Enabled filtered" (how it was found) `com.android.bluetooth` aborts 50+ times with
  `snoop_logger.cc:585 OpenNextSnoopLogFile: Unable to open snoop log at "/data/misc/bluetooth/logs/btsnoop_hci.log.filtered", error: "Permission denied"`.
  `setprop persist.bluetooth.btsnooplogmode disabled` from adb shell is denied by SELinux; Settings app can write it.
- **Stock SetupWizard behaviour after GSF removal:** ROM force-resets `com.google.android.setupwizard` every boot
  (uninstall/disable/suspend undone; `pm hide` refused; receiver component can't be disabled by shell). It crashes
  once per boot silently in the background because `com.google.android.gsf.gservices` is gone - no dialog/notification;
  phone boots normally in ~20 s; only crash-buffer entry. Reinstalling GSF alone would silence it; not worth it.
- **USB hub:** the LG monitor hub drops/re-adds the phone slowly after reboots (up to ~7-10 min, or after heavy ADB
  streaming). Check `ioreg -p IOUSB -l -w 0 | grep "USB Product Name"`; wait or re-plug before panicking.
- **Multi-user quirk:** `pm list packages` without `--user` shows the union of users; always pass `--user 0` (the reset removed user 10; earlier sessions had it).
- **Persistence quirk:** wait ~20-25 s + `sync` after `pm uninstall` (and grants/roles) before rebooting - fast reboots lost recent uninstalls until re-applied.
- **Google Play Protect config keys:** `upload_apk_enable=0`, `auto_wifi=0`, `wifi_wakeup_enabled=0`,
  `wifi_scan_always_enabled=0`, `ble_scan_always_enabled=0` (applied by `privacy.sh`); `network_recommendations_enabled`
  is GMS-reset to 1.

## Privacy toggles that need the phone UI (when GMS is present)

- Usage & diagnostics: Settings → Security & privacy → More security & privacy → Usage & diagnostics → off.
- Ads: Settings → Google → All services → Ads → Delete advertising ID / opt out (also reachable directly via
  `am start -n com.google.android.gms/.adid.settings.AdsSettingsActivity` - tapped via `uiautomator` on the reference
  unit; "Opt out of Ads Personalisation" switch, confirmed `checked=true`).
- Network preferences: Settings → Network & internet → Internet → Network preferences → Turn on Wi-Fi automatically off.
- Play Protect cloud scanning: "Improve harmful app detection" off (= `upload_apk_enable=0`).
- Messages → RCS chats → off (drops the `:rcs` process; RCS is dead anyway once Carrier Services is removed).
- Private DNS: Settings → Network & internet → Private DNS → a resolver you trust.
- `privacy.sh --apply` handles ADB-persistent keys: `wifi_wakeup_enabled`, `wifi_scan_always_enabled`,
  `ble_scan_always_enabled`, `auto_wifi`, `upload_apk_enable` → 0 (`--show`, `--revert`).

## Requirements & quick start

- macOS/Linux with Android SDK Platform-Tools (`adb`), USB debugging enabled on the phone.
- **Read [`AGENTS.md`](AGENTS.md) first.**

```bash
adb devices
./debloat.sh --serial <SERIAL> --list lists/heavy.tsv              # dry run
./debloat.sh --serial <SERIAL> --list lists/heavy.tsv --apply      # wave 1 (log in logs/, latest.tsv)
adb reboot && adb wait-for-device                                   # VERIFY boot after every system batch
adb shell 'getprop sys.boot_completed; logcat -d -b crash | tail'
# then deep.tsv, aggressive.tsv (ONLY after HeliBoard installed+selected), google-audit.tsv, preload-bloat.tsv, ...
./restore.sh -p <package>                                           # undo one package
./restore.sh                                                        # undo latest apply log
./privacy.sh --apply                                                # privacy keys
./gms_privacy.sh --user 0 --show                                    # GMS/GSF perms (only if GMS kept)
```

`debloat.sh` refuses HARD BLOCK packages automatically (prints `REFUSED`, never touches them). See `--help` for
options (`--user`, `--serial`, `--list`, `--apply`, `--dry-run`, `--force`). `restore.sh` uses
`pm install-existing --user N` + `pm enable` and only works while `pm` is alive. `tweaks.sh` sets 0.5x animation scales
(`--revert`, `--show`).

## Repository layout

```
AGENTS.md                  HARD BLOCK list, workflow, recovery playbook, verified device facts - READ FIRST
EXPOSED.md                 public findings write-up (Google + Motorola)
AUDIT.md                   raw audit evidence, incidents, applied waves
POST-GMS-TELEMETRY.md      telemetry audit after GMS removal (2026-12-23 20:13)
MICROG.md                  microG replacement plan (needs Linux unlock/wipe)
LINEAGE.md                 LineageOS-GSI + microG checklist for Linux day
README.md                  this file
debloat.sh                 main script (dry-run default, REFUSED guard, --apply logs)
restore.sh                 undo runs / restore single packages
privacy.sh                 global privacy keys (wifi/ble scan, auto_wifi, upload_apk)
gms_privacy.sh             revoke/re-grant GMS+GSF dangerous runtime perms per user
tweaks.sh                  animation scale tweaks
lib/common.sh              shared helpers
lists/                     heavy, deep, aggressive, sneaky, google-audit, google-out, preload-bloat,
                           moto-google-purge (historical/unverified), optional
results/                   applied debloat logs (package/group/reason only) + historical package snapshots
snapshots/VVOB35.78-66/    pre-debloat package snapshots (all / system / third-party)
logs/                      runtime logs (gitignored)
```

## Disclaimer

Use at your own risk. Two packages on this ROM are boot-critical and have already caused real bootloops (one needed a
factory reset); read [`AGENTS.md`](AGENTS.md) before running anything and never batch system packages. Package names
differ by build/model - dry-run and verify first. Nothing here grants root or modifies the system partition. Not
affiliated with Motorola or Lenovo.

## License

MIT - see [LICENSE](LICENSE).
