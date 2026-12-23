# AUDIT — what Google and Motorola actually left on the Moto G06

> **20:30 update — the phone was factory-reset (Recovery → Wipe data).** After the 20:19 purge, removing
> `com.google.android.sdksandbox` made PackageManagerService throw `There should exactly one sdk sandbox package;
> found 0: matches=[]` in its constructor (before `pm` exists) → unfixable over ADB → factory reset. Everything is
> undone on the phone; the repo keeps the evidence, lists and logs. **Read [`AGENTS.md`](AGENTS.md) before any
> re-apply.** Pre-reset verified state: user 0 = 171, user 10 = 190.
>
> **Looking for the shareable findings document? See [`EXPOSED.md`](EXPOSED.md)** — it pulls every finding below
> (plus the final verified state) into one readable exposé. This file keeps the raw evidence, timeline and incident log.

**Date:** 2026-12-23
**Device:** Motorola Moto G06 (2025), codename `lagos`, Android 15, build `VVOB35.78-66`, MTK Helio G81 Ultra, 4 GB RAM, no root.
**Method:** `adb shell dumpsys package` (4.6 MB, 333 package blocks), `dumpsys activity processes/services`, `cmd appops get`, `settings list global/secure/system`, `dumpsys device_policy`, plus unzipping the stock APKs and scanning their dex files for tracker SDKs and endpoints.
**Scope:** active Owner (user 0) and the dormant secondary profile (user 10, "Personal"), on stock firmware before/after the wave 1–3 debloat. No live traffic capture was possible (Airplane mode on, Wi-Fi off, phone dozing when the audit ran).

> **Update 19:35 — final state: user 0 = 187 packages, user 10 = 203.** After wave 4 + GMS hardening, Brave was
> enabled for user 0 and set as the default browser role, Fossify Gallery 1.14.3 was installed on both profiles, and
> the screen auto-lock was disabled (`screen_off_timeout=2147483647`). Everything in this audit is applied and verified.
>
> **Update 19:22 — phone recovered, everything below is applied and verified.** The phone came back unlocked, booted
> clean, and wave 4 + the full GMS permission revoke were applied on both profiles (see [Incident](#incident--resolution)
> and [Section E](#e-wave-4--applied-google-cuts)). Final counts after wave 4: **user 0 = 185 packages, user 10 = 202** (187 / 203 after adding Brave + Fossify Gallery); GMS/GSF
> share UID 10144 and now retain only 7 core runtime permissions per profile; no crashes from removed packages in `logcat -b crash` since recovery (the only entries are a stock Bluetooth HCI-snoop-log bug — 50 aborts while broken, root-caused and fixed at 19:31 — see README Known issues).

---

## TL;DR — the sneaky bits

1. **Google Play Services + Google Services Framework share UID `10144` (`com.google.uid.shared`)** and hold **283 privileged/signature install permissions** — including `READ_LOGS`, `READ_PRIVILEGED_PHONE_STATE`, `READ_WIFI_CREDENTIAL`, `WRITE_SECURE_SETTINGS`, `MANAGE_USERS`, `BACKUP`, `READ_DROPBOX_DATA`, `PACKAGE_USAGE_STATS`, `CAPTURE_AUDIO_OUTPUT`, `CALL_AUDIO_INTERCEPTION`, `READ_NETWORK_USAGE_HISTORY`, `UPDATE_PRIVILEGED_AD_ID`, `MODIFY_ADSERVICES_STATE`, `READ_DEVICE_CONFIG`, `WRITE_DEVICE_CONFIG`, `SEND_SMS_NO_CONFIRMATION`, `FORCE_STOP_PACKAGES`, `CHANGE_COMPONENT_ENABLED_STATE`, `REBOOT`, `MANAGE_ROLLBACKS`.
2. On top of that it was **auto-granted the whole dangerous-permission catalogue at first boot** (`GRANTED_BY_DEFAULT`): **SMS (read/receive/send/MMS), call log (read/write, process outgoing calls, place calls), contacts (read/write), camera, microphone, photos/videos/audio, background location + fine location + body sensors + activity recognition, nearby Wi-Fi/Bluetooth/UWB, calendar**. Several of them are `SYSTEM_FIXED` and cannot be revoked at all without root. **On 2026-12-23 the revocable ones were revoked via ADB on both profiles** (25 runtime permissions per user, for both `com.google.android.gms` and `com.google.android.gsf`, using [`gms_privacy.sh`](gms_privacy.sh)); the only runtime permissions left granted are fine/coarse/background location, `READ_PHONE_STATE`, `GET_ACCOUNTS`, `ACTIVITY_RECOGNITION` and `BLUETOOTH_CONNECT`.
3. It was **running three processes totalling ~733 MB RSS** (`com.google.android.gms` 280 MB + `gms.persistent` 234 MB + `gms.ui` 219 MB) with **41 bound services**, including `ClearcutDebugDumpService`, `GcmService`, `IntegrityApiPersistentService`, `Nearby.Sharing` send/receive, `RemoteGesturesService`, `Thunderbird.EmergencyPersistentService`, `SndDetectionService`, `cast.media` providers, `FusedLocationService` and the Chimera brokers.
4. **Google shipped or left behind on this phone:** Google Home (4.16.x, bundles **Firebase Analytics/Measurement, Clearcut, Phenotype, fused location, Nearby**), **Find My Device** (Clearcut, Phenotype, location, Nearby), **Wallet** (Clearcut, Measurement, Phenotype, location — on a phone with **no NFC hardware**), **Google One** (Firebase Analytics/Measurement), **Carrier Services** (`com.google.android.carrier`, runs a `CheckinService` at boot and bundles **Clearcut ×37, Phenotype ×33, Firebase Installations, Stats**), and **Google Wallpapers** (INTERNET, WRITE_SECURE_SETTINGS, READ_DEVICE_CONFIG — kept only because it is the sole `SET_WALLPAPER` resolver installed).
5. **Already silently uninstalled on user 0** (Google/Motorola/MediaTek, codified in [`lists/sneaky.tsv`](lists/sneaky.tsv), now also stripped from user 10): Privacy Sandbox **AdServices** (`com.google.android.adservices.api`, `mainline.adservices`), **Federated Compute** (on-device model training), **On-Device Personalization** (runs Google-delivered ad/personalisation models), **Cross-Device Services / Ambient Streaming**, `com.mediatek.atmwifimeta` (Wi-Fi metrics), `com.mediatek.gbaservice` (carrier GBA tokens), **Motorola CCC Device Management / PLM / notification** (fleet telemetry stack), **Google call-log backup**, and the Moto auto-install layout. The AdServices/On-Device-Personalisation sandbox is Google's ad-tech runtime; it was already gone on user 0 but alive on user 10 until 18:52.
6. **Motorola side:**
   - **Moto Launcher bundles the Branch attribution/deep-link SDK** (`Lio/branch/*` ×91 in the dex, `legal.poweredbybranch.com`). Branch is a third-party install-attribution/analytics vendor. There is no other launcher installed, so this can't simply be uninstalled.
   - **`com.motorola.paks.notification` bundles Firebase (98 class refs, Firebase Installations) and holds INTERNET, C2DM RECEIVE, RECEIVE_BOOT_COMPLETED, WAKE_LOCK** — and is **protected** (`pm uninstall` → "package is protected", `pm disable-user` → "Cannot disable a protected package"; `pm suspend` silently refuses). It cannot be removed without root. Its companion `com.motorola.paks` is disabled on stock.
   - **`com.motorola.motosecurecore` ("Moto Secure Core")** is a 69 MB priv-app with `MANAGE_USERS`, `WRITE_SECURE_SETTINGS`, `INTERACT_ACROSS_USERS_FULL`, `QUERY_ALL_PACKAGES`, `START_TASKS_FROM_RECENTS`, `MANAGE_ACTIVITY_TASKS`, `USE_BIOMETRIC_INTERNAL`, `ACCESS_CHECKIN` and the Moto App Lock permissions. It contains `AppLockPrefAnalytics` and Moto checkin hooks. It was not running at audit time.
   - **`com.motorola.coresettingsext` (CoreSettingsExt, 38 MB)** runs as an always-on process (~88 MB RSS) and is the only Moto-specific process left after OTA was removed. It holds `WRITE_SETTINGS`, `READ_PRIVILEGED_PHONE_STATE`, `ACCESS_KEYGUARD_SECURE_STORAGE`, `MANAGE_USERS`, `com.motorola.permission.WRITE_SECURE_SETTINGS`, and exposes `ThinkShieldActivity`.
   - **`com.motorola.android.providers.settings`** (`MotorolaSettingsProviderExternalPrebuilt`) runs inside `android.uid.system` and declares `WRITE_SECURE_SETTINGS`.
   - **`com.ontim.sidebar`** is a **persistent system app** (`/system/app/SideBar/SideBar.apk`, `persistent=true`). It was uninstalled for users 0 and 10, yet kept running as a `*PERS*` process (~71 MB RSS, PID 4027) because it started at boot. `am force-stop` and `am kill` did nothing; `pm disable-user` on the already-uninstalled package set `enabled=disabled-user`, so it should not come back after a reboot.
   - **Moto SetupWizard (`com.ape.setupwizard`)** strings include `taboola`, `family-app.sandclowd.com` (Lenovo family-app portal) and `www.baidu.com` (China activation); no class refs for a live Taboola SDK were found. It is dormant after setup.
   - Moto **OTA** (`com.motorola.ccc.ota`, ~139 MB RSS) was still installed and auto-checking on user 0 until wave 3.

---

## What was removed, in order

| Wave | List | User | Result | Log |
|---|---|---|---:|---|
| 1 | `lists/heavy.tsv` (68) | 0 | 68 REMOVED (from previous session) | `results/debloat-log.tsv` |
| 2 | `lists/deep.tsv` (11) | 0 | 11 REMOVED (from previous session) | `results/debloat-wave2-log.tsv` |
| 3 | `lists/aggressive.tsv` (3: Play Store, Moto OTA, Gboard) | 0 | 3 REMOVED | `results/debloat-wave3-aggressive-u0.tsv` |
| — | HeliBoard 4.2 (`helium314.keyboard`) installed from F-Droid, selected as IME | 0 + 10 | default IME = `helium314.keyboard/.latin.LatinIME`, no INTERNET permission | — |
| 1 | `lists/heavy.tsv` (68) | 10 | 68 REMOVED | `results/debloat-user10-wave1-heavy.tsv` |
| 2 | `lists/deep.tsv` (11) | 10 | 11 REMOVED | `results/debloat-user10-wave2-deep.tsv` |
| 3 | `lists/sneaky.tsv` (13, see note) | 10 | 13 REMOVED (one, the RRO overlay, has since been restored) | `results/debloat-user10-wave3-telemetry.tsv` |
| 4 | `lists/google-audit.tsv` (5) | 0 | 5 REMOVED | `results/debloat-wave4-google-audit-u0.tsv` |
| 4 | `lists/google-audit.tsv` (5; only carrier installed) | 10 | 1 REMOVED, 4 skipped | `results/debloat-wave4-google-audit-u10.tsv` |
| — | GMS/GSF runtime permissions revoked via `gms_privacy.sh`/ADB | 0 + 10 | 25 revoked per profile (GMS + GSF) | see §E |

Verified counts at 19:00 (before the incident): **user 0 = 188 packages** (269 originally), **user 10 = 201** (292 originally; 92 removed + HeliBoard added). Default IME was HeliBoard. After recovery (19:21) the restores were visible: user 0 = 190, user 10 = 202 (`com.android.devicelockcontroller` reinstalled for both users; `com.google.android.overlay.gmsconfig.asi` reinstalled for both users; `com.android.devicelockcontroller` is installed + OEM-disabled, the safe state).

**Final verified counts after wave 4 and GMS hardening (19:22): user 0 = 185 packages, user 10 = 202.** `pm list packages -d --user 0` = `com.motorola.paks` (disabled on stock) and `com.android.devicelockcontroller` (installed, OEM-disabled). `com.ontim.sidebar` did not come back after the reboot. Default IME is still `helium314.keyboard/.latin.LatinIME`; `screen_off_timeout` was set to `2147483647` (no auto-lock) at the owner's request; Airplane mode was still on, so network/push could not be exercised live — GCM services (6) were bound after the revokes and GMS respawned cleanly.

### Keyboard swap (why it was fiddly)
`ime set` and `settings put secure default_input_method` were silently reverted to Gboard within ~2 s while Gboard stayed enabled. Only after `pm disable-user --user 0 com.google.android.inputmethod.latin` did HeliBoard stay selected (briefly falling back to Google TTS voice IME in between). Gboard was then uninstalled. If the keyboard is missing: `./restore.sh -p com.google.android.inputmethod.latin`.

---

## Incident & current status

The audit triggered two real firmware landmines, and the phone dropped off USB during recovery. Full honesty:

1. **Missing RRO idmap.** At 19:03 I test-revoked `READ_CALL_LOG` from `com.google.android.gms` (`pm revoke` returns 0; it kills the shared UID's processes). GMS's persistent process immediately tried to respawn and **zygote aborted** on every attempt:
   `JNI FatalError called: (zygote) Failed open(/data/resource-cache/product@overlay@GmsConfigOverlayASI.apk@idmap, 0): No such file or directory`.
   Cause: uninstalling the static resource overlay `com.google.android.overlay.gmsconfig.asi` for user 10 at 18:52 deleted its idmap from `/data/resource-cache`, but zygote kept referencing it. Nothing restarted in between, so it stayed dormant until GMS was killed.
   Fix: `pm install-existing --user 0/10 com.google.android.overlay.gmsconfig.asi` (done) and reboot so idmap2d regenerates the file at boot. The overlay is now installed on both users and the post-reboot crash buffer had **0** `GmsConfigOverlayASI` fatals. **Do not uninstall `/product/overlay` RRO packages on this phone.**
2. **Bootloop from Device Lock Controller.** The reboot got past zygote, but `system_server` crash-looped:
   `FATAL EXCEPTION IN SYSTEM PROCESS: Failed to create service com.android.server.devicelock.DeviceLockService ... Caused by: RuntimeException: Service with android.app.action.DEVICE_LOCK_CONTROLLER_SERVICE not found.`
   Cause: `com.android.devicelockcontroller` had been removed from user 0 in wave 1 and from user 10 at 18:52. system_server requires its service at boot. The service survived the 18:23 boot only because the package was still installed for user 10.
   Fix: during a boot window `pm install-existing --user 0 com.android.devicelockcontroller` succeeded (19:14:28). The package is back for user 0 and the boot crash cause is removed. It has been **taken out of `lists/heavy.tsv`** with a warning comment.
3. **Then the phone vanished from USB** (no ADB, no USB device in `ioreg`, only the hub/monitor/mouse) a few seconds after that command. It has not come back. Possible states: rebooting/off, hung, or in recovery. **It needs a physical check** (power button ~10 s, re-plug USB). Since the `pm install-existing` returned success, the fix is persisted in userdata and the next boot should no longer hit the DeviceLock crash. If another removed package breaks a later boot stage, the same trick applies: `adb shell pm install-existing --user 0 <pkg>` retried in a loop while system_server is briefly alive (it takes several tries).

**Resolution (19:21):** the phone came back on its own, unlocked and working. `sys.boot_completed=1`; user 0 = 190, user 10 = 202; `com.android.devicelockcontroller` = installed + OEM-disabled; `com.google.android.overlay.gmsconfig.asi` installed for both users with state `STATE_ENABLED`; zero `GmsConfigOverlayASI` fatals and zero new `logcat -b crash` entries. Wave 4 and the GMS permission revokes were then applied (19:22–19:24); GMS respawned (`gms`, `gms.persistent`, `gms.unstable`), 6 GCM services bound, Settings launched and HOME returned to Moto Launcher, and no removed-package crashes appeared (the only later crash-buffer entries are the stock Bluetooth snoop-log bug, later root-caused and fixed — see README). **Lesson for the repo: keep the two do-not-uninstall warnings; if a boot-critical package slips through, retry `pm install-existing --user 0 <pkg>` in a loop while `system_server` is alive.**

---

## A. Google Play Services & GSF (the core)

- `com.google.android.gms` v26.18.33 + `com.google.android.gsf` share **UID 10144 / `com.google.uid.shared`**. Runtime permissions live in the `SharedUser [com.google.uid.shared]` dumpsys block, not in the GMS package block.
- **283 install permissions granted** (`install permissions: granted=true`), e.g.:
  `REAL_GET_TASKS`, `READ_LOGS`, `READ_PRIVILEGED_PHONE_STATE`, `MANAGE_USERS`, `READ_WIFI_CREDENTIAL`, `WRITE_SECURE_SETTINGS`, `WRITE_GSERVICES`, `BACKUP`, `READ_DROPBOX_DATA`, `PACKAGE_USAGE_STATS`, `GET_APP_OPS_STATS`, `UPDATE_APP_OPS_STATS`, `OBSERVE_GRANT_REVOKE_PERMISSIONS`, `CAPTURE_AUDIO_OUTPUT`, `CALL_AUDIO_INTERCEPTION`, `RECORD_BACKGROUND_AUDIO` (role), `BACKGROUND_CAMERA` (role), `READ_NETWORK_USAGE_HISTORY`, `UPDATE_PRIVILEGED_AD_ID`, `MODIFY_ADSERVICES_STATE`, `READ_DEVICE_CONFIG`, `WRITE_DEVICE_CONFIG`, `LOCAL_MAC_ADDRESS`, `ACCESS_FPS_COUNTER`, `SEND_SMS_NO_CONFIRMATION`, `MODIFY_PHONE_STATE`, `FORCE_STOP_PACKAGES`, `CHANGE_COMPONENT_ENABLED_STATE`, `REBOOT`, `MANAGE_ROLLBACKS`, `PREPARE_FACTORY_RESET`, `MANAGE_FACTORY_RESET_PROTECTION`, `DUMP`, `QUERY_ALL_PACKAGES`, `START_ACTIVITIES_FROM_BACKGROUND`, `FOREGROUND_SERVICE_SYSTEM_EXEMPTED`, `CHECKIN_NOW`, `PHENOTYPE_OVERRIDE_FLAGS`, `PHENOTYPE_UPDATE_BROADCAST`, `READ_SYSTEM_GRAMMATICAL_GENDER`, `READ_PEOPLE_*`/contact-sync delegation, `GOOGLE_PAY`/`SHOW_PAYMENT_CARD_DETAILS`/`ADD_CREDIT_CARD` (the Play/Google Wallet plumbing), `com.google.android.c2dm.permission.RECEIVE`/`SEND`, `com.android.vending.*`, `com.google.android.finsky.permission.*`.
- **28-ish dangerous runtime permissions granted on user 0** with `GRANTED_BY_DEFAULT` (GMS block, first runtime section):
  `READ_SMS`, `RECEIVE_SMS`, `SEND_SMS`, `RECEIVE_MMS`, `READ_CALL_LOG`, `WRITE_CALL_LOG`, `PROCESS_OUTGOING_CALLS`, `CALL_PHONE`, `READ_PHONE_STATE`, `READ_CONTACTS`, `WRITE_CONTACTS`, `GET_ACCOUNTS`, `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `ACTIVITY_RECOGNITION`, `BODY_SENSORS`, `CAMERA`, `RECORD_AUDIO`, `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`, `READ_MEDIA_VISUAL_USER_SELECTED`, `ACCESS_MEDIA_LOCATION`, `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`, `NEARBY_WIFI_DEVICES`, `UWB_RANGING`, `POST_NOTIFICATIONS`.
  GSF's block adds `READ_PHONE_NUMBERS`, `ANSWER_PHONE_CALLS`, `READ_CALENDAR`, `WRITE_CALENDAR`, `READ_CELL_BROADCASTS`, `USE_SIP`, `ACCEPT_HANDOVER`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` etc. — many are `SYSTEM_FIXED`.
- **`appops` at 19:00:** `READ_SMS: allow`, `SEND_SMS: allow`, `READ_CALL_LOG: allow`, `READ_CONTACTS: allow` (used 31 min earlier), `WRITE_CONTACTS: allow`, `CAMERA: allow`, `RECORD_AUDIO: allow`, `GET_ACCOUNTS: allow`, `PROCESS_OUTGOING_CALLS: allow`, `READ_MEDIA_*: allow`, `ACTIVITY_RECOGNITION: allow (running)`, `BLUETOOTH_*: allow`, `NEARBY_WIFI_DEVICES: allow`. `POST_NOTIFICATION` etc. also allowed.
- **Processes at 18:55–19:00:** `com.google.android.gms` (280 MB), `gms.persistent` (234 MB), `gms.ui` (219 MB) = **733 MB RSS** on a 4 GB phone with 1.86 GB MemAvailable.
- **41 live GMS services** in `dumpsys activity services`, including `clearcut.debug.ClearcutDebugDumpService` (Google's telemetry pipeline), `gcm.GcmService` + `gcm.nts.SchedulerService` (push), `play.integrity.api.service.IntegrityApiPersistentService`, `nearby.sharing.Send/ReceiveSurfaceService`, `nearby.presence.LifeCycleService`, `remotegestures.api.RemoteGesturesService`, `personalsafety.service.SndDetectionService`, `auth.setup.devicesignals.LockScreenService`, `thunderbird.EmergencyPersistentService`, `cast.media.CastMediaRoute2ProviderService_Persistent`, `cast.devicesuggestions.SuggestionsProviderChimeraService`, `cast.media.CastRemoteDisplayProviderService_Persistent`, `location.fused.FusedLocationService`, `location.geocode.GeocodeService`, and five `chimera.*` brokers.
- **Disabled components** exist (`disabledComponents` in the GMS block; e.g. `BackupOptInActivity`, MDM `AdmSettingsActivity`), and `lastDisabledCaller: com.android.vending` (Play Store is now gone, so nothing will re-disable them).
- **Action taken:** only `pm revoke --user 0 com.google.android.gms android.permission.READ_CALL_LOG` (rc=0). `cmd appops get com.google.android.gms READ_CALL_LOG` showed `Uid mode: READ_CALL_LOG: ignore`. The remaining revocable ones were **not** revoked (GMS can be re-granted by role/update and some feeds rely on it; see recommendations).
- **Not removable:** WhatsApp, Snapchat, Reddit, TikTok etc. depend on GMS for push (GCM/FCM) and fused location. Removing GMS/GSF breaks them.

## B. Remaining Google packages & what their APKs carry

| Package | Version | What it is | Telemetry / SDK refs found in its dex | Runtime state at audit | Verdict |
|---|---|---|---|---|---|
| `com.google.android.apps.adm` | 3.1.572-4 | Find My Device | Clearcut ×18, Phenotype ×17, GMS location ×30, Nearby ×48, Firebase Installations | installed, stopped, `virtual=true`; INTERNET, USE_CREDENTIALS, MANAGE_ACCOUNTS | **Removed** (wave 4, 2026-12-23) |
| `com.google.android.apps.chromecast.app` | 4.16.53.1 | Google Home | Firebase Analytics ×4, Firebase Installations, Clearcut ×26, Measurement ×59, Phenotype ×30, GMS location ×47, Nearby ×36 | installed, stopped; INTERNET, CHANGE_WIFI_STATE, ACCESS_WIFI_STATE, QUERY_ALL_PACKAGES, MANAGE_ACCOUNTS | **Removed** (wave 4, 2026-12-23) — only needed for Chromecast/Nest setup |
| `com.google.android.apps.subscriptions.red` | 1.308.907040899 | Google One | Firebase Analytics ×3, Installations, Measurement ×8 | installed, stopped; INTERNET, MANAGE_ACCOUNTS | **Removed** (wave 4, 2026-12-23) |
| `com.google.android.apps.walletnfcrel` | 26.18.910990572 | Google Wallet | Clearcut ×23, Measurement ×50, Phenotype ×21, GMS location ×39, Firebase Analytics ×3 | installed, **not stopped**; device SKU is `nonfc_dsds` and `pm list features` has **no NFC** | **Removed** (wave 4, 2026-12-23) — dead weight |
| `com.google.android.carrier` | 48.1.659794582 (`/product/priv-app/CarrierSettings`) | Google Carrier Services | Clearcut ×37, Phenotype ×33, Firebase Installations ×5, GMS stats ×2, plus `com/google/android/carrier/MetricsLogger` and Checkin | **`CheckinService` running at boot**; INTERNET | **Removed** (wave 4, 2026-12-23) — breaks only RCS in Google Messages; SMS/MMS unaffected |
| `com.google.android.apps.wallpaper` | 14-12642790 | Google Wallpapers / Wallpaper & style | GCM refs only | installed, enabled, INTERNET, WRITE_SECURE_SETTINGS, READ_DEVICE_CONFIG | **Keep** — the only `SET_WALLPAPER` resolver (`com.android.customization.picker.CustomizationPickerActivity`); removing it leaves no way to change wallpaper |
| `com.google.android.tts` | — | Google TTS | INTERNET, RECORD_AUDIO, QUERY_ALL_PACKAGES | installed; `voice_recognition_service` points to it | **Keep** — read-aloud / accessibility / voice typing |
| `com.google.android.setupwizard` | 235.696410383 | Google Setup Wizard | — | installed, not stopped; holds ACCESS_FINE/BACKGROUND_LOCATION, CAMERA, READ_CONTACTS, CALL_PHONE grants | **Keep (dormant)** — needed for account setup / post-reset flows; not running as a process |
| `com.google.android.ext.services` | Apex module | ExtServices (autofill/notification assistant) | — | running ~83 MB; INTERNET, ACCESS_COARSE_LOCATION, QUERY_ALL_PACKAGES | **Keep** — system mainline module |
| `com.google.android.configupdater` | — | Config Updater | — | installed | **Keep** — updates network/captive-portal configs |
| `com.google.android.sdksandbox` | — | SDK Runtime (Privacy Sandbox) | — | installed | **Keep** unless you want to experiment; mainline module, ad-SDK hosting |
| `com.google.android.appsearch.apk` | — | AppSearch on-device index | — | installed | **Keep** — launcher/settings search |
| `com.google.android.cellbroadcastreceiver` / `cellbroadcastservice` | — | Emergency alerts | — | installed | **Keep** |
| `com.google.android.dialer` / `apps.messaging` / `contacts` / `deskclock` / `documentsui` | — | Phone, Messages, Contacts, Clock, Files | Messages runs `:rcs` JibeService + SystemBindingService (~100 MB RSS) | installed | **Keep** — core apps. Disable "RCS chats" in Messages to drop the `:rcs` process (Google Jibe routes RCS via Google) |
| `com.google.android.captiveportallogin` / `networkstack*` / `wifi.*` / `uwb.resources` / `connectivity.resources` | — | Connectivity modules/overlays | — | installed | **Keep** |
| `com.google.android.permissioncontroller` | — | Permission controller (role holder) | — | running ~160 MB | **Keep** — role holder |
| `com.google.android.providers.media.module` | — | Media provider | — | running ~98 MB | **Keep** |
| `com.google.mainline.telemetry` | — | Mainline telemetry module marker | — | installed | **Keep** — 16 KB module bookkeeping, not a user app |
| `com.google.android.gms` / `gsf` | 26.18.33 | Play Services / GSF | see section A | 3 processes, ~733 MB | **Keep** (required) — harden permissions instead |

**Already uninstalled by the OEM on user 0, then removed from user 10** (the real "sneaky" Google/MediaTek/Moto stack, in addition to adware in wave 1):

| Package | What it really is |
|---|---|
| `com.google.android.adservices.api`, `com.google.mainline.adservices` | Privacy Sandbox/Ad Services: Topics, Attribution Reporting, Protected Audience, ad measurement daemon. No user-facing app. |
| `com.google.android.federatedcompute` | Federated Compute: scheduler for Google-delivered on-device model training jobs. |
| `com.google.android.ondevicepersonalization.services` | On-Device Personalization: executes Google-provided personalisation/ad models inside other apps. |
| `com.google.android.overlay.gmsconfig.asi` | GMS config overlay for Android System Intelligence. **Restored — RRO overlay, unsafe to uninstall (see incident).** |
| `com.google.ambient.streaming` | Cross-Device Services / Phone Hub app streaming. Privileged closed-source Google app. |
| `com.mediatek.atmwifimeta` | MediaTek Wi-Fi metrics telemetry. |
| `com.mediatek.gbaservice` | MediaTek Generic Bootstrapping Architecture (SIM/carrier token) service. |
| `com.motorola.ccc.devicemanagement`, `com.motorola.ccc.mainplm`, `com.motorola.ccc.notification` | Motorola CCC device-management / product-lifecycle / push stack — fleet telemetry backend. |
| `com.android.calllogbackup` | Google call-log backup transport. |
| `android.autoinstalls.config.motorola.layout` | Preloads partner/demo apps on setup. |

Other Google things removed in waves 1–3 that were telemetry-heavy: **Google app/Search/Assistant** (`googlequicksearchbox`), **Android System Intelligence** (`com.google.android.as` + `.oss`), **Location History**, **GMS Supervision**, **Personal Safety**, **Digital Wellbeing**, **Device Health Services**, **Google Feedback**, **Partner Setup**, **One-time initializer**, **Carrier Wi-Fi**, **Play Store**, **Gboard**; plus full apps: Gmail, Drive, Maps, Photos, YouTube (+Music/TV), Meet, Gemini, Files by Google, Android Auto, Chrome.

## C. Motorola / ODM (Ape × Ontim × Dolby × MediaTek × Trustonic)

Remaining Moto-family packages on user 0 at audit time (besides overlays/launcher config):

| Package | Ver / path | Notable permissions | Running? | Notes |
|---|---|---|---|---|
| `com.motorola.launcher3` | `/system_ext/priv-app/MotoLauncher` | default HOME | ~193 MB | **Bundles Branch SDK (`Lio/branch` ×91, `legal.poweredbybranch.com`)**; also `checkin` strings (18). Only launcher installed → keep. |
| `com.motorola.coresettingsext` | 38 MB `/system_ext/priv-app/CoreSettingsExt` | WRITE_SETTINGS, READ_PRIVILEGED_PHONE_STATE, ACCESS_KEYGUARD_SECURE_STORAGE, MANAGE_USERS, `com.motorola.permission.WRITE_SECURE_SETTINGS`; exposes `ThinkShieldActivity` | **Yes, ~88 MB** | Only Moto-specific process left after OTA removal. Backs Moto settings features; removing risks breaking Settings sections. Keep, flag for a future test. |
| `com.motorola.android.providers.settings` | 193 KB `/system/priv-app/MotorolaSettingsProviderExternalPrebuilt` | shares `android.uid.system`; WRITE_SECURE_SETTINGS | inside system_server | Moto settings provider; keep. |
| `com.motorola.motosecurecore` | 69 MB `/system_ext/priv-app/MotoSecureCore` | MANAGE_USERS, WRITE_SECURE_SETTINGS, INTERACT_ACROSS_USERS_FULL, QUERY_ALL_PACKAGES, START_TASKS_FROM_RECENTS, MANAGE_ACTIVITY_TASKS, USE_BIOMETRIC_INTERNAL, `ACCESS_CHECKIN`, Moto App Lock perms | No | Moto Secure backend (App Lock pref analytics). Candidate cut, but untested — could break Moto Secure tiles / App Lock. |
| `com.motorola.paks` | protected | — | No | Disabled on stock; cannot uninstall/disable. |
| `com.motorola.paks.notification` | 00.00.385, 942 KB `/system_ext/priv-app/PaksNotification` | INTERNET, C2DM RECEIVE, RECEIVE_BOOT_COMPLETED, WAKE_LOCK, POST_NOTIFICATIONS (not granted), custom `PUSH_NOTIFICATION` signature perm | No | **Bundles Firebase (98 refs, Firebase Installations ×17)**. Protected: uninstall/disable/suspend all refused (`package is protected` / `Cannot disable a protected package`). Only root removes it. |
| `com.motorola.ccc.ota` | removed (user 0) | — | No | Was ~139 MB, auto-update checks. Restore temporarily for security patches. |
| `com.ape.setupwizard` | 15, `/system/priv-app/MotoSetupWizard` | READ_PRIVILEGED_PHONE_STATE, MODIFY_PHONE_STATE, WRITE_SECURE_SETTINGS, CHANGE_WIFI_STATE, INTERNET | No | Dormant post-setup. Strings: `taboola`, `help.motorola.com`, `family-app.sandclowd.com`, `www.baidu.com`. |
| `com.ape.faceunlock` | 1.0.0, 44 MB priv-app | CAMERA (runtime), INTERACT_ACROSS_USERS_FULL, WRITE_SECURE_SETTINGS | **Yes, ~73 MB** | Face Unlock service. Remove/disable only if you don't use face unlock. |
| `com.ape.performances` | V2.0 priv-app | WRITE_SETTINGS, WRITE_SECURE_SETTINGS | No | Performance helper. |
| `com.ape.soundrecorder` | 15.20.18 | CAPTURE_AUDIO_OUTPUT (INSTALL), POST_NOTIFICATIONS | stopped | Sound Recorder. |
| `com.ontim.gesture`, `com.ontim.coresettingsext`, `com.ontim.dolby.dolbyui.ui`, `com.ontim.wcndefaultswitch` | ODM apps | — | No | Moto gestures / ODM settings / Dolby UI. Keep. |
| `com.dolby.daxservice` | `/system_ext/priv-app/daxService` | INTERACT_ACROSS_USERS(_FULL), MANAGE_USERS, WRITE_SECURE_SETTINGS | **Yes, persistent ~74 MB** | Audio; keep. |
| `com.trustonic.teeservice`, `com.mediatek.*`, `com.mediatek.ims`, `com.mediatek.location.lppe.main`, `com.mediatek.duraspeed` | platform | — | IMS ~83 MB | Telephony/DRM; keep. `com.mediatek.duraspeed` is an MTK performance daemon (optional). |
| `com.ontim.sidebar` | `/system/app/SideBar/SideBar.apk` | persistent app | **Yes (zombie, 71 MB)** after uninstall for both users | `pm disable-user` on the uninstalled package now reports `disabled-user`; should be gone after reboot. |

**Other Moto/MTK leftovers already gone on user 0:** InMobi Weather/Installer, Taboola Ody, Aura/MotoApps, DT Ignite, Meta App Manager/Installer/Services, MotoCare, Device Help, Moto Game Mode, Security Hub, Moto Signature, Moto Account, Moto Installer, ThinkShield enterprise services, both CIT apps, Time/Weather widget, FM Radio, Lenovo Service Framework, modem stats, Moto Wi-Fi metrics, Moto Chrome homepage override, partner bookmarks.

## D. Settings / appops audit (verified values at 19:00)

- Global (privacy-relevant): as first read, `wifi_wakeup_enabled=0`, `wifi_scan_always_enabled=0`, `ble_scan_always_enabled=0` were already 0; **`auto_wifi=1`** ("Turn on Wi-Fi automatically") and **`upload_apk_enable=1`** (Play Protect "upload unknown APKs to Google") were still stock. `privacy.sh --apply` was extended and re-run at 19:25, so all five keys now read `0` (verified). Still stock/untouched: `package_verifier_user_consent=1`, `network_scoring_ui_enabled=1`, `private_dns_default_mode=opportunistic`, `obtain_paired_device_location=1`, `ota_disable_automatic_update=1` (already set), `hotword_detection_enabled=0`, `default_restrict_background_data=0`, `network_recommendations_enabled=1` (GMS resets it).
- Secure: `backup_enabled=0`, `backup_transport=com.google.android.gms/.backup.BackupTransportService`, `aware_enabled=0`, `aware_lock_enabled=0`, `google_1/2/4_block_enabled=0` (Moto "Google" toggles in Settings), `location_mode=3`, `assistant=` empty, `voice_recognition_service=com.google.android.tts/...GoogleTTSRecognitionService`, `network_recommendations_enabled` is GMS-owned and resets to 1 when written. Enabled notification listener: Moto Launcher only. `enabled_input_methods` still contains a stale Gboard entry (harmless; HeliBoard is active).
- `dumpsys device_policy`: 26 packages listed as "subject to suspension" (Amazon, Google One, Wallet, Google Home, Find My Device, Reddit, Snapchat, TikTok, Aurora, F-Droid, Shizuku, soundrecorder, etc.) — an OEM/Play "inactive app" list, not a security block. Not changed.
- Roles: SMS = `com.google.android.apps.messaging`, Dialer = `com.google.android.dialer`, **Browser = none**, Home = `com.motorola.launcher3`. Set Brave as default browser in Settings → Apps → Default apps.
- Network state during audit: Airplane mode ON, Wi-Fi off, no default network (`/proc/net/tcp*` empty) — no live traffic capture was possible/attempted. For a future traffic audit without root: PCAPdroid (VPN-based, no root), RethinkDNS, or a Private DNS DoT resolver; keep an eye on `*.google.com`, `*.gstatic.com`, `*.googleapis.com`, `*.branch.io`, `*.firebaseio.com`, `*.app-measurement.com`, `*.doubleclick.net`.

## E. Wave 4 — applied Google cuts

`lists/google-audit.tsv` (applied 2026-12-23 19:22 with `./debloat.sh --list lists/google-audit.tsv --apply`, user 0 and user 10):

| Package | Save | Risk / restore | Result |
|---|---|---|---|
| `com.google.android.apps.adm` (Find My Device) | telemetry + account/credential permissions | You lose remote locate/lock/erase. `./restore.sh -p com.google.android.apps.adm` | REMOVED (user 0) |
| `com.google.android.apps.chromecast.app` (Google Home) | ~58 MB apk + Firebase/Clearcut/location | No Chromecast/Nest setup. | REMOVED (user 0) |
| `com.google.android.apps.subscriptions.red` (Google One) | Firebase Analytics | No Google One UI (backup still controlled by GMS). | REMOVED (user 0) |
| `com.google.android.apps.walletnfcrel` (Wallet) | Clearcut/Measurement/location | No loss on this SKU (no NFC). | REMOVED (user 0) |
| `com.google.android.carrier` (Carrier Services) | CheckinService at boot + Clearcut/Phenotype | RCS in Google Messages stops working (SMS/MMS remains). Restore with `./restore.sh -p com.google.android.carrier` if needed. | REMOVED (user 0 + user 10) |

For user 10 the first four were not installed; only Carrier Services was removed. Logs: `results/debloat-wave4-google-audit-u0.tsv` (5 removed, 0 failed) and `results/debloat-wave4-google-audit-u10.tsv` (1 removed, 4 skipped).

Other remaining candidates, deliberately **not** removed:
- `com.motorola.motosecurecore`, `com.motorola.coresettingsext`, `com.ape.performances`: privileged Moto packages. Could be removed/disabled for less Moto code, but they may be bound by Settings/Moto Secure; test one at a time after a backup and watch `logcat -b crash`.
- `com.android.settings.intelligence` (~169 MB running): Settings suggestions provider; removing may degrade Settings search/suggestions.
- `com.google.android.apps.wallpaper`, `com.google.android.tts`: kept for function (wallpaper picker / read-aloud + voice input).
- `com.google.android.setupwizard`, `com.ape.setupwizard`: dormant, kept so post-reset/account flows still work.

### GMS permission hardening — done, reversible

Applied 2026-12-23 ~19:24 for **users 0 and 10**, to **both** `com.google.android.gms` and `com.google.android.gsf` (shared UID 10144), via `pm revoke --user N` (wrapped in [`gms_privacy.sh`](gms_privacy.sh) for reproducibility). Revoked (23 effective + 2 health perms that were already denied → 25 `granted=false` in dumpsys): `READ_SMS`, `RECEIVE_SMS`, `SEND_SMS`, `RECEIVE_MMS`, `READ_CALL_LOG`, `WRITE_CALL_LOG`, `PROCESS_OUTGOING_CALLS`, `CALL_PHONE`, `READ_CONTACTS`, `WRITE_CONTACTS`, `CAMERA`, `RECORD_AUDIO`, `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`, `READ_MEDIA_VISUAL_USER_SELECTED`, `ACCESS_MEDIA_LOCATION`, `NEARBY_WIFI_DEVICES`, `BODY_SENSORS`, `UWB_RANGING`, `BLUETOOTH_SCAN`, `BLUETOOTH_ADVERTISE`, `POST_NOTIFICATIONS` (+ `READ_CALENDAR`, `WRITE_CALENDAR`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` attempted; absent/not declared in the runtime section).
Left granted on purpose (7): `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`, `READ_PHONE_STATE`, `GET_ACCOUNTS`, `ACTIVITY_RECOGNITION`, `BLUETOOTH_CONNECT` — GMS push/accounts/fused location need them and they are `SYSTEM_FIXED` on this build. (Health Connect perms `READ_HEART_RATE`/`READ_HEALTH_DATA_IN_BACKGROUND` were already denied.)

Verification after revokes: `cmd appops get com.google.android.gms` shows `ignore` for READ_SMS/RECEIVE_SMS/SEND_SMS/CAMERA/RECORD_AUDIO/POST_NOTIFICATION; GMS respawned (`gms` 349 MB, `gms.persistent` 317 MB, `gms.unstable` 201 MB RSS), 6 GCM services bound, `am start` of Settings worked and HOME returned to Moto Launcher, no removed-package crashes since 19:20 (only the separate stock Bluetooth snoop-log aborts, later fixed). **Trade-offs:** Google's SMS OTP autofill (SMS Retriever) stops working for apps that use it (codes still arrive as SMS); Google account contact sync/preferences that rely on GMS contacts/media perms may degrade; `pm revoke` kills GMS processes at that moment (they respawn). Undo per user: `./gms_privacy.sh --user N --revert` (or `pm grant` the specific permission).

Also set at the owner's request: `settings put system screen_off_timeout 2147483647` (screen no longer auto-locks; revert with e.g. `settings put system screen_off_timeout 60000` or Settings → Display → Screen timeout). Airplane mode was still on during verification, so live push/network behaviour was not exercised.

## F. Reproduce the audit

```bash
adb shell dumpsys package                                > dumpsys-package.txt   # find 'SharedUser [com.google.uid.shared]'
adb shell dumpsys activity services                      > dumpsys-services.txt
adb shell dumpsys activity processes | grep -E 'ProcessRecord|\*PERS\*'
adb shell 'cmd appops get com.google.android.gms'        | grep -E 'allow|foreground|ignore'
adb shell 'settings list global; settings list secure; settings list system'
adb shell 'pm list packages -u --user 0'                 # includes pre-uninstalled system/OEM packages
adb shell 'dumpsys device_policy'                        | sed -n '/Packages subject to suspension/,+30p'
# APK SDK scan used in this audit:
adb shell pm path <pkg>   # then: adb pull <apk>; unzip -p <apk> 'classes*.dex' | strings -a | grep -E 'Lio/branch|Lcom/google/android/gms/(clearcut|measurement|phenotype)|Lcom/google/firebase|Lcom/amplitude|Lcom/appsflyer|Lcom/taboola|dsp\.branch\.io'
```

`curl` / `websearch` used only for AOSP `Settings` key semantics (`auto_wifi`, `upload_apk_enable`, Wi-Fi wakeup), not for package lists.

## G. Post-recovery verification (done) & remaining manual checks

Done after the phone came back (19:21–19:24):
1. Boot verified: `sys.boot_completed=1`, user 0 = 190 → **185**, user 10 = 202; `com.android.devicelockcontroller` = installed + OEM-disabled; `com.google.android.overlay.gmsconfig.asi` installed for both users (`STATE_ENABLED`); zero `GmsConfigOverlayASI` fatals; `com.ontim.sidebar` no longer running after reboot.
2. `pm install-existing --user 10 com.android.devicelockcontroller` restored for profile parity.
3. Wave 4 (`lists/google-audit.tsv`) applied: 5 removed on user 0, Carrier Services removed on user 10.
4. GMS/GSF revokes applied and verified on both profiles (see §E); GMS respawned, Settings launched, HOME resumed; no removed-package crashes since 19:20 (only the stock Bluetooth snoop-log bug, 19:25–19:30, 50 aborts when BT was switched on; fixed at 19:31 — see below).
5. Screen auto-lock disabled (`screen_off_timeout=2147483647`).
6. `privacy.sh --apply` re-run with the two new keys: `auto_wifi=0`, `upload_apk_enable=0` (all five privacy keys now 0; `network_recommendations_enabled` still resets to 1).
7. Brave enabled on user 0 + default BROWSER role; Fossify Gallery 1.14.3 installed on both profiles; final counts 187 / 203.
8. Bluetooth fixed: Developer options → Enable Bluetooth HCI snoop log set from "Enabled filtered" to **Disabled** (19:31); Bluetooth re-enabled and verified `state: ON` with no further snoop aborts.

**Stock Bluetooth bug observed (19:25–19:30) and fixed (19:31).** With Bluetooth switched on, `com.android.bluetooth` aborted 50 times in a loop:
`snoop_logger.cc:585 OpenNextSnoopLogFile: Unable to open snoop log at "/data/misc/bluetooth/logs/btsnoop_hci.log.filtered", error: "Permission denied"`.
Root cause: Developer options → "Enable Bluetooth HCI snoop log" was set to **"Enabled filtered"** on this unit (confirmed via `uiautomator dump`); the ROM's Bluetooth user cannot create/write the filtered snoop file, and the stack calls `log::fatal` on that failure, dropping the adapter to OFF. Nothing in the debloat touches `/data/misc/bluetooth`.
Fix (no root): opened Developer options via `am start -a android.settings.APPLICATION_DEVELOPMENT_SETTINGS`, scrolled to "Enable Bluetooth HCI snoop log" (showed "Enabled filtered"), tapped it, chose **Disabled** (the Settings app, running as system, can write `persist.bluetooth.btsnooplogmode`; `setprop` from an adb shell is denied by SELinux — verified rc=1). Then `svc bluetooth enable`: adapter reached and held `state: ON`, process stayed alive, no snoop aborts after 19:30:29 (peak count 50, of which 8 were from the diagnostic enable attempts at 19:30). Bluetooth was left ON. Total crash-buffer entries since 19:29: only the 4 pre-fix diagnostic Bluetooth aborts at 19:30:27/29. Remaining note: the same snoop-log crash will return if the developer option is ever set back to filtered/full.

Still needs the owner (manual/UI):
- In normal use with network on: confirm HeliBoard types, calls, SMS/MMS, camera, Aurora/F-Droid, Brave, Fossify Gallery, and WhatsApp/Snapchat push. If push fails after the GMS revokes, `./gms_privacy.sh --user 0 --revert` (and `--user 10`).
- Manual GMS toggles that ADB can't flip: Usage & diagnostics → off; Ads → Delete advertising ID; Network preferences → "Turn on Wi-Fi automatically" off; Settings → System → Backup → confirm not backing up to Google; Messages → RCS chats → off; Private DNS if wanted. Weather still shows `--` (InMobi Weather removed).
- Optional later: test removing `com.motorola.motosecurecore` / `com.motorola.coresettingsext` one at a time; live traffic audit with PCAPdroid/RethinkDNS.
- Root path (deferred): exploit is Linux-only + wipes the phone and needs the exact `VVOB35.78-66` `init_boot.img`; not attempted.
