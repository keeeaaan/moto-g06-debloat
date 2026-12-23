# AGENTS.md — operating rules for agents working on this repo / the reference Moto G06

Read this **before touching the phone or any list**. These rules exist because two real bootloops happened on
2026-12-23 on this exact unit (`VVOB35.78-66`, Moto G06 2025 `lagos`). One needed a factory reset.

## Current state (keep this section updated)

- **2026-12-23 ~20:30:** after removing `com.google.android.sdksandbox` the phone hit a `system_server` crash loop
  (`PackageManagerService`: `There should exactly one sdk sandbox package; found 0: matches=[]`). No ADB fix exists
  (the crash happens before the `package` service registers), so the phone went through **Recovery → Wipe
  data/factory reset**. After it boots it is **stock Android 15 again** (GMS/GSF/Google/Moto apps restored;
  `user 0 ≈ 269`, `user 10 ≈ 292` packages).
- **All debloat on the phone from 2026-12-23 (waves 1–5, purge, HeliBoard/Brave/Fossify, GMS permission revokes,
  screen timeout, Bluetooth toggle) was undone by the reset.** The repo still holds every list, script and log.
- Next planned step: Linux day → unlock (`kaeru`/`tanuki`, Linux-only, wipes again) → LineageOS/TrebleDroid GSI →
  microG (`LINEAGE.md`, `MICROG.md`). If the phone is used before that, re-apply only the safe, verified lists.

## 🚫 HARD BLOCK — never uninstall / disable / suspend these (the script refuses them too)

| Package | What happens if removed | Rescue |
|---|---|---|
| `com.google.android.sdksandbox` / `com.android.sdksandbox` | `PackageManagerService` constructor throws `There should exactly one sdk sandbox package; found 0` → system_server loop **before `pm` exists** | **Factory reset or ROM flash only** |
| `com.android.devicelockcontroller` | system_server throws `DEVICE_LOCK_CONTROLLER_SERVICE not found` in `startOtherServices` | Retry `adb shell pm install-existing --user 0 com.android.devicelockcontroller` in a loop while system_server is briefly alive, then reboot |
| Any RRO overlay: `com.google.android.overlay.*`, `com.motorola.launcher3overlay`, `com.motorola.launcher3.overlay.*`, `com.motorola.android.launcher.overlay.*`, `com.ontim.*.overlay`, `com.mediatek.*overlay*`, `android.auto_generated_rro_product__`, anything under `/product/overlay`, `/vendor/overlay`, `/system.../overlay`; package names containing `overlay` | Uninstalling for the last user deletes `/data/resource-cache/<apk>@idmap`; zygote aborts on the next app fork (`Failed open(...@idmap)`) | `pm install-existing --user 0/10 <overlay>` + reboot to regenerate idmap |
| Core OS / mainline: `com.android.systemui`, `com.android.settings`, `com.android.providers.settings`, `com.android.phone`, `com.android.shell`, `com.google.android.permissioncontroller`, `com.google.android.providers.media.module`, `com.google.android.networkstack*`, `com.android.networkstack*`, `com.google.android.ext.services`, `com.google.android.packageinstaller`, `com.google.android.webview`, `com.google.android.cellbroadcast*`, `com.google.android.captiveportallogin`, `com.google.android.photopicker`, `com.google.android.documentsui`, `com.google.android.appsearch.apk`, `com.google.android.modulemetadata`, `com.google.mainline.telemetry`, `com.google.android.emergency`/safetycenter resources | Breaks the OS / updates / boot | n/a — never touch |
| `com.android.certinstaller`, `com.android.keychain`, `com.android.externalstorage`, `com.android.providers.*` (contacts, media, calendar, telephony, downloads, userdictionary, blockednumber, contactkeys, settings) | Boot/telephony/storage breakage | never touch |
| `com.motorola.paks`, `com.motorola.paks.notification` | Actually protected — `pm uninstall`/`disable-user`/`suspend` are refused by the system; `pm suspend` reports `false` for these | leave as-is (paks stock-disabled) |

Also: **never** `pm disable-user` / `pm suspend` `com.google.android.sdksandbox`. **Do not** rely on random
"safe to debloat" websites/DBs for boot safety (that is how `sdksandbox` got mis-classified). Do not uninstall
`com.google.android.setupwizard` expecting it to stay gone — this ROM force-restores/re-enables it every boot
(leave it; it crashes once per boot silently without GSF, harmless).

## Required workflow before removing ANY system/apex/OEM package

1. **Classify:** `/data/app/...` user apps (e.g. Play-Store preloads) are low risk. `/system`, `/system_ext`,
   `/product`, `/vendor`, `/apex` packages are **high risk until proven otherwise**.
2. **Check references first** (this is the step that was skipped):
   - `adb shell dumpsys package <pkg> | grep -E "codePath|flags|enabled="`
   - Search AOSP/known sources for the package: `PackageManagerService`, `SystemServer`, `framework-res`
     `config_*` strings, required services/providers (`getRequired*PackageName`).
   - Treat **no launcher icon / dormant / no running process** as *no evidence of removability*, not as evidence of safety.
3. **One risky package at a time, then `adb reboot` and verify:** `sys.boot_completed=1`, `pm list packages --user 0`
   count, roles, launcher home, Settings opens, `logcat -d -b crash` clean. Only then continue.
4. **Never batch multiple boot-path/system packages in one apply.** User-space apps can be batched; system packages cannot.
5. **Back up / write down rollback** before any risky step: `./restore.sh -p <pkg>` (once `pm` is alive) and the
   factory-reset reality for PackageManagerService-constructor landmines.
6. When in doubt: **leave it installed** and add it to `lists/optional.tsv` with the trade-off written down.

## Recovery playbook (phone won't boot / weird crashes)

- `adb devices` / `ioreg -p IOUSB -l -w 0 | grep "USB Product Name"` — the LG monitor USB hub often drops/re-adds
  the phone after reboots; wait 30–60 s or re-plug. `adb kill-server; adb start-server` helps. `adb root` is denied
  (production build).
- `adb shell 'logcat -d -b crash -t 120 | grep -A16 "FATAL EXCEPTION IN SYSTEM PROCESS"'` identifies the cause:
  - `sdk sandbox package; found 0` → **unfixable over ADB; Recovery → Wipe data/factory reset** (Power + Volume Up
    on the "No command" screen reveals the recovery menu).
  - `DEVICE_LOCK_CONTROLLER_SERVICE not found` → loop `adb shell pm install-existing --user 0 com.android.devicelockcontroller` every 1 s until it returns success (window is ~1–3 s per crash cycle), then reboot.
  - `GmsConfigOverlayASI ... @idmap` → `pm install-existing --user 0/10 com.google.android.overlay.gmsconfig.asi`
    + reboot (idmap regenerates at boot).
- After any boot fix, verify `sys.boot_completed=1`, counts, roles, `logcat -d -b crash` before more changes.
- Stock Recovery "No command": hold **Power**, press **Volume Up** once → menu → Volume Down/Power to navigate
  (**Wipe data/factory reset** is the only way to clear an uninstall record in `/data`; recovery has no shell/root).

## Scripts

- `debloat.sh` — dry-run by default; refuses HARD BLOCK packages (`PROTECTED_RE`) and logs `REFUSED`. `--apply` writes
  `logs/debloat-*.tsv` and `logs/latest.tsv`. Always dry-run with `--serial` specified if Fire TVs are also on ADB.
- `restore.sh` — `pm install-existing --user N` + `pm enable`. Works only when `pm` is alive.
- `gms_privacy.sh` — revoke/re-grant GMS+GSF runtime perms per user (`--show/--apply/--revert`); `pm revoke` kills GMS
  processes — check app launching afterwards.
- `privacy.sh` — sets global keys (`wifi_wakeup_enabled`, `wifi_scan_always_enabled`, `ble_scan_always_enabled`,
  `auto_wifi`, `upload_apk_enable`); `network_recommendations_enabled` is GMS-reset.
- Lists: `heavy.tsv` (67), `deep.tsv` (11), `aggressive.tsv` (3), `sneaky.tsv` (12), `google-audit.tsv` (5),
  `google-out.tsv` (7), `preload-bloat.tsv` (4, user-app preloads), `moto-google-purge.tsv` (**HISTORICAL,
  do not batch-run** — the non-`sdksandbox` Moto/Google rows were only verified in a live session, never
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
- Phone default user 0 (Owner) is active; user 10 ("Personal") is secondary; **always pass `--user 0` / `--user 10`**
  to `pm`/`cmd` (bare `pm list packages` shows the union).
- Personal data: never commit serial numbers, `settings` dumps (`android_id`, MACs), or user-10 app lists. `logs/` is
  gitignored; `results/` only gets debloat logs (package/group/reason) and historical lists.

## Communication / repo hygiene

- Tell the user plainly what is verified vs unverified; no "done" until a reboot + `logcat -b crash` check.
- Update this file's **Current state** and the top of `README.md` after every significant change; keep `README.md`
  current-state short and move chronological detail to `AUDIT.md`/`POST-GMS-TELEMETRY.md`.
- Commit messages: what changed + why; push to `origin main` (`keeeaaan/moto-g06-debloat`).
