# moto-g06-debloat

Tested, reversible ADB debloat for the **Motorola Moto G06 (2025, codename `lagos`, Android 15)**.
No root. No custom ROM. No wiping. Just `pm uninstall --user 0` with a per-package log and a one-command undo.

Two tested package lists, applied in waves on a real Moto G06:

| List | Packages | What it is |
|---|---:|---|
| [`lists/heavy.tsv`](lists/heavy.tsv) | 68 | Main debloat: ads/promo, Meta, Moto extras, Google apps, AOSP extras, telemetry |
| [`lists/deep.tsv`](lists/deep.tsv) | 11 | Second wave: idle Google/AOSP extras and an already-disabled Moto helper |

**Result on the reference G06: user 0 went from 269 → 190 packages (79 removed)**, phone still boots clean
with calls, SMS, camera, keyboard, launcher, Play Services and OTA intact.

## Tested on

| | |
|---|---|
| Device | Motorola Moto G06 (`moto g06`, `ro.product.device=lagos`) |
| Android | 15 |
| Build | `VVOB35.78-66` (security patch 2025-09-05) |
| Chipset | MediaTek Helio G81 Ultra / 4 GB RAM |
| Profile | User 0 (Owner) |
| Result | 269 → **190** packages for user 0; 79 removed; no crashes in `logcat -b crash` |

Package names differ by model, region, carrier and build. If your G06 is on another build, **run the dry run and
check the list first**.

## What it removes

### Wave 1 — `lists/heavy.tsv` (68 packages)

| Group | Count | Examples |
|---|---:|---|
| Google apps & background services | 20 | Gmail, Drive, Maps, Photos, YouTube, YouTube Music, Google TV, Meet, Gemini, Google app/Search, Files, Android Auto, Personal Safety, Digital Wellbeing, Device Health, Android System Intelligence, Location History, carrier Wi-Fi, GMS Supervision |
| Motorola | 16 | Device Help (`com.motorola.genie`), MotoCare, Moto Help, Game Mode, Security Hub, Moto Signature, Moto Account, Moto Installer, Enterprise services, both CIT test apps, Time & Weather widget, sidebar, FM Radio |
| AOSP extras | 10 | Chrome, easter egg, Daydream, System Tracing, Device Diagnostics, Device-as-Webcam, SIM Toolkit, Device Lock Controller, Print Spooler, Built-in Print Service |
| Setup / partner junk | 9 | Partner bookmarks, Chrome homepage override, print recommendations, Pixel customization, Google feedback, one-time initializer, partner setup, Restore stub, setup-wizard search selector |
| Telemetry | 3 | Lenovo Service Framework, modem stats, Wi-Fi metrics |
| Meta | 3 | Facebook App Manager / App Installer / Services |
| Adware | 3 | InMobi Weather, InMobi Installer, Taboola lockscreen feed |
| Ads / promo | 2 | Aura/MotoApps (`com.aura.oobe.motorola`), DT Ignite (`com.dti.motorola`) |
| Accessibility | 2 | TalkBack, Switch Access |

### Wave 2 — `lists/deep.tsv` (11 packages)

| Group | Count | Examples |
|---|---:|---|
| Google | 3 | Health Connect UI + backup hook, Hotspot 2.0 / Passpoint online sign-in |
| AOSP | 7 | legacy USB backup, legacy bookmark provider, live-wallpaper picker, legacy AudioFX, HTML viewer, DSU (dev-only), work-profile provisioning |
| Motorola | 1 | `com.ape.personalize` (was already disabled on the unit) |

Every row has its own reason in the TSV. Full lists: [`lists/heavy.tsv`](lists/heavy.tsv),
[`lists/deep.tsv`](lists/deep.tsv).

### What is deliberately kept

- **Core Android:** SystemUI, Settings, Moto Launcher + overlays, WebView, Permission Controller, Gboard, Camera,
  Dialer, Messages, Contacts, Clock, Calendar, Calculator, Media Provider, Downloads, Network Stack, Bluetooth.
- **Google:** Play Services (`com.google.android.gms`), GSF, Play Store (`com.android.vending`, see below),
  Google Play Services overlays, `com.google.mainline.telemetry` (a 16 KB mainline version marker, not an app —
  removing it only breaks update bookkeeping).
- **Motorola:** OTA (`com.motorola.ccc.ota`), Moto Secure core/vault, Moto gestures, Face Unlock, Dolby,
  MediaTek and Trustonic services.
- **Protected:** `com.motorola.paks` and `com.motorola.paks.notification` reject `pm uninstall --user 0`
  (`package is protected`). `paks` is disabled on stock; `paks.notification` is inert while `paks` is disabled.

## What's left after wave 2 (analysis)

Nothing else on user 0 is adware or vendor telemetry. These are the remaining optional cuts, in order of what
they actually save. Add any of them to a custom TSV and run `./debloat.sh --list <file> --apply`, or try them from
[`lists/optional.tsv`](lists/optional.tsv) (every row has a reason).

| Package | What it does | Cost of keeping (observed on the reference G06) | Verdict |
|---|---|---|---|
| `com.android.vending` | Play Store | Two processes, **~290 MB RSS** combined (`:background` + `:quick_launch`) | **Best next cut** if you use Aurora/F-Droid. Breaks Play in-app purchases and licence checks for some paid Play apps. `./restore.sh -p com.android.vending` brings it back. |
| `com.motorola.ccc.ota` | Motorola OTA updater | **~139 MB RSS**, checks for updates in background | Remove only if you accept no OTA checks; reinstall temporarily to pull an update. |
| `com.google.android.inputmethod.latin` | Gboard | **~252 MB RSS** | Not telemetry, just heavy. Install and select HeliBoard / FUTO / Unexpected Keyboard **first**, then uninstall. Also turn off Gboard's "Share usage statistics". |
| `com.google.android.tts` | Text-to-speech | tiny, idle | Only remove if you never use read-aloud / screen readers. |
| `com.google.android.apps.wallpaper` | Google wallpaper picker | small | Removing can make the launcher's wallpaper picker empty until another gallery app is installed. |
| `com.google.android.appsearch.apk` | On-device AppSearch index | small | Expert-only; may degrade launcher/settings search further. |
| `com.ape.faceunlock` | Face Unlock | idle | Remove if you only use the fingerprint reader (turn it off in Settings first). |
| `com.ape.soundrecorder` | Sound Recorder | idle | Remove if you never record audio. |
| `com.ape.performances` | "Desempeño" privileged helper | small | Untested removal; tied to Moto power/performance behaviour. Leave unless you want to experiment. |
| `com.google.android.gms` / `gsf` | Play services | ~520 MB RSS | **Do not remove** — WhatsApp, Snapchat, Reddit, push notifications, location and most third-party apps depend on it. |

Background/telemetry facts from the reference unit after wave 2:

- No `com.facebook.*`, `com.inmobi.*`, `com.taboola.*`, `com.aura.oobe.*`, `com.dti.motorola`, `com.lenovo.lsf.user`,
  modem/Wi-Fi metrics, Moto account or Moto device-management packages remain on user 0.
- `com.motorola.ccc.devicemanagement`, `ccc.mainplm` and `ccc.notification` exist only in the dormant secondary
  profile on the reference unit — they were never installed on user 0.
- The only Motorola-specific app process left on user 0 is `com.motorola.ccc.ota`.

## Privacy toggles that need the phone UI

ADB cannot reliably flip these (Play services owns them; e.g. writing `network_recommendations_enabled=0` is
immediately reset to `1`), so do them by hand in Settings:

- **Usage & diagnostics:** Settings → Security & privacy → More security & privacy → Usage & diagnostics → **off**.
- **Ads:** Settings → Google → All services → Ads → **Delete advertising ID** / opt out of Ads Personalization.
- **Network preferences:** Settings → Network & internet → Internet → Network preferences → turn off
  "Turn on Wi-Fi automatically" (and any "Open Wi-Fi network" / notification suggestions).
- **Gboard:** Gboard settings → Privacy → **Share usage statistics off**.
- **Backups:** Settings → System → Backup → confirm you are not backing up to Google unless you want to.
- **Private DNS (optional):** Settings → Network & internet → Private DNS → provider hostname if you use one
  (e.g. a DoT resolver you trust). The stock mode is `opportunistic`.

`./privacy.sh` does the part that *does* stick via ADB (background scanning / Wi-Fi wakeup):

```bash
./privacy.sh --show     # current values
./privacy.sh --apply    # wifi_wakeup_enabled, wifi_scan_always_enabled, ble_scan_always_enabled → 0
./privacy.sh --revert   # stock values
```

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
./debloat.sh --list lists/deep.tsv           # dry run wave 2
./debloat.sh --list lists/deep.tsv --apply   # remove wave 2 (logged to logs/)
./privacy.sh                # optional: stop Wi-Fi wakeup / background scanning
./tweaks.sh                 # optional: 0.5x animations for a snappier feel
```

Undo at any time with `./restore.sh` (latest run), `./restore.sh --list lists/deep.tsv`, or `./restore.sh -p <pkg>`.

After a reboot, fix these three things by hand:

1. **Default browser** — Chrome was the default and is now gone. Settings → Apps → Default apps →
   Browser app → pick Brave (or whatever you use).
2. **Gallery** — Photos was the only gallery app. Install e.g. Fossify Gallery from F-Droid/Aurora if you
   want a gallery.
3. **Weather** — InMobi Weather and the Moto widget are removed, so lockscreen weather shows `--`.

Then check: call someone, send an SMS, take a photo, open the keyboard, open Aurora/F-Droid.

## Script options

### `debloat.sh`

| Option | Meaning |
|---|---|
| `--apply` | Perform the removals (without it: dry run, default) |
| `--dry-run` | Show what would be removed |
| `--user N` | Android user id to modify (default `0`; see `adb shell pm list users`) |
| `--serial ID` | Pick a device when more than one is connected (or set `ANDROID_SERIAL`) |
| `--list FILE` | Use another TSV list (default `lists/heavy.tsv`; try `lists/deep.tsv`) |
| `--force` | Skip the Moto G06 model check |

`--apply` writes `logs/debloat-<timestamp>.tsv` and updates `logs/latest.tsv`.
For each package the script tries `pm uninstall -k --user N <pkg>`; if the package is protected it falls back to
`pm disable-user --user N <pkg>`. Nothing on the system partition is deleted. No root, no `pm clear`.

### `restore.sh`

```bash
./restore.sh                                   # restore everything in logs/latest.tsv
./restore.sh --log logs/debloat-20261223.tsv   # restore a specific run
./restore.sh -p com.google.android.apps.photos # restore one package
./restore.sh --list lists/heavy.tsv            # reinstall every package from a list
./restore.sh --dry-run                         # show what would be restored
```

Restoring uses `pm install-existing --user N <pkg>` then `pm enable --user N <pkg>`.

### `tweaks.sh` and `privacy.sh`

```bash
./tweaks.sh             # 0.5x animations
./tweaks.sh --revert    # 1.0x
./tweaks.sh --show      # print current values

./privacy.sh --apply    # stop Wi-Fi wakeup + background Wi-Fi/BLE scanning
./privacy.sh --revert   # stock values
./privacy.sh --show
```

## Moto G06 notes from testing

- **Multi-user quirk:** `pm list packages` (no `--user`) prints the **union of all users**, and `pm list packages -d`
  mixes disabled states from every user. The reference G06 has an unused secondary profile (`UserInfo{10:Personal}`)
  that made the phone look "not debloated" while user 0 was already clean. Always pass `--user 0` when checking:

  ```bash
  adb shell pm list packages --user 0 | wc -l
  adb shell pm list packages -d --user 0
  ```

  The scripts do this for you. To debloat a secondary profile too, pass `--user 10` (it does not require switching
  to that profile on the phone).
- **The Moto launcher survives** without the Google app. Its search widget may be gone or empty; Brave/Perplexity
  are unaffected.
- **Removing Android System Intelligence (`com.google.android.as`)** removes features like smart suggestions and
  live captions. No crashes were logged on the tested build.
- **No crashes in `logcat -b crash`** after either wave or after a cold reboot.
- This repo was built from real runs on one unit; raw logs and snapshots are in [`results/`](results) and
  [`snapshots/`](snapshots).

## Repository layout

```
debloat.sh                 main script (dry-run by default, --apply to act)
restore.sh                 undo a run / restore individual packages
tweaks.sh                  optional 0.5x animation scales
privacy.sh                 optional background scanning / Wi-Fi wakeup settings
lib/common.sh              shared adb/device helpers
lists/heavy.tsv            wave 1: 68 packages removed by default (package, group, reason)
lists/deep.tsv             wave 2: 11 idle extras removed on the reference unit
lists/optional.tsv         extra candidates NOT removed by default — read each reason first
results/debloat-log.tsv    wave 1 result log
results/debloat-wave2-log.tsv   wave 2 result log
results/user0-installed-after.txt        user 0 packages after wave 1 (201)
results/user0-installed-after-wave2.txt  user 0 packages after wave 2 (190)
snapshots/VVOB35.78-66/    pre-debloat package snapshots (all / system / third-party)
logs/                      created at runtime, git-ignored
```

## Disclaimer

Use at your own risk. Removing system packages can break features, bootloops are possible if you edit the list,
and package names change between builds. Back up your data and keep `logs/latest.tsv` so you can restore.
Nothing here grants root or modifies the system partition. Not affiliated with Motorola or Lenovo.

## License

MIT — see [LICENSE](LICENSE).
