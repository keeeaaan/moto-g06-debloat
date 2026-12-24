# AGENTS.md - operating rules for agents working on this repo / the reference Moto G06

Read this **before touching the phone or any list**. These rules exist because two real bootloops happened on
2026-12-23 on this exact unit (`VVOB35.78-66`, Moto G06 2025 `lagos`). One needed a factory reset.

## Current state (keep this section updated)

- **2026-12-23 20:51 - POST-RESET REBUILD DONE AND VERIFIED.** The factory reset (forced by the `sdksandbox` bootloop)
  removed the secondary profile too: **only user 0 (Owner) exists now**. Safe rebuild applied on user 0 in
  reboot-verified batches (logs: `results/postreset-*.tsv`):
  - Installed from F-Droid/official sources: HeliBoard 4.2, F-Droid, Aurora 4.8.6, Fossify Phone/Contacts/Messages/
    Calendar/Clock/Math/Notes/Gallery/Home, Organic Maps 2026.12.02, eSpeak NG 1.52.0, Brave 1.85.120.
  - Roles: HOME = `org.fossify.home`, SMS = `org.fossify.messages`, DIALER = `org.fossify.phone`, BROWSER =
    `com.brave.browser`; IME = `helium314.keyboard/.latin.LatinIME`; TTS = `com.reecedunn.espeak`; runtime
    permissions pre-granted to the Fossify apps + Organic Maps.
  - Removed (persisted across reboots): preload bloat (`com.facebook.katana` - it appeared via Play Store at reset;
    Perplexity/Copilot/LinkedIn/Adobe Scan were NOT installed this time), heavy 67, deep 11, sneaky 12 (all 12 were
    installed again after the reset - now removed on user 0), aggressive 3 (Play Store, Moto OTA, Gboard), google-audit
    (Carrier Services; the other 4 were not installed), google-out 6 (GMS, GSF, Google Dialer/Messages/Contacts/Clock;
    `setupwizard` REFUSED by guard).
  - `privacy.sh --apply` → all five keys 0; `screen_off_timeout=2147483647`.
  - UI (2026-12-23 21:00-21:07, reboot-verified): **Lawnchair 16.0.0-beta1.0** (`app.lawnchair`, upgraded from 15
    beta3) = HOME role, Pixel/Material-3-Expressive config done via Lawnchair settings UI (`PreferenceActivity`
    `app.lawnchair/.ui.preferences.PreferenceActivity`): Themed icons = **Home screen & app drawer**, Themed icon pack =
    **Lawnicons 2.19.0**, Enforce themed icons ON; Home screen grid **5x5**, dock icons **5** (dock: Fossify Phone,
    Fossify Messages, Brave, Fossify Gallery, Fossify Contacts), **At a Glance ON** (Onboarding OFF; Battery/Flashlight/
    Date/Time; provider Lawnchair - no weather/Discover without Google app), notification-listener access granted to
    Lawnchair (`enabled_notification_listeners` includes `app.lawnchair/com.android.launcher3.notification.NotificationListener`),
    system icon shape overlay `com.android.theme.icon.round` enabled, `status_bar_show_battery_percent=1`, gesture nav
    (`navigation_mode=2`). **Breezy Weather 6.2.3** installed as weather app/widget; Fossify Home stays as fallback.
    Screen is locked after reboot (PIN) - unlocking is user-side; home config already verified via `topResumedActivity`.
  - Wallpaper/lock (2026-12-23 21:10-21:15): **official Pixel 10 stock wallpaper "blue and coral floating forms"**
    (2160×2424 JPEG, from binarycores.com mirror of Pixel 10 stock wallpapers) set for **both home and lock screen**
    via Fossify Gallery `SetWallpaperActivity` (`am start -a android.intent.action.SET_WALLPAPER` → Gallery → pick file →
    Save → "Home and lock screen"). 12 official Pixel 10 wallpapers are on the phone at
    `/sdcard/Pictures/Pixel10Wallpapers/` (pixel10-1,2,3,5,6,7,9,10,11,13,14,15.jpg; media scan done via
    `content call --uri content://media --method scan_volume --arg external_primary`). Lawnchair "Show suggestion features"
    turned OFF so it stops auto-filling dock slots; dock pinned to 5 fixed icons: Fossify Phone, Fossify Messages,
    Brave, Fossify Gallery, Camera. Lock screen stays stock Moto/AOSP (clock colour+size customisation available in
    Wallpaper & style); Pixel weather/Now Playing/Discover need Google app or a SystemUI mod = LineageOS-GSI later.
  - Final verified state (21:00): **user 0 = 195 packages**, 18 third-party, **zero GMS/GSF processes**,
    `logcat -b crash` = only the one silent `com.google.android.setupwizard` boot crash (ROM force-restores it;
    harmless). Bluetooth ON and no BT crash (HCI snoop log default after reset is fine; keep it Disabled).
  - **Still installed on purpose (not yet re-removed):** `com.motorola.launcher3` (non-default HOME now; only a
    backup launcher) and the unverified Moto/Google purge rows from `lists/moto-google-purge.tsv`. Do not batch them;
    test one at a time with reboot checks if wanted before Linux day.
  - Speed/RAM pass (2026-12-23 21:25-21:29, reboot-verified): Moto **RAM boost set to 8 GB** via
    `com.ape.performances/.ui.activity.ZRamSettingsActivity` (radio "8 GB" → Restart; screen now shows "12 GB: Device
    memory 4 GB / RAM boost 8 GB"; `persist.sys.zram_wb_size.user=8G`; **`com.ape.performances` MUST STAY INSTALLED**
    or the RAM-boost UI stops working). Physical RAM is 4 GB; `/proc/meminfo` still reports `SwapTotal` 3.43 GB (zram
    4 GB; the extra 8 GB is zram writeback to storage) - **true hardcoded zram/swapfile changes need root, i.e. Linux
    day**. Removed for speed (logs `results/speed-trim-u0.tsv`, `speed-trim-2-u0.tsv`): Google Wallpapers (was running
    + 2 WebView sandboxes), Google TTS (eSpeak NG default), Google ConfigUpdater, Moto Launcher (non-default; Lawnchair
    HOME, Fossify Home backup), Moto Face Unlock service (~124 MB), CoreSettingsExt (~117 MB), Moto Secure Core
    (~113 MB). `tweaks.sh --apply` → all animation scales 0.5x. Settings verified opening; `MemAvailable` ≈2.1-2.4 GB
    after boot vs ≈1.66 GB before; crash buffer still only silent SetupWizard entries (sometimes 2 per boot).
- **Still pending:** Linux day → unlock (`kaeru`/`tanuki`, Linux-only, wipes again) → LineageOS/TrebleDroid GSI → microG
  (`LINEAGE.md`, `MICROG.md`). If speed is revisited: remaining dormant Moto/ODM packages `com.ape.setupwizard`,
    `com.ontim.coresettingsext`, `com.ontim.gesture`, `com.ontim.dolby.dolbyui.ui`, `com.ape.soundrecorder`,
    `com.motorola.launcherconfig`, `com.motorola.securevault` (never touch `com.dolby.daxservice`, overlays, or
    `com.ape.performances`).

## 🚫 HARD BLOCK - never uninstall / disable / suspend these (the script refuses them too)

| Package | What happens if removed | Rescue |
|---|---|---|
| `com.google.android.sdksandbox` / `com.android.sdksandbox` | `PackageManagerService` constructor throws `There should exactly one sdk sandbox package; found 0` → system_server loop **before `pm` exists** | **Factory reset or ROM flash only** |
| `com.android.devicelockcontroller` | system_server throws `DEVICE_LOCK_CONTROLLER_SERVICE not found` in `startOtherServices` | Retry `adb shell pm install-existing --user 0 com.android.devicelockcontroller` in a loop while system_server is briefly alive, then reboot |
| Any RRO overlay: `com.google.android.overlay.*`, `com.motorola.launcher3overlay`, `com.motorola.launcher3.overlay.*`, `com.motorola.android.launcher.overlay.*`, `com.ontim.*.overlay`, `com.mediatek.*overlay*`, `android.auto_generated_rro_product__`, anything under `/product/overlay`, `/vendor/overlay`, `/system.../overlay`; package names containing `overlay` | Uninstalling for the last user deletes `/data/resource-cache/<apk>@idmap`; zygote aborts on the next app fork (`Failed open(...@idmap)`) | `pm install-existing --user 0/10 <overlay>` + reboot to regenerate idmap |
| Core OS / mainline: `com.android.systemui`, `com.android.settings`, `com.android.providers.settings`, `com.android.phone`, `com.android.shell`, `com.google.android.permissioncontroller`, `com.google.android.providers.media.module`, `com.google.android.networkstack*`, `com.android.networkstack*`, `com.google.android.ext.services`, `com.google.android.packageinstaller`, `com.google.android.webview`, `com.google.android.cellbroadcast*`, `com.google.android.captiveportallogin`, `com.google.android.photopicker`, `com.google.android.documentsui`, `com.google.android.appsearch.apk`, `com.google.android.modulemetadata`, `com.google.mainline.telemetry`, `com.google.android.emergency`/safetycenter resources | Breaks the OS / updates / boot | n/a - never touch |
| `com.android.certinstaller`, `com.android.keychain`, `com.android.externalstorage`, `com.android.providers.*` (contacts, media, calendar, telephony, downloads, userdictionary, blockednumber, contactkeys, settings) | Boot/telephony/storage breakage | never touch |
| `com.motorola.paks`, `com.motorola.paks.notification` | Actually protected - `pm uninstall`/`disable-user`/`suspend` are refused by the system; `pm suspend` reports `false` for these | leave as-is (paks stock-disabled) |

Also: **never** `pm disable-user` / `pm suspend` `com.google.android.sdksandbox`. **Do not** rely on random
"safe to debloat" websites/DBs for boot safety (that is how `sdksandbox` got mis-classified). Do not uninstall
`com.google.android.setupwizard` expecting it to stay gone - this ROM force-restores/re-enables it every boot
(leave it; it crashes once per boot silently without GSF, harmless).

## Required workflow before removing ANY system/apex/OEM package

1. **Classify:** `/data/app/...` user apps (e.g. Play-Store preloads) are low risk. `/system`, `/system_ext`,
   `/product`, `/vendor`, `/apex` packages are **high risk until proven otherwise**.
2. **Check references first** (this is the step that was skipped):
   - `adb shell dumpsys package <pkg> | grep -E "codePath|flags|enabled="`
   - Search AOSP/known sources for the package: `PackageManagerService`, `SystemServer`, `framework-res`
     `config_*` strings, required services/providers (`getRequired*PackageName`).
   - Treat **no launcher icon / dormant / no running process** as *no evidence of removability*, not as evidence of safety.
3. **WAIT BEFORE REBOOTING after any `pm uninstall`/`pm grant`/role change: sleep ~20-25 s then `sync` before
   `adb reboot`.** Package-restrictions writes are flushed lazily; on 2026-12-23 20:44 a reboot issued ~1 s after a
   12-package batch brought back 12/12 sneaky packages, 16/67 heavy and 6/11 deep on the next boot. Re-applying the
   same lists, waiting 25 s + `sync`, then rebooting kept everything removed. Check with a dry run after reboot
   (`0 would be removed` = persisted).
4. **One risky package at a time, then `adb reboot` and verify:** `sys.boot_completed=1`, `pm list packages --user 0`
   count, roles, launcher home, Settings opens, `logcat -d -b crash` clean. Only then continue.
5. **Never batch multiple boot-path/system packages in one apply.** User-space apps can be batched; system packages cannot.
6. **Back up / write down rollback** before any risky step: `./restore.sh -p <pkg>` (once `pm` is alive) and the
   factory-reset reality for PackageManagerService-constructor landmines.
7. When in doubt: **leave it installed** and add it to `lists/optional.tsv` with the trade-off written down.

## Recovery playbook (phone won't boot / weird crashes)

- `adb devices` / `ioreg -p IOUSB -l -w 0 | grep "USB Product Name"` - the LG monitor USB hub often drops/re-adds
  the phone after reboots; wait 30-60 s or re-plug. `adb kill-server; adb start-server` helps. `adb root` is denied
  (production build).
- `adb shell 'logcat -d -b crash -t 120 | grep -A16 "FATAL EXCEPTION IN SYSTEM PROCESS"'` identifies the cause:
  - `sdk sandbox package; found 0` → **unfixable over ADB; Recovery → Wipe data/factory reset** (Power + Volume Up
    on the "No command" screen reveals the recovery menu).
  - `DEVICE_LOCK_CONTROLLER_SERVICE not found` → loop `adb shell pm install-existing --user 0 com.android.devicelockcontroller` every 1 s until it returns success (window is ~1-3 s per crash cycle), then reboot.
  - `GmsConfigOverlayASI ... @idmap` → `pm install-existing --user 0/10 com.google.android.overlay.gmsconfig.asi`
    + reboot (idmap regenerates at boot).
- After any boot fix, verify `sys.boot_completed=1`, counts, roles, `logcat -d -b crash` before more changes.
- Stock Recovery "No command": hold **Power**, press **Volume Up** once → menu → Volume Down/Power to navigate
  (**Wipe data/factory reset** is the only way to clear an uninstall record in `/data`; recovery has no shell/root).

## Scripts

- `debloat.sh` - dry-run by default; refuses HARD BLOCK packages (`PROTECTED_RE`) and logs `REFUSED`. `--apply` writes
  `logs/debloat-*.tsv` and `logs/latest.tsv`. Always dry-run with `--serial` specified if Fire TVs are also on ADB.
- `restore.sh` - `pm install-existing --user N` + `pm enable`. Works only when `pm` is alive.
- `gms_privacy.sh` - revoke/re-grant GMS+GSF runtime perms per user (`--show/--apply/--revert`); `pm revoke` kills GMS
  processes - check app launching afterwards.
- `privacy.sh` - sets global keys (`wifi_wakeup_enabled`, `wifi_scan_always_enabled`, `ble_scan_always_enabled`,
  `auto_wifi`, `upload_apk_enable`); `network_recommendations_enabled` is GMS-reset.
- Lists: `heavy.tsv` (67), `deep.tsv` (11), `aggressive.tsv` (3), `sneaky.tsv` (12), `google-audit.tsv` (5),
  `google-out.tsv` (7), `preload-bloat.tsv` (5, user-app preloads - now includes `com.facebook.katana` which Play Store auto-installed at reset),
  `speed-trim.tsv` (4) + `speed-trim-2.tsv` (3, applied 21:25-21:28), `moto-google-purge.tsv` (**HISTORICAL,
  do not batch-run** - the non-`sdksandbox` Moto/Google rows were only verified in a live session, never
  reboot-verified), `optional.tsv` (candidates with trade-offs).

## Verified device facts (save future agents time)

- Moto G06 2025 `lagos`, Android 15, build `VVOB35.78-66`, MediaTek Helio G81, 4 GB RAM, **no NFC** (`nonfc_dsds`),
  bootloader locked, verified boot green, `ro.debuggable=0`, `adb root` denied, official Moto unlock unavailable.
- Boot-critical landmines found: `com.android.devicelockcontroller`, `com.google.android.sdksandbox`, RRO overlays.
- `com.google.android.setupwizard` is force-restored/enabled by the ROM at every boot; crashes once per boot
  (silently) when GSF is gone.
- Bluetooth crash-loop (`snoop_logger.cc ... btsnoop_hci.log.filtered: Permission denied`) happens when Developer
  options → **Enable Bluetooth HCI snoop log** is `Enabled filtered`/`Enabled`; fix = set to **Disabled**.
  (`setprop persist.bluetooth.btsnooplogmode disabled` from adb shell is denied by SELinux; Settings app can.)
- `com.ontim.sidebar` is persistent and survives `pm uninstall --user 0` until reboot; `am force-stop` doesn't kill
  it; `pm disable-user` on the uninstalled package works and it stays gone after reboot.
- Screen auto-lock off = `settings put system screen_off_timeout 2147483647` (was 60000).
- Google Play Services (UID 10144 `com.google.uid.shared`, GMS+GSF) is removable per-user; 283 install permissions,
  41 services, 3 processes ≈733 MB, 28 dangerous runtime perms auto-granted (`dumpsys` evidence in `AUDIT.md` /
  `EXPOSED.md`). On the reference unit, removing GMS+GSF + Google Phone/Messages/Contacts/Clock worked and booted
  twice; microG cannot replace GMS on locked stock (needs unlock + GSI/KernelSU, see `MICROG.md`/`LINEAGE.md`).
- Phone default user 0 (Owner) is the only profile since the 2026-12-23 reset (the old user 10 "Personal" profile was
  wiped with the reset); earlier sessions had user 10 too. **Always pass `--user 0`** (bare `pm list packages` shows
  the union across users on multi-user setups).
- Fast reboot after `pm uninstall` loses recent uninstalls - see workflow step 3. Always wait ~25 s + `sync` first.
- Personal data: never commit serial numbers, `settings` dumps (`android_id`, MACs), or user-10 app lists. `logs/` is
  gitignored; `results/` only gets debloat logs (package/group/reason) and historical lists.

## Communication / repo hygiene

- Tell the user plainly what is verified vs unverified; no "done" until a reboot + `logcat -b crash` check.
- Update this file's **Current state** and the top of `README.md` after every significant change; keep `README.md`
  current-state short and move chronological detail to `AUDIT.md`/`POST-GMS-TELEMETRY.md`.
- Commit messages: what changed + why; push to `origin main` (`keeeaaan/moto-g06-debloat`).
