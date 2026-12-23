# moto-g06-debloat

Tested, reversible ADB debloat for the **Motorola Moto G06 (2025, codename `lagos`, Android 15)**.
No root. No custom ROM. No wiping. Just `pm uninstall --user 0` with a per-package log and a one-command undo.

The package list in [`lists/heavy.tsv`](lists/heavy.tsv) contains **68 packages** actually removed on a real
Moto G06, leaving the phone fully usable (calls, SMS, camera, keyboard, launcher, Play Services and OTA intact).

## Tested on

| | |
|---|---|
| Device | Motorola Moto G06 (`moto g06`, `ro.product.device=lagos`) |
| Android | 15 |
| Build | `VVOB35.78-66` (security patch 2025-09-05) |
| Chipset | MediaTek Helio G81 Ultra / 4 GB RAM |
| Profile | User 0 (Owner) |
| Result | 271 → **201** packages for user 0; 68 removed; no crashes after reboot |

Package names differ by model, region, carrier and build. If your G06 is on another build, **run the dry run and
check the list first**.

## What it removes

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

Full list with package name + reason per row: [`lists/heavy.tsv`](lists/heavy.tsv).

### What is deliberately kept

- **Core Android:** SystemUI, Settings, Moto Launcher + overlays, WebView, Permission Controller, Gboard, Camera,
  Dialer, Messages, Contacts, Clock, Calendar, Calculator, Media Provider, Downloads, Network Stack, Bluetooth.
- **Google:** Play Services (`com.google.android.gms`), GSF, Play Store (`com.android.vending`), Google Play
  Services overlays.
- **Motorola:** OTA and device management (`com.motorola.ccc.*`), Moto Secure core/vault,
  Moto gestures, Face Unlock, Dolby, MediaTek and Trustonic services.
- **Protected:** `com.motorola.paks` and `com.motorola.paks.notification` reject `pm uninstall --user 0`
  (`package is protected`). `paks` is already disabled on stock; `paks.notification` is left alone.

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
./debloat.sh                # DRY RUN: shows what would be removed, changes nothing
./debloat.sh --apply        # actually remove the packages (logged)
./tweaks.sh                 # optional: 0.5x animations for a snappier feel
```

Undo at any time with `./restore.sh`.

After a reboot, fix these three things by hand:

1. **Default browser** — Chrome was the default and is now gone. Settings → Apps → Default apps →
   Browser app → pick Brave (or whatever you use).
2. **Gallery** — Photos was the only gallery app. Install e.g. Fossify Gallery from F-Droid/Aurora if you
   want a gallery.
3. **Weather** — InMobi Weather and the Moto widget are removed, so lockscreen weather shows `--`.

Then check: call someone, send an SMS, take a photo, open the keyboard, open Aurora/F-Droid/Play Store.

## Script options

### `debloat.sh`

| Option | Meaning |
|---|---|
| `--apply` | Perform the removals (without it: dry run, default) |
| `--dry-run` | Show what would be removed |
| `--user N` | Android user id to modify (default `0`; see `adb shell pm list users`) |
| `--serial ID` | Pick a device when more than one is connected (or set `ANDROID_SERIAL`) |
| `--list FILE` | Use another TSV list (e.g. `lists/optional.tsv`) |
| `--force` | Skip the Moto G06 model check |

`--apply` writes `logs/debloat-<timestamp>.tsv` and updates `logs/latest.tsv`.
For each package the script tries `pm uninstall -k --user N <pkg>`; if the package is protected it falls back to
`pm disable-user --user N <pkg>`. Nothing on the system partition is deleted. No root, no `pm clear`.

### `restore.sh`

```bash
./restore.sh                                  # restore everything in logs/latest.tsv
./restore.sh --log logs/debloat-20261223.tsv  # restore a specific run
./restore.sh -p com.google.android.apps.photos # restore one package
./restore.sh --list lists/heavy.tsv           # reinstall every package from the list
./restore.sh --dry-run                        # show what would be restored
```

Restoring uses `pm install-existing --user N <pkg>` then `pm enable --user N <pkg>`.

### `tweaks.sh`

```bash
./tweaks.sh            # 0.5x animations
./tweaks.sh --revert   # 1.0x
./tweaks.sh --show     # print current values
```

## Moto G06 notes from testing

- **Multi-user quirk:** `pm list packages` (no `--user`) prints the **union of all users**, and `pm list packages -d`
  mixes disabled states from every user. One reference G06 had an unused secondary profile (`UserInfo{10:Personal}`)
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
- **No crashes in `logcat -b crash`** after debloat + cold reboot on the tested unit.
- This repo was built from one real run; the raw log and snapshots are in [`results/`](results) and
  [`snapshots/`](snapshots).

## Repository layout

```
debloat.sh                 main script (dry-run by default, --apply to act)
restore.sh                 undo a run / restore individual packages
tweaks.sh                  optional 0.5x animation scales
lib/common.sh              shared adb/device helpers
lists/heavy.tsv            the 68 packages removed by default (package, group, reason)
lists/optional.tsv         extra candidates NOT removed by default — read each reason first
results/debloat-log.tsv    raw result log from the reference G06
results/user0-installed-after.txt   packages left on user 0 after debloat
snapshots/VVOB35.78-66/    pre-debloat package snapshots (all / system / third-party)
logs/                      created at runtime, git-ignored
```

## Disclaimer

Use at your own risk. Removing system packages can break features, bootloops are possible if you edit the list,
and package names change between builds. Back up your data and keep `logs/latest.tsv` so you can restore.
Nothing here grants root or modifies the system partition. Not affiliated with Motorola or Lenovo.

## License

MIT — see [LICENSE](LICENSE).
