# moto-g06-debloat

Tested, reversible ADB debloat + privacy audit for the **Motorola Moto G06 (2025, codename `lagos`, Android 15)**.
No root. No custom ROM. No wiping. Just `pm uninstall --user 0` with a per-package log and a one-command undo.

> **LineageOS GSI + microG (Linux day):** see [`LINEAGE.md`](LINEAGE.md) — no official LineageOS for `lagos`, so it's
> kaeru unlock (Linux) → LineageOS/TrebleDroid GSI → microG, with the full file checklist and step order.
>
> **Want Play Services itself gone (microG)?** See [`MICROG.md`](MICROG.md) — why a sideloaded APK can't replace GMS
> on locked stock, and the working Linux-only unlock → GSI/KernelSU → microG route for this exact `lagos` model.
>
> **📖 Start with [`EXPOSED.md`](EXPOSED.md)** — the full, shareable write-up of what Google and Motorola actually
> had on this phone (Play Services' 283 privileged permissions, the SMS/call-log/camera/mic/location grants it was
> born with, the tracker SDKs inside the remaining Google/Moto APKs, Branch in Moto Launcher, the un-disableable
> Firebase Moto package, and all the ad-tech that was silently pre-uninstalled). Raw evidence and the incident log
> are in [`AUDIT.md`](AUDIT.md).

> **2026-12-23 update — verified after the phone came back (19:22) and after the final pass (19:35)**
> - New: [`AUDIT.md`](AUDIT.md) — what Google and Motorola actually left on the phone (Play Services' 283 privileged
>   permissions, its SMS/call-log/camera/mic/location grants, tracker SDKs bundled in the remaining Google/Moto APKs,
>   Branch SDK in Moto Launcher, protected Firebase-enabled Moto `paks.notification`, the persistent `ontim.sidebar`
>   zombie, and more).
> - Waves: Play Store, Moto OTA and Gboard removed on user 0 (`lists/aggressive.tsv`); the dormant second profile
>   (user 10) debloated with heavy + deep + telemetry lists; Gboard replaced by **HeliBoard 4.2** (F-Droid, no INTERNET
>   permission); wave 4 removed Find My Device, Google Home, Google One, Wallet (no NFC) and Google Carrier Services
>   ([`lists/google-audit.tsv`](lists/google-audit.tsv)); GMS/GSF had 25 dangerous runtime permissions revoked per
>   profile with [`gms_privacy.sh`](gms_privacy.sh) (SMS, call log, contacts, camera, mic, media, nearby Wi-Fi/BLE,
>   body sensors, UWB, notifications, calendar — only location, `READ_PHONE_STATE`, `GET_ACCOUNTS`,
>   `ACTIVITY_RECOGNITION`, `BLUETOOTH_CONNECT` remain granted).
> - **2026-12-23 20:19–20:20 — final purge + incident:** removed the 4 Play-Store partner preloads (Perplexity, Copilot,
>   LinkedIn, Adobe Scan) and 16 more Moto/Google leftovers (MotoSetupWizard, MotoSecureCore, CoreSettingsExt,
>   MotoLegalSettings, OntimGesture, Dolby UI, Face Unlock, Sound Recorder, Moto Launcher → **Fossify Launcher**,
>   ConfigUpdater, Google Wallpapers, Google TTS → **eSpeak NG**, `com.google.android.sdksandbox`). Everything worked
>   before reboot (user 0 = 171 packages, user 10 = 190; HOME=Fossify Launcher, SMS=Fossify Messages, DIALER=Fossify
>   Phone, BROWSER=Brave, TTS=eSpeak NG, Settings opened fine). **On reboot the phone hit a system_server crash loop
>   because `com.google.android.sdksandbox` is boot-critical** (`PackageManagerService` throws before the package
>   service exists → `pm install-existing` can't run). **The phone needs a factory reset via Recovery** (wipes data);
>   after that redo the safe lists — never `com.google.android.sdksandbox`, `com.android.devicelockcontroller`, or any
>   RRO overlay. See [Never uninstall these](#️-never-uninstall-these). Logs: `results/debloat-purge-u0.tsv`, `-u10.tsv`.
> - **Google Play Services is OUT (2026-12-23 19:55):** `com.google.android.gms` + `com.google.android.gsf` removed on both
>   profiles (user 0 + user 10), along with Google Phone/Dialer, Google Messages, Google Contacts, Google Clock and
>   Google SetupWizard — see [`lists/google-out.tsv`](lists/google-out.tsv) and
>   `results/debloat-google-out-u0.tsv` / `-u10.tsv`. Fossify Phone (DIALER role), Fossify Messages (SMS role) and
>   Brave (BROWSER role) are the defaults on both profiles, with runtime permissions pre-granted; Fossify
>   Contacts/Calendar/Clock/Calculator/Notes/Gallery + Organic Maps are installed. Phone booted twice without GMS
>   (Bluetooth ON, HeliBoard, screen auto-lock off, zero GMS processes). No microG yet — that still needs the
>   Linux/unlock route in [`MICROG.md`](MICROG.md). **SetupWizard note (verified 20:12):** this ROM force-resets
>   `com.google.android.setupwizard` on every boot (uninstall, disable-user and suspend are all undone), and it then
>   crashes **once per boot, silently in the background**, because GSF is gone — no dialog/notification, phone boots
>   in ~20 s, only crash-buffer entry. Left as-is until microG/GSI. Restore anything with `./restore.sh -p <pkg>`.
> - **Prep for the microG switch (2026-12-23 evening):** FOSS replacements pre-installed on both profiles alongside
>   the Google defaults — Fossify Phone/Contacts/Messages/Calendar/Clock/Calculator/Notes/Gallery + Organic Maps
>   (8 new apps; counts now user 0 = **195**, user 10 = **211**); Play Services "Opt out of Ads Personalisation" switch
>   turned ON via the GMS Ads settings activity. Plan for tomorrow (needs Linux PC/live USB, wipes phone):
>   [`MICROG.md`](MICROG.md). Defaults are still Google Dialer/Messages/Contacts/Clock until we flip them.
> - **Two boot landmines were found the hard way** (see [Safety](#️-never-uninstall-these) and
>   [Incident](#incident--resolution)): `com.android.devicelockcontroller` is required by `system_server` at boot,
>   and uninstalling the RRO overlay `com.google.android.overlay.gmsconfig.asi` breaks zygote app launches. Both were
>   restored; the lists have been fixed. The phone was recovered, booted clean and re-verified.

| List | Rows | What it is |
|---|---:|---|
| [`lists/heavy.tsv`](lists/heavy.tsv) | 67 | Wave 1: ads/promo, Meta, Moto extras, Google apps, AOSP extras, telemetry |
| [`lists/deep.tsv`](lists/deep.tsv) | 11 | Wave 2: idle Google/AOSP extras and an already-disabled Moto helper |
| [`lists/aggressive.tsv`](lists/aggressive.tsv) | 3 | Wave 3 (user 0): Play Store, Motorola OTA, Gboard (after HeliBoard is selected) |
| [`lists/sneaky.tsv`](lists/sneaky.tsv) | 12 | Telemetry/ad-tech stack that was already uninstalled on user 0; now also removed from user 10 |
| [`lists/google-audit.tsv`](lists/google-audit.tsv) | 5 | Wave 4: Find My Device, Google Home, Google One, Wallet, Carrier Services (applied for user 0; carrier also for user 10) |
| [`lists/optional.tsv`](lists/optional.tsv) | 10 | Other candidates with trade-offs — read each reason first |

**Verified final counts (19:35):** user 0 went from **269 → 187** packages (79 removed in waves 1–2, 3 in wave 3,
5 in wave 4, + HeliBoard, + Brave re-enabled for user 0, + Fossify Gallery); user 10 went **292 → 203** (heavy 68 +
deep 11 + sneaky 12 + Carrier Services 1 = 92 removed, + HeliBoard, + Fossify Gallery; the 4 other wave-4 apps were
not installed there). Brave (`com.brave.browser`) is now the default browser on user 0 (`android.app.role.BROWSER`
role holder) and **Fossify Gallery 1.14.3** (F-Droid, sha256 `2d330eda61579d2ae499bc2accab6e4d6bb77de96d2877ff90e481fac96e1b76`)
is installed as the gallery. Screen auto-lock is disabled (`screen_off_timeout=2147483647`). `pm list packages -d --user 0`
shows only protected `com.motorola.paks` and `com.android.devicelockcontroller` (installed + OEM-disabled, which is
the safe state). `com.ontim.sidebar` is gone after the reboot. No removed-package crashes in `logcat -b crash` since
recovery — the only crash-buffer entries were the stock Bluetooth snoop-log bug when BT was enabled, since fixed
(see [Known issues](#known-issues-from-testing)).

## ⚠️ Never uninstall these

- **`com.android.devicelockcontroller`** (Device Lock Controller). If it is uninstalled for every user,
  `system_server` dies at boot with
  `RuntimeException: Service with android.app.action.DEVICE_LOCK_CONTROLLER_SERVICE not found` and the phone
  bootloops. It is fine to leave it installed and disabled (that was the stock state); it has been removed from
  `lists/heavy.tsv`. Recovery if you already removed it: retry `adb shell pm install-existing --user 0 com.android.devicelockcontroller`
  in a loop while `system_server` is briefly alive, then reboot.
- **`com.google.android.sdksandbox`** (SDK Sandbox, from the AdServices APEX). Removing it makes `PackageManagerService`
  throw `There should exactly one sdk sandbox package; found 0: matches=[]` **inside its constructor** at boot, before
  the `package` service registers — so `pm install-existing` cannot rescue it (ADB shell works, but `cmd: Can't find
  service: package`). The only fix is a factory reset / ROM flash. Never uninstall it; `pm disable-user` on it is
  reported to break boot the same way.
- **System RRO overlays** — `com.google.android.overlay.*`, anything under `/product/overlay`, `/system/.../overlay`.
  Uninstalling one for the last user deletes `/data/resource-cache/<apk>@idmap`; zygote then aborts on the next app
  fork (`Failed open(...@idmap): No such file or directory`) until a reboot. `com.google.android.overlay.gmsconfig.asi`
  was removed from `lists/sneaky.tsv` and restored on both users.
- **Play Services / GSF** (`com.google.android.gms`, `com.google.android.gsf`) — WhatsApp, Snapchat, Reddit, TikTok,
  push notifications and fused location depend on them. Harden permissions instead (see `AUDIT.md`).
- **Protected:** `com.motorola.paks` and `com.motorola.paks.notification` reject `pm uninstall --user 0`,
  `pm disable-user` and `pm suspend` (`package is protected`). `paks` is disabled on stock. Only root removes
  `paks.notification`.
- Other core keepers: Moto Launcher + overlays (the only HOME app), WebView, Permission Controller, Media Provider,
  SystemUI, Settings, Phone/Dialer, Messages, Contacts, Camera, Gboard/HeliBoard, Network Stack, Bluetooth,
  `com.google.android.ext.services`, `com.google.android.apps.wallpaper` (only `SET_WALLPAPER` resolver),
  `com.google.android.tts`.

## Tested on

| | |
|---|---|
| Device | Motorola Moto G06 (`moto g06`, `ro.product.device=lagos`) |
| Android | 15 |
| Build | `VVOB35.78-66` (security patch 2025-09-05) |
| Chipset | MediaTek Helio G81 Ultra / 4 GB RAM, **no NFC** (`ro.boot.product.hardware.sku=nonfc_dsds`) |
| Profiles | User 0 (Owner) and dormant User 10 ("Personal") |
| Result | 269 → **188** packages on user 0; 292 → **201** on user 10 (expected 190 / 202 after incident restores) |

Package names differ by model, region, carrier and build. If your G06 is on another build, **run the dry run and
check the list first**.

## What it removes

### Wave 1 — `lists/heavy.tsv` (67 packages)

| Group | Count | Examples |
|---|---:|---|
| Google apps & background services | 20 | Gmail, Drive, Maps, Photos, YouTube, YouTube Music, Google TV, Meet, Gemini, Google app/Search, Files, Android Auto, Personal Safety, Digital Wellbeing, Device Health, Android System Intelligence, Location History, carrier Wi-Fi, GMS Supervision |
| Motorola | 16 | Device Help (`com.motorola.genie`), MotoCare, Moto Help, Game Mode, Security Hub, Moto Signature, Moto Account, Moto Installer, Enterprise services, both CIT test apps, Time & Weather widget, sidebar, FM Radio |
| AOSP extras | 9 | Chrome, easter egg, Daydream, System Tracing, Device Diagnostics, Device-as-Webcam, SIM Toolkit, Print Spooler, Built-in Print Service |
| Setup / partner junk | 9 | Partner bookmarks, Chrome homepage override, print recommendations, Pixel customization, Google feedback, one-time initializer, partner setup, Restore stub, setup-wizard search selector |
| Telemetry | 3 | Lenovo Service Framework, modem stats, Wi-Fi metrics |
| Meta | 3 | Facebook App Manager / App Installer / Services |
| Adware | 3 | InMobi Weather, InMobi Installer, Taboola lockscreen feed |
| Ads / promo | 2 | Aura/MotoApps (`com.aura.oobe.motorola`), DT Ignite (`com.dti.motorola`) |
| Accessibility | 2 | TalkBack, Switch Access |

> `com.android.devicelockcontroller` was row #68 in the first published version of this list. It has been removed
> because uninstalling it for all users bootloops the phone — see [Safety](#️-never-uninstall-these).

### Wave 2 — `lists/deep.tsv` (11 packages)

| Group | Count | Examples |
|---|---:|---|
| Google | 3 | Health Connect UI + backup hook, Hotspot 2.0 / Passpoint online sign-in |
| AOSP | 7 | legacy USB backup, legacy bookmark provider, live-wallpaper picker, legacy AudioFX, HTML viewer, DSU (dev-only), work-profile provisioning |
| Motorola | 1 | `com.ape.personalize` (was already disabled on the unit) |

### Wave 3 — `lists/aggressive.tsv` (3 packages, user 0)

| Package | Why | Trade-off |
|---|---|---|
| `com.android.vending` (Play Store) | Two processes, ~290 MB RSS; needs a Google account and phones home constantly | No Play in-app purchases / licence checks for some paid Play apps / Play Games. Aurora Store + F-Droid cover installs. `./restore.sh -p com.android.vending` |
| `com.motorola.ccc.ota` | The last Motorola background process on user 0 (~139 MB RSS), automatic update checks | No OTA notifications/patches. Reinstall temporarily when you want to update. |
| `com.google.android.inputmethod.latin` (Gboard) | ~252 MB RSS; cloud/usage features | Only run **after** HeliBoard is installed and selected. Fallback below. |

### Sneaky / telemetry (`lists/sneaky.tsv`, 12 packages)

Already uninstalled on user 0 of the reference unit; stripped from user 10 on 2026-12-23. Full explanations in
[`AUDIT.md`](AUDIT.md) and in the TSV: Privacy Sandbox **AdServices** (`adservices.api`, `mainline.adservices`),
**Federated Compute**, **On-Device Personalization**, **Cross-Device Services / ambient streaming**,
`com.mediatek.atmwifimeta` (Wi-Fi metrics), `com.mediatek.gbaservice`, **Motorola CCC** device-management / PLM /
notification, **Google call-log backup**, and `android.autoinstalls.config.motorola.layout`.

### Every row has its own reason in its TSV.

Full lists: [`lists/heavy.tsv`](lists/heavy.tsv), [`lists/deep.tsv`](lists/deep.tsv),
[`lists/aggressive.tsv`](lists/aggressive.tsv), [`lists/sneaky.tsv`](lists/sneaky.tsv).

### Wave 4 — `lists/google-audit.tsv` (5 Google packages, applied 2026-12-23)

Find My Device, Google Home, Google One, Google Wallet (useless on this non-NFC SKU), Google Carrier Services.
Each carried Clearcut / Firebase Analytics / Measurement / Phenotype / location SDK references and extra
permissions. All 5 removed for user 0; for user 10 only Carrier Services was installed and removed. See
[`AUDIT.md`](AUDIT.md) §B/E for the evidence. The only functional loss is RCS chats in Google Messages (Carrier
Services); SMS/MMS keep working. Restore any of them with `./restore.sh -p <package>`.

### GMS permission hardening — `gms_privacy.sh`

Play Services and GSF share UID 10144 and are born with every dangerous permission granted. On 2026-12-23,
**25 runtime permissions were revoked for both packages on users 0 and 10**: SMS read/receive/send/MMS,
call-log read/write, process outgoing calls, place calls, contacts read/write, camera, microphone, photos/videos/
audio + media location, nearby Wi-Fi devices, body sensors, UWB ranging, Bluetooth scan/advertise, notifications,
calendar and legacy storage. Left granted on purpose: fine/coarse/background location, `READ_PHONE_STATE`,
`GET_ACCOUNTS`, `ACTIVITY_RECOGNITION`, `BLUETOOTH_CONNECT` (needed by push/accounts/fused location and mostly
`SYSTEM_FIXED`). Run it per profile; `--revert` grants them back:

```bash
./gms_privacy.sh --show                # table of granted/denied for user 0
./gms_privacy.sh --apply               # revoke (kills GMS processes for a moment; they respawn)
./gms_privacy.sh --revert              # grant them back
./gms_privacy.sh --user 10 --apply     # second profile
```

Trade-off: Google's SMS OTP autofill (SMS Retriever) stops working for apps that rely on Play services; codes still
arrive as normal SMS. GMS `pm revoke` kills its processes, so if an RRO idmap is missing zygote will surface it at
that moment — this is exactly how the `gmsconfig.asi` landmine was found.

## Keyboard swap — Gboard → HeliBoard

- Installed **HeliBoard 4.2** from F-Droid (`helium314.keyboard`), APK sha256
  `69b2b2fb349934371b1ed2d3569541cc0bda987f8aaf5eb5f5b157961f76de86`; permissions: boot/vibrate/user-dictionary/
  contacts (runtime, not granted) — **no INTERNET**. Selected IME: `helium314.keyboard/.latin.LatinIME`.
- Quirk: `ime set` / `settings put secure default_input_method` were silently reverted to Gboard while Gboard stayed
  enabled. Only after `pm disable-user --user 0 com.google.android.inputmethod.latin` did HeliBoard stick (briefly
  falling back to the Google TTS voice IME in between); Gboard was then uninstalled.
- **If the keyboard disappears or HeliBoard misbehaves:** `./restore.sh -p com.google.android.inputmethod.latin`,
  then set Gboard/HeliBoard in Settings → System → Keyboard, or over ADB:
  `adb shell ime enable helium314.keyboard/.latin.LatinIME; adb shell ime set helium314.keyboard/.latin.LatinIME`.
- The `secure` setting `enabled_input_methods` still contains a stale Gboard entry. Harmless.

## Second profile — user 10 ("Personal")

Debloated without switching profiles on the phone (`--user 10`): heavy (68) + deep (11) + sneaky (13 at the time,
12 after restoring the RRO overlay) + Carrier Services = **92 removed**, 292 → **202** packages including HeliBoard
and the restored `com.android.devicelockcontroller`. Personal apps in that profile were left untouched (messaging,
VPN, browser, smart-home, etc.). Only `com.motorola.paks` and `com.android.vending` were already disabled there.
GMS/GSF permissions were hardened on user 10 too.

## Incident & resolution

While auditing, revoking `READ_CALL_LOG` from GMS killed its processes; the respawn exposed the missing idmap from
the earlier RRO overlay uninstall (`com.google.android.overlay.gmsconfig.asi`), and the recovery reboot then exposed
the missing Device Lock Controller package (`com.android.devicelockcontroller`). Both were restored from userdata over
ADB (`pm install-existing`), then the phone dropped off USB right afterwards and stayed invisible for ~7 minutes.
It came back on its own, unlocked: `sys.boot_completed=1`, user 0 = 190 packages, no new crash entries. Wave 4 and
the GMS revokes were then applied and verified (185 / 202 packages; GMS processes respawned; Settings launched and
the launcher resumed; no removed-package crashes since 19:20 — the only crash-buffer entries were the stock Bluetooth
snoop-log bug (fixed 19:31, see [Known issues](#known-issues-from-testing))). If another removed package ever blocks a boot stage, retry
`adb shell pm install-existing --user 0 <pkg>` in a loop while `system_server` is briefly alive. Full timeline:
[`AUDIT.md`](AUDIT.md) §Incident.

## What is deliberately kept

- **Core Android:** SystemUI, Settings, Moto Launcher + overlays, WebView, Permission Controller, Camera, Dialer,
  Messages, Contacts, Clock, Media Provider, Downloads, Network Stack, Bluetooth, `com.android.settings.intelligence`.
- **Google:** Play Services (`com.google.android.gms`), GSF, Permission Controller, Media Provider, ExtServices,
  Network Stack, Captive Portal Login, emergency alerts, CellBroadcast, AppSearch, Google TTS, Google Wallpapers
  (`SET_WALLPAPER` resolver), SetupWizard (dormant), `com.google.mainline.telemetry` (16 KB mainline version marker).
  Dialer/Messages/Contacts run as Google apps; Messages' `:rcs` Jibe process (~100 MB) can be dropped by turning off
  RCS chats in the app.
- **Motorola:** Moto Launcher (bundles Branch SDK — the only HOME app, so it stays; see `AUDIT.md`),
  `com.motorola.coresettingsext` (~88 MB, Moto settings backend), `com.motorola.android.providers.settings`,
  `com.motorola.motosecurecore` (Moto Secure backend, untested cut), `com.motorola.paks.notification` (protected),
  Moto gestures, Face Unlock (`com.ape.faceunlock`, ~73 MB), Dolby (`com.dolby.daxservice`), MediaTek, Trustonic.
- **Kept on purpose, with trade-offs:** Google Wallpapers, Google TTS, SetupWizard, AppSearch, Face Unlock,
  Sound Recorder, `com.ape.performances` — reasons in [`lists/optional.tsv`](lists/optional.tsv).

## Privacy toggles that need the phone UI

ADB cannot reliably flip these (Play services owns them; e.g. writing `network_recommendations_enabled=0` is
immediately reset to `1`), so do them by hand in Settings:

- **Usage & diagnostics:** Settings → Security & privacy → More security & privacy → Usage & diagnostics → **off**.
- **Ads:** Settings → Google → All services → Ads → **Delete advertising ID** / opt out of Ads Personalization.
- **Network preferences:** Settings → Network & internet → Internet → Network preferences → turn off
  "Turn on Wi-Fi automatically" and any "Open Wi-Fi network" / notification suggestions.
- **Play Protect cloud scanning:** with Play Store gone this is less relevant, but Settings → Security & privacy →
  App security → Google Play Protect → turn off "Improve harmful app detection" (the matching global key
  `upload_apk_enable` was `1` on the reference unit).
- **RCS:** Google Messages → Settings → RCS chats → off (drops the `:rcs` process and Google Jibe routing).
- **Backups:** Settings → System → Backup → confirm you are not backing up to Google unless you want to.
- **Private DNS (optional):** Settings → Network & internet → Private DNS → provider hostname if you use one
  (e.g. a DoT resolver you trust); stock mode is `opportunistic`.
- **Gboard** privacy toggle is no longer relevant on user 0 (Gboard removed); if you restore Gboard, turn
  "Share usage statistics" off.

`./privacy.sh` does the part that *does* stick via ADB:

```bash
./privacy.sh --show     # current values
./privacy.sh --apply    # wifi_wakeup_enabled, wifi_scan_always_enabled, ble_scan_always_enabled, auto_wifi, upload_apk_enable → 0
./privacy.sh --revert   # stock values (1, 0, 0, 1, 1)
```

`auto_wifi` and `upload_apk_enable` were added after reading the audit dump (both were `1` on the reference unit);
they were applied on 2026-12-23 19:25 and read back as `0` (all five keys = 0). `network_recommendations_enabled`
still resets to `1` (GMS-owned).

## Requirements

- macOS or Linux shell (Windows: use WSL or Git Bash)
- [Android SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) (`adb` on your `PATH`)
- USB debugging enabled: Settings → About phone → tap **Build number** 7×, then Settings → System →
  Developer options → **USB debugging**

## Quick start

```bash
git clone https://github.com/keeeaaan/moto-g06-debloat.git
cd moto-g06-debloat

adb devices                 # confirm the phone is listed and authorised
./debloat.sh                # DRY RUN wave 1: shows what would be removed, changes nothing
./debloat.sh --apply        # remove wave 1 (logged to logs/)
./debloat.sh --list lists/deep.tsv --apply            # wave 2
./debloat.sh --list lists/aggressive.tsv --apply      # wave 3 — ONLY after HeliBoard (or another IME) is installed + selected!
./debloat.sh --list lists/google-audit.tsv --apply    # wave 4: Find My Device, Google Home, Google One, Wallet, Carrier Services
./debloat.sh --user 10 --list lists/deep.tsv --apply  # same for a second profile (repeat aggressive/google-audit as needed)
./privacy.sh                # optional: Wi-Fi wakeup/background scanning/APK upload keys
./gms_privacy.sh --apply    # optional: revoke Play Services' dangerous runtime permissions (run per user)
./tweaks.sh                 # optional: 0.5x animations for a snappier feel
```

Undo at any time with `./restore.sh` (latest run), `./restore.sh --list lists/deep.tsv`, or `./restore.sh -p <pkg>`.

After a reboot / debloat, fix these by hand:

1. **Default browser** — Chrome is gone and the BROWSER role was empty. Settings → Apps → Default apps →
   Browser app → pick Brave.
2. **Gallery** — Photos was the only gallery app. Install e.g. Fossify Gallery from F-Droid/Aurora.
3. **Weather** — InMobi Weather and the Moto widget are removed, so lockscreen weather shows `--`.
4. **Keyboard** — confirm HeliBoard appears; if not, restore Gboard (see [Keyboard swap](#keyboard-swap--gboard--heliboard)).
5. **Play Store** — install/use Aurora Store + F-Droid (already present on the reference unit).
6. **Gallery / Browser** — the reference unit has **Fossify Gallery 1.14.3** installed and **Brave** as the default
   browser on user 0; on another phone pick any gallery and browser you trust.

Then check: call someone, send an SMS, take a photo, open the keyboard, open Aurora/F-Droid, WhatsApp/Snapchat push.

## Script options

### `debloat.sh`

| Option | Meaning |
|---|---|
| `--apply` | Perform the removals (without it: dry run, default) |
| `--dry-run` | Show what would be removed |
| `--user N` | Android user id to modify (default `0`; see `adb shell pm list users`) |
| `--serial ID` | Pick a device when more than one is connected (or set `ANDROID_SERIAL`) |
| `--list FILE` | Use another TSV list (default `lists/heavy.tsv`; try `lists/deep.tsv`, `lists/aggressive.tsv`) |
| `--force` | Skip the Moto G06 model check |

`--apply` writes `logs/debloat-<timestamp>.tsv` and updates `logs/latest.tsv`.
For each package the script tries `pm uninstall -k --user N <pkg>`; if the package is protected it falls back to
`pm disable-user --user N <pkg>`. Nothing on the system partition is deleted. No root, no `pm clear`.
Comment lines (`#`) in a list are ignored — notes and do-not-remove warnings live there.

### `restore.sh`

```bash
./restore.sh                                   # restore everything in logs/latest.tsv
./restore.sh --log logs/debloat-20261223.tsv   # restore a specific run
./restore.sh -p com.google.android.apps.photos # restore one package
./restore.sh -p com.google.android.inputmethod.latin  # emergency keyboard recovery
./restore.sh --list lists/heavy.tsv            # reinstall every package from a list
./restore.sh --dry-run                         # show what would be restored
```

Restoring uses `pm install-existing --user N <pkg>` then `pm enable --user N <pkg>`.

### `tweaks.sh` and `privacy.sh`

```bash
./tweaks.sh             # 0.5x animations
./tweaks.sh --revert    # 1.0x
./tweaks.sh --show      # print current values

./privacy.sh --apply    # stop Wi-Fi wakeup + background Wi-Fi/BLE scanning + auto_wifi + upload_apk_enable
./privacy.sh --revert   # stock values
./privacy.sh --show
```

## Known issues from testing

- **Bluetooth crash-loop when Bluetooth is switched on — fixed 2026-12-23 19:31.** When Bluetooth was enabled at
  19:25, `com.android.bluetooth` aborted repeatedly (50 aborts between 19:25 and 19:30) with
  `snoop_logger.cc:585 OpenNextSnoopLogFile: Unable to open snoop log at
  "/data/misc/bluetooth/logs/btsnoop_hci.log.filtered", error: "Permission denied"` and the adapter fell back to OFF.
  **Root cause:** Developer options → **Enable Bluetooth HCI snoop log** was set to **"Enabled filtered"** on
  this unit; this ROM's Bluetooth user cannot write the filtered snoop file, and the stack treats that as fatal.
  **Fix:** set Developer options → Enable Bluetooth HCI snoop log → **Disabled** (via Settings UI; Settings holds
  the privilege to write `persist.bluetooth.btsnooplogmode`, `setprop` from an adb shell is denied by SELinux).
  Verified afterwards: Bluetooth enabled and stayed `state: ON` (process alive), 0 new snoop aborts after the last
  pre-fix one at 19:30:29. Nothing in the debloat touches `/data/misc/bluetooth` or Bluetooth permissions — this is
  a stock-ROM bug, and the same toggle is the first thing to check if it ever recurs.

## Moto G06 notes from testing

- **Multi-user quirk:** `pm list packages` (no `--user`) prints the **union of all users**, and `pm list packages -d`
  mixes disabled states from every user. The reference G06 has an unused secondary profile (`UserInfo{10:Personal}`)
  that made the phone look "not debloated" while user 0 was already clean. Always pass `--user 0` when checking:

  ```bash
  adb shell pm list packages --user 0 | wc -l
  adb shell pm list packages -d --user 0
  ```

  The scripts do this for you. To debloat a secondary profile too, pass `--user 10`.
- **Uninstalling a system package on the last user can remove it from the system resolver.** `com.android.devicelockcontroller`
  was harmless while installed for user 10, but once removed there too it broke `system_server` at boot. Before
  uninstalling a system app on a second profile, ask whether `system_server` or another user's app resolves a service
  from it.
- **Never uninstall RRO overlays** (`com.google.android.overlay.*`, `/product/overlay`). See [Safety](#️-never-uninstall-these).
- **Persistent apps** (e.g. `com.ontim.sidebar`, `/system/app/SideBar/SideBar.apk`) keep running after
  `pm uninstall --user 0` until reboot; `am force-stop` did not kill the zombie. `pm disable-user` on the
  already-uninstalled package succeeded and it should stay dead after a reboot.
- **The Moto launcher survives** without the Google app; its search widget may be gone or empty. It bundles the
  Branch SDK (see `AUDIT.md`); it is the only HOME app, so keep it.
- **Removing Android System Intelligence (`com.google.android.as`)** removes smart suggestions/live captions; no
  crashes were logged on the tested build.
- **GMS `pm revoke` kills its processes** for a moment; the respawn can expose stale zygote/overlay state. Revoke
  permissions one at a time and verify apps can still fork/launch afterwards.
- This repo was built from real runs on one unit; raw logs are in [`results/`](results) and
  [`snapshots/`](snapshots).

## Repository layout

```
debloat.sh                 main script (dry-run by default, --apply to act)
restore.sh                 undo a run / restore individual packages
tweaks.sh                  optional 0.5x animation scales
privacy.sh                 optional background scanning / Wi-Fi wakeup / APK upload settings
gms_privacy.sh             revoke/re-grant GMS + GSF dangerous runtime permissions (reversible)
lib/common.sh              shared adb/device helpers
EXPOSED.md                 the public write-up: every sneaky Google/Motorola finding, with evidence
POST-GMS-TELEMETRY.md      what telemetry remains after Play Services removal (2026-12-23 20:13 audit)
MICROG.md                  plan for replacing Play Services with microG (needs Linux PC + unlock/wipe)
LINEAGE.md                 plan for LineageOS-GSI + microG on Linux day (unlock → GSI → microG checklist)
AUDIT.md                   raw Google + Motorola audit, evidence, incident and applied cuts (2026-12-23)
lists/heavy.tsv            wave 1: 67 packages (devicelockcontroller removed — boot-critical)
lists/deep.tsv             wave 2: 11 idle extras
lists/aggressive.tsv       wave 3: Play Store, Moto OTA, Gboard (user 0)
lists/sneaky.tsv           telemetry/ads stack already uninstalled on user 0; applied to user 10
lists/google-audit.tsv     wave 4: Find My Device, Google Home, Google One, Wallet, Carrier Services (applied)
lists/google-out.tsv       wave 5: GMS, GSF, Google Phone/Messages/Contacts/Clock/SetupWizard (applied, GMS OUT)
lists/preload-bloat.tsv    Play-Store partner preloads on user 0 (Perplexity, Copilot, LinkedIn, Adobe Scan) — pending
lists/optional.tsv         extra candidates NOT removed by default — read each reason first
results/debloat-log.tsv                  wave 1 result log (user 0)
results/debloat-wave2-log.tsv            wave 2 result log (user 0)
results/debloat-wave3-aggressive-u0.tsv  wave 3 result log (user 0)
results/debloat-wave4-google-audit-u0.tsv  wave 4 result log (user 0)
results/debloat-wave4-google-audit-u10.tsv wave 4 result log (user 10 — Carrier Services only)
results/debloat-user10-wave1-heavy.tsv   user 10 heavy log
results/debloat-user10-wave2-deep.tsv    user 10 deep log
results/debloat-user10-wave3-telemetry.tsv  user 10 sneaky log
results/user0-installed-after.txt        user 0 packages after wave 1 (201)
results/user0-installed-after-wave2.txt  user 0 packages after wave 2 (190)
snapshots/VVOB35.78-66/    pre-debloat package snapshots (all / system / third-party)
logs/                      created at runtime, git-ignored
```

## Disclaimer

Use at your own risk. Removing system packages can break features and bootloops are possible if you edit the list
(see [Safety](#️-never-uninstall-these) and the incident in [`AUDIT.md`](AUDIT.md)). Package names change between
builds. Back up your data, keep `logs/latest.tsv`, and don't uninstall boot-critical services. Nothing here grants
root or modifies the system partition. Not affiliated with Motorola or Lenovo.

## License

MIT — see [LICENSE](LICENSE).
