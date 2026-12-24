# EXPOSED - what Google and Motorola had running on the Moto G06

**A no-root forensic audit of the Motorola Moto G06 (2025, `lagos`, Android 15, build `VVOB35.78-66`).**
*Status note (2026-12-23 20:30): the phone was factory-reset after the final purge removed the boot-critical
`com.google.android.sdksandbox`; it is stock Android 15 again. See [`AGENTS.md`](AGENTS.md) for the do-not-remove list.*
Everything here was read straight off the phone with ADB (`dumpsys package`, `dumpsys activity`,
`cmd appops`, `settings list …`, `dumpsys device_policy`) or extracted by unzipping the stock APKs and scanning
their dex files. No root, no guesswork, no "random debloat list". Commands to reproduce are at the bottom.

> The short version: out of the box, the "empty" phone has a second operating system inside it (Google Play
> Services + GSF, one shared UID, 283 privileged permissions, every dangerous permission auto-granted), a pile of
> preinstalled Google apps that each ship with Clearcut / Firebase Analytics / Phenotype / location SDKs, an
> ad-tech runtime (Privacy Sandbox: AdServices, On-Device Personalization, Federated Compute) that the vendor had
> *already silently switched off* for user 0, a Moto Launcher wired to the Branch attribution SDK, a protected
> Motorola notification package carrying Firebase that **cannot be disabled at all**, and a persistent ODM sidebar
> that keeps running after uninstall. All of it is listed, with evidence, below.

---

## 1. Google Play Services & GSF - the OS inside the phone

`com.google.android.gms` (v26.18.33) and `com.google.android.gsf` share **UID 10144 (`com.google.uid.shared`)**.
Dangerous permissions live in the `SharedUser [com.google.uid.shared]` block of `dumpsys package` - not in the GMS
package block, which is why most people never see them.

### 1.1 It has been granted 283 install permissions

283 lines of `granted=true` in the shared UID's `install permissions`. These are signature/privileged permissions
that normal apps cannot even request. A sample of the nastiest:

| Permission | What it lets Play Services do |
|---|---|
| `READ_LOGS` | Read the system log buffers (other apps' crash/verbose output) |
| `READ_PRIVILEGED_PHONE_STATE` | Phone/network state that normal apps are forbidden from reading |
| `READ_WIFI_CREDENTIAL` | Read saved Wi-Fi credentials (SSIDs/passwords) |
| `WRITE_SECURE_SETTINGS` / `WRITE_GSERVICES` / `WRITE_DEVICE_CONFIG` | Change core Android and GMS settings |
| `MANAGE_USERS` / `INTERACT_ACROSS_USERS` | Act across Android users and profiles |
| `BACKUP` / `READ_DROPBOX_DATA` | System backup diagnostics and backup control |
| `PACKAGE_USAGE_STATS` / `GET_APP_OPS_STATS` / `UPDATE_APP_OPS_STATS` / `OBSERVE_GRANT_REVOKE_PERMISSIONS` | Know which apps you use, and watch permission grants |
| `CAPTURE_AUDIO_OUTPUT` / `CALL_AUDIO_INTERCEPTION` | Capture audio output / call audio (held at the permission level) |
| `READ_NETWORK_USAGE_HISTORY` | Per-app network usage history |
| `UPDATE_PRIVILEGED_AD_ID` / `MODIFY_ADSERVICES_STATE` | Rewrite the advertising ID, toggle Ad Services |
| `SEND_SMS_NO_CONFIRMATION` | Send SMS without the usual confirmation step |
| `FORCE_STOP_PACKAGES` / `CHANGE_COMPONENT_ENABLED_STATE` / `KILL_BACKGROUND_PROCESSES` | Stop apps, enable/disable components |
| `REBOOT` / `PREPARE_FACTORY_RESET` / `MANAGE_FACTORY_RESET_PROTECTION` / `MANAGE_ROLLBACKS` | Reboot, factory-reset and rollback plumbing |
| `DUMP` | Dump system services |
| `QUERY_ALL_PACKAGES` | See every installed app |
| `START_ACTIVITIES_FROM_BACKGROUND` / `START_TASKS_FROM_RECENTS` / `FOREGROUND_SERVICE_SYSTEM_EXEMPTED` | Start UI/services from the background |
| `CHECKIN_NOW` / `PHENOTYPE_OVERRIDE_FLAGS` / `PHENOTYPE_UPDATE_BROADCAST` | Google's Checkin and Phenotype remote-config/experiment systems |
| `com.google.android.c2dm.permission.RECEIVE` / `SEND` | Push (C2DM/FCM) send and receive |
| `com.android.vending.*` / `com.google.android.finsky.permission.*` / `com.google.android.gms.permission.GOOGLE_PAY` / `ADD_CREDIT_CARD` / `SHOW_PAYMENT_CARD_DETAILS` | The entire Play Store / billing / Google Pay permission set is still baked in, even with Play Store removed |
| `LOCAL_MAC_ADDRESS` | Read the real Wi-Fi MAC address |
| `READ_SYSTEM_GRAMMATICAL_GENDER` / `com.google.android.gms.people.permission.contactssync.*` | Reading system-level personal metadata and contact sync |

(Full list is in `dumpsys package` under `SharedUser [com.google.uid.shared]` → `install permissions`; 283 entries.)

### 1.2 Dangerous runtime permissions - granted at first boot

First runtime-permissions section for user 0 on the stock phone (all `GRANTED_BY_DEFAULT` unless noted):

| Runtime permission | AppOps at audit | Why it matters |
|---|---|---|
| `READ_SMS`, `RECEIVE_SMS`, `SEND_SMS`, `RECEIVE_MMS` | `allow` | Read every SMS (bank/2FA codes, private messages); receive/send silently |
| `READ_CALL_LOG`, `WRITE_CALL_LOG`, `PROCESS_OUTGOING_CALLS`, `CALL_PHONE` | `allow` | Read/modify call history, observe outgoing calls, place calls |
| `READ_CONTACTS`, `WRITE_CONTACTS` | `allow` (last used 31 min before audit) | Read/rewrite your entire address book |
| `CAMERA` | `allow` | Camera access |
| `RECORD_AUDIO` | `allow` (+ `GRANTED_BY_ROLE`) | Microphone access |
| `READ_MEDIA_IMAGES`, `READ_MEDIA_VIDEO`, `READ_MEDIA_AUDIO`, `READ_MEDIA_VISUAL_USER_SELECTED`, `ACCESS_MEDIA_LOCATION` | `allow` | Every photo, video, audio file + EXIF location |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION` | - (`SYSTEM_FIXED`) | Location, including in the background; cannot be revoked |
| `ACTIVITY_RECOGNITION` | `allow`, running | Step/activity tracking; `SYSTEM_FIXED` |
| `BODY_SENSORS` | - | Health/body sensor data |
| `BLUETOOTH_SCAN`, `BLUETOOTH_CONNECT`, `BLUETOOTH_ADVERTISE`, `NEARBY_WIFI_DEVICES`, `UWB_RANGING` | `allow` | Scan nearby Bluetooth and Wi-Fi, advertise, UWB ranging |
| `POST_NOTIFICATIONS` | `allow` | Post notifications as Play Services |
| `GET_ACCOUNTS` | `allow` | See every Google account on the device |
| `READ_PHONE_STATE`, `READ_PHONE_NUMBERS`, `ANSWER_PHONE_CALLS`, `READ_CALENDAR`, `WRITE_CALENDAR`, `USE_SIP`, `ACCEPT_HANDOVER`, `READ_CELL_BROADCASTS`, `READ_EXTERNAL_STORAGE`, `WRITE_EXTERNAL_STORAGE` | - | GSF's additional defaults (many `SYSTEM_FIXED`) |

**Status now (2026-12-23 19:24):** 23 of these were revoked on both `gms` and `gsf`, for users 0 and 10.
The seven left granted are `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `ACCESS_BACKGROUND_LOCATION`,
`READ_PHONE_STATE`, `GET_ACCOUNTS`, `ACTIVITY_RECOGNITION`, `BLUETOOTH_CONNECT`. AppOps now reads `ignore` for
READ_SMS, RECEIVE_SMS, SEND_SMS, CAMERA, READ_CONTACTS, READ_CALL_LOG, POST_NOTIFICATION, NEARBY_WIFI_DEVICES,
BLUETOOTH_SCAN. (See [`gms_privacy.sh`](gms_privacy.sh).)

### 1.3 It was running 3 processes and 41 services

On the reference unit (before wave 4), at 18:55-19:00: `gms` **280 MB** + `gms.persistent` **234 MB** +
`gms.ui` **219 MB** = **~733 MB RSS** on a 4 GB phone (with `MemAvailable` 1.86 GB). After the 2026-12-23 reboot
it was 4 processes (`gms.unstable` 198 MB joined; total >1 GB before settling). Even after the cuts it is
~640 MB across `gms` (342 MB) + `gms.persistent` (294 MB).

The 41 live services in `dumpsys activity services` at audit time:

- Telemetry / experiments: `clearcut.debug.ClearcutDebugDumpService` (Google's Clearcut telemetry pipeline),
  `chimera.*` brokers (PersistentApiService, PersistentBoundBrokerService, PersistentInternalBoundBrokerService,
  PersistentDirectBootAwareApiService, GmsApiService, GmsIntentOperationService)
- Push: `gcm.GcmService`, `gcm.nts.SchedulerService`
- Integrity/attestation: `play.integrity.api.service.IntegrityApiPersistentService`
- Nearby / sharing: `nearby.sharing.SendSurfaceService`, `nearby.sharing.ReceiveSurfaceService`,
  `nearby.presence.LifeCycleService`, `cast.devicesuggestions.SuggestionsProviderChimeraService`
- Cast: `cast.media.CastMediaRoute2ProviderService_Persistent`, `cast.media.CastRemoteDisplayProviderService_Persistent`
- Sensors / gestures: `remotegestures.api.RemoteGesturesService`, `personalsafety.service.SndDetectionService`,
  `auth.setup.devicesignals.LockScreenService`
- Location: `location.fused.FusedLocationService`, `location.geocode.GeocodeService`
- Emergency: `thunderbird.EmergencyPersistentService`, plus other safety services

GMS's package block also carries a `disabledComponents` list (e.g. `BackupOptInActivity`, MDM
`AdmSettingsActivity`) and `lastDisabledCaller: com.android.vending` - i.e. Play Store was quietly switching
Play Services features off. With Play Store removed, nothing updates or reconfigures that any more.

---

## 2. Google apps that were still installed (and what their APKs carry)

Extracted from the installed APK's dex, counting references to each SDK's classes:

| Package | Version | Telemetry / SDK refs in its dex | Permissions / behaviour | Status after audit |
|---|---|---|---|---|
| `com.google.android.apps.chromecast.app` **Google Home** | 4.16.53.1 | **Firebase Analytics ×4, Firebase Installations, Clearcut ×26, Firebase Measurement ×59, Phenotype ×30, GMS location ×47, Nearby ×36** | INTERNET, CHANGE_WIFI_STATE, ACCESS_WIFI_STATE, QUERY_ALL_PACKAGES, MANAGE_ACCOUNTS | **Removed** (wave 4) |
| `com.google.android.apps.adm` **Find My Device** | 3.1.572-4 | **Clearcut ×18, Phenotype ×17, GMS location ×30, Nearby ×48**, Firebase Installations | INTERNET, USE_CREDENTIALS, MANAGE_ACCOUNTS; remote locate/lock/erase | **Removed** (wave 4) |
| `com.google.android.apps.walletnfcrel` **Google Wallet** | 26.18.910990572 | **Clearcut ×23, Measurement ×50, Phenotype ×21, GMS location ×39**, Firebase Analytics ×3 | Device SKU is `nonfc_dsds`; `pm list features` has **no NFC** - Wallet is dead weight | **Removed** (wave 4) |
| `com.google.android.apps.subscriptions.red` **Google One** | 1.308.907040899 | Firebase Analytics ×3, Firebase Installations, Measurement ×8 | INTERNET, MANAGE_ACCOUNTS | **Removed** (wave 4) |
| `com.google.android.carrier` **Google Carrier Services** (`/product/priv-app/CarrierSettings`) | 48.1.659794582 | **Clearcut ×37, Phenotype ×33**, Firebase Installations ×5, GMS stats ×2, `com/google/android/carrier/MetricsLogger`, `com/google/android/carrier/MetricsService` | Kept **`CheckinService` running at boot**; INTERNET | **Removed** (wave 4, user 0 + user 10) |
| `com.google.android.apps.wallpaper` **Google Wallpapers / "Wallpaper & style"** | 14-12642790 | GCM refs | INTERNET, **WRITE_SECURE_SETTINGS**, READ_DEVICE_CONFIG; is the only `SET_WALLPAPER` resolver (`com.android.customization.picker.CustomizationPickerActivity`) | Kept (only wallpaper picker) |
| `com.google.android.tts` **Google TTS** | - | - | INTERNET, RECORD_AUDIO, QUERY_ALL_PACKAGES; `voice_recognition_service` | Kept (read-aloud / voice typing) |
| `com.google.android.setupwizard` **Google Setup Wizard** | 235.696410383 | - | Holds **ACCESS_FINE/BACKGROUND_LOCATION, CAMERA, READ_CONTACTS, CALL_PHONE** grants; not running | Kept (dormant; post-reset flows) |
| `com.google.android.ext.services` | Apex module | - | INTERNET, ACCESS_COARSE_LOCATION, QUERY_ALL_PACKAGES; ~83 MB running | Kept (system module) |
| `com.google.android.configupdater`, `com.google.android.sdksandbox`, `com.google.android.appsearch.apk` | - | - | INTERNET / module | Kept |
| `com.google.android.dialer`, `com.google.android.apps.messaging`, `com.google.android.contacts`, `com.google.android.deskclock`, `com.google.android.documentsui` | - | Messages runs **`:rcs` JibeService + SystemBindingService (~100-150 MB RSS)** | Core apps | Kept; turn off "RCS chats" in Messages to drop `:rcs` |
| `com.google.android.cellbroadcastreceiver` / `cellbroadcastservice`, `captiveportallogin`, `networkstack*`, `wifi.*`, `permissioncontroller`, `providers.media.module`, `overlay.*`, `mainline.telemetry` | - | - | System/connectivity modules | Kept (required) |

### 2.1 The Google ad-tech that was already silently switched off on user 0

Out of the box, user 0 had **already-uninstalled** Google/MediaTek/Motorola packages that you would never see in
the app drawer (`pm list packages -u --user 0`):

| Package | What it is |
|---|---|
| `com.google.android.adservices.api`, `com.google.mainline.adservices` | **Privacy Sandbox / Ad Services** - Topics, Attribution Reporting, Protected Audience, ad-measurement daemon. No user-facing app. |
| `com.google.android.federatedcompute` | **Federated Compute** - scheduler for Google-delivered on-device model-training jobs |
| `com.google.android.ondevicepersonalization.services` | **On-Device Personalization** - runs Google-supplied personalisation/ad models inside other apps |
| `com.google.android.overlay.gmsconfig.asi` | GMS config overlay for Android System Intelligence (left in place now: RRO overlay, unsafe to uninstall) |
| `com.google.ambient.streaming` | Cross-Device Services / Phone Hub app streaming - closed-source privileged Google app |
| `com.mediatek.atmwifimeta` | MediaTek Wi-Fi metrics telemetry |
| `com.mediatek.gbaservice` | MediaTek Generic Bootstrapping Architecture (SIM/carrier token) service |
| `com.motorola.ccc.devicemanagement`, `com.motorola.ccc.mainplm`, `com.motorola.ccc.notification` | Motorola CCC device-management / product-lifecycle / push stack |
| `com.android.calllogbackup` | Google call-log backup transport |
| `android.autoinstalls.config.motorola.layout` | Auto-installs partner/demo apps on setup |

They were all still live on user 10 ("Personal") until 18:52 on 2026-12-23, when the same list was applied there.
These are the packages Google and Motorola quietly removed from the Owner profile themselves - the ad/telemetry
runtime without a UI, the thing you cannot opt out of because there is no toggle.

---

## 3. What Google lost in waves 1-4

- **Telemetry / ad-tech / data hoovers already gone (pre-existing + sneaky list):** AdServices, Federated Compute,
  On-Device Personalization, Cross-Device Services, MediaTek Wi-Fi metrics & GBA, Moto CCC stack, call-log backup,
  auto-install layout, plus Google's **Location History**, **GMS Supervision**, **Google Feedback**, **Partner Setup**,
  **One-time initializer**, **Digital Wellbeing**, **Device Health Services**, **Personal Safety**,
  **Android System Intelligence** (`.as` + `.oss`), **Carrier Wi-Fi**, **Android Auto**, **Google app / Search /
  Assistant** (hotword off), **Google Play Store**, **Gboard**.
- **Full Google apps removed in waves 1-2:** Gmail, Drive, Maps, Photos (was the only gallery - Fossify Gallery
  replaces it), YouTube, YouTube Music, Google TV, Meet, Gemini, Files by Google, Chrome, Google Wallpapers' rivals
  (Pixel customization), Print recommendations, etc. Full list with reasons: [`lists/heavy.tsv`](lists/heavy.tsv)
  and [`lists/deep.tsv`](lists/deep.tsv).
- **Wave 4 (2026-12-23):** Find My Device, Google Home, Google One, Wallet (no NFC), Carrier Services.
- **GMS/GSF permissions:** 23 dangerous runtime permissions revoked per profile (see §1.2); then **GMS + GSF were
  uninstalled entirely on both profiles on 2026-12-23 19:55** together with Google Phone/Messages/Contacts/Clock
  (Fossify Phone/Messages/Contacts/Clock + Brave are now the defaults). microG replacement is planned for 2026-12-24
  - see [`MICROG.md`](MICROG.md).
- **ROM-level data use:** `com.google.android.gms` went from 3 processes / ~733 MB to 2-3 processes / ~640 MB; the
  `com.motorola.ccc.ota` updater (~139 MB), Play Store (~290 MB) and Gboard (~252 MB) are gone.
- **Google Photos is gone**; **Fossify Gallery 1.14.3** (F-Droid, signed, sha256
  `2d330eda61579d2ae499bc2accab6e4d6bb77de96d2877ff90e481fac96e1b76`) was installed as the gallery; **Brave
  1.85.120** was enabled on user 0 and is now the default browser role (`android.app.role.BROWSER`).

---

## 4. Motorola - the stuff that isn't Google

### 4.1 Moto Launcher bundles the Branch attribution SDK
`com.motorola.launcher3` (`/system_ext/priv-app/MotoLauncher`, ~26 MB APK) contains **`Lio/branch/*` ×91** and the
strings `legal.poweredbybranch.com` and `checkin` (×18). Branch is a third-party deep-link / install-attribution
and analytics vendor. The launcher is the **only HOME app** on the phone, so it stays - but every home screen you
open runs a launcher with an ad-attribution SDK inside it. (No other launcher is installed.)

### 4.2 `com.motorola.paks.notification` - protected, Firebase-loaded, cannot be disabled
- 942 KB `/system_ext/priv-app/PaksNotification`, v00.00.385.
- **Bundles Firebase: 98 class references, Firebase Installations ×17, `firebaseio` strings.**
- Requests/gets `INTERNET`, `ACCESS_NETWORK_STATE`, `com.google.android.c2dm.permission.RECEIVE`, `RECEIVE_BOOT_COMPLETED`, `WAKE_LOCK`, `POST_NOTIFICATIONS` (not granted), custom signature permission `com.motorola.paks.permission.PUSH_NOTIFICATION`.
- **Protected:** `pm uninstall -k --user 0` → `package is protected`; `pm disable-user --user 0` → `Cannot disable a protected package`; `pm suspend` → no change.
- Its companion `com.motorola.paks` is disabled on stock. Without root, `paks.notification` stays.

### 4.3 Moto Secure Core - 69 MB priv-app with heavy privileges
`com.motorola.motosecurecore` (`/system_ext/priv-app/MotoSecureCore`, v1.0.000):
`MANAGE_USERS`, `WRITE_SECURE_SETTINGS`, `INTERACT_ACROSS_USERS_FULL`, `QUERY_ALL_PACKAGES`,
`START_TASKS_FROM_RECENTS`, `MANAGE_ACTIVITY_TASKS`, `USE_BIOMETRIC_INTERNAL`, `USE_BIOMETRIC`,
`RECEIVE_BOOT_COMPLETED`, `com.motorola.permission.WRITE_SECURE_SETTINGS`, `com.motorola.permission.ACCESS_CHECKIN`,
`com.motorola.faceunlock.FACE_UNLOCK`, App Lock permissions (`com.motorola.applock.protect/keyguard`).
Classes include `com.motorola.motosecurecore.checkin.AppLockPrefAnalytics`. Not running at audit time.

### 4.4 CoreSettingsExt - the one Moto process always running
`com.motorola.coresettingsext` (`/system_ext/priv-app/CoreSettingsExt`, 38 MB) holds `WRITE_SETTINGS`,
`READ_PRIVILEGED_PHONE_STATE`, `ACCESS_KEYGUARD_SECURE_STORAGE`, `MANAGE_USERS`,
`com.motorola.permission.WRITE_SECURE_SETTINGS`, and exposes `...security.ui.view.ThinkShieldActivity`.
It was running at ~88 MB RSS at audit time - the last Moto-specific process on user 0.

### 4.5 Other Moto / ODM pieces
- `com.motorola.android.providers.settings` (`MotorolaSettingsProviderExternalPrebuilt`, 193 KB) runs inside
  `android.uid.system` and declares `WRITE_SECURE_SETTINGS`.
- `com.ape.setupwizard` (Moto SetupWizard, 17 MB, `READ_PRIVILEGED_PHONE_STATE`, `MODIFY_PHONE_STATE`,
  `WRITE_SECURE_SETTINGS`, `CHANGE_WIFI_STATE`, INTERNET): dormant after setup, but its dex strings include
  `taboola` (×3), `family-app.sandclowd.com` (Lenovo family-app portal), `help.motorola.com` and `www.baidu.com`.
- `com.ontim.sidebar` (`/system/app/SideBar/SideBar.apk`) is declared **`persistent=true`**. It was uninstalled for
  users 0 and 10, yet kept running as `*PERS*` PID 4027 (~71 MB RSS) for the whole session; `am force-stop` and
  `am kill` did not touch it. `pm disable-user` on the already-uninstalled package succeeded; after the reboot it
  is gone.
- `com.motorola.ccc.ota` (Moto OTA updater, ~139 MB RSS) was the last Moto background process; removed in wave 3.
  Restore temporarily when you want security patches.
- `com.ape.faceunlock` (~73 MB persistent Face Unlock service), `com.dolby.daxservice` (~74 MB, persistent,
  `MANAGE_USERS`, `WRITE_SECURE_SETTINGS`), `com.trustonic.teeservice`, `com.mediatek.*` and the IMS stack stay
  (camera/audio/telephony/DRM).
- Motorola + ODM bloat removed in wave 1/2: **InMobi Weather & Installer, Taboola Ody lockscreen feed, Aura/OOBE
  MotoApps, DT Ignite (silently installs partner apps), Meta App Manager/Installer/Services, MotoCare, Device Help
  (genie), Moto Help, Game Mode, Security Hub, Moto Signature, Moto Account, Moto Installer, ThinkShield enterprise
  services, both CIT diagnostic apps, Time/Weather widget, FM Radio, Lenovo Service Framework, modem stats, Moto
  Wi-Fi metrics, Moto Chrome homepage override, partner bookmarks, Moto Personalize**.
- `dumpsys device_policy` lists 26 apps as "subject to suspension" (Amazon, Google One, Wallet, Google Home,
  Find My Device, Reddit, Snapchat, TikTok, Aurora, F-Droid, Shizuku, soundrecorder, …) - an OEM/Play
  "inactive app" list; not a security feature and not changed.

---

## 5. Settings the phone shipped with (and what we flipped)

| Key (user 0) | Stock | Now | Meaning |
|---|---|---|---|
| `global wifi_wakeup_enabled` | 1 | **0** | Location-based Wi-Fi auto-wake |
| `global wifi_scan_always_enabled` | 0 | 0 | Background Wi-Fi scanning for location |
| `global ble_scan_always_enabled` | 0 | 0 | Background BLE scanning |
| `global auto_wifi` | **1** | **0** | "Turn on Wi-Fi automatically" helper |
| `global upload_apk_enable` | **1** | **0** | Play Protect "upload unknown APKs to Google" |
| `global network_recommendations_enabled` | **1** | 1 (GMS resets) | Open Wi-Fi / network suggestions - GMS owns it, change in UI |
| `global private_dns_default_mode` | opportunistic | opportunistic | Set a DoT provider in UI for DNS privacy |
| `global obtain_paired_device_location` | 1 | 1 | Paired devices may obtain location |
| `global package_verifier_user_consent` / `verifier_timeout` | 1 / 17000 | 1 / 17000 | Package verifier user consent |
| `secure backup_enabled` / `backup_transport` | 0 / `com.google.android.gms/.backup.BackupTransportService` | same | Backup disabled, transport still GMS |
| `secure voice_recognition_service` | `com.google.android.tts/...GoogleTTSRecognitionService` | same | Voice recognition tied to Google TTS |
| `secure enabled_notification_listeners` | Moto Launcher listener | same | Only Moto Launcher may read notifications |
| `system screen_off_timeout` | 60000 ms | **2147483647 ms** | Screen no longer auto-locks (owner request) |
| `global hotword_detection_enabled` | 0 | 0 | "Ok Google" hotword off |
| `global ota_disable_automatic_update` | 1 | 1 | (Moto OTA also removed) |

ADB-persistent privacy keys are managed by [`privacy.sh`](privacy.sh): `--apply`, `--revert`, `--show`.

---

## 6. Final state (verified 2026-12-23 19:2x, phone unlocked, no crashes)

- **user 0:** 269 → **187 packages** (79 removed in waves 1-2, 3 in wave 3, 5 in wave 4, HeliBoard added, Brave
  re-enabled for user 0, Fossify Gallery installed). `pm list packages -d --user 0` = only `com.motorola.paks`
  (stock-disabled, protected) and `com.android.devicelockcontroller` (installed, OEM-disabled - **must stay
  installed**).
- **user 10 ("Personal"):** 292 → **203 packages** (92 removed: heavy 68 + deep 11 + sneaky 12 + Carrier Services;
  plus HeliBoard, Fossify Gallery; Brave was already there).
- **GMS/GSF (UID 10144):** 25 runtime permissions `granted=false` per profile; 7 left (location ×3, phone state,
  accounts, activity recognition, Bluetooth connect).
- **Default IME:** `helium314.keyboard/.latin.LatinIME` (HeliBoard 4.2, F-Droid, **no INTERNET permission**).
- **Default browser (user 0):** `com.brave.browser` (role holder).
- **Gallery:** `org.fossify.gallery` 1.14.3 installed (user 0 + user 10).
- **`logcat -b crash`:** no entries from any removed package or GMS/GSF since the 19:20 recovery. The only entries were
a **stock Bluetooth bug**: with Bluetooth switched on at 19:25-19:30, `com.android.bluetooth` aborted 50 times because
its HCI snoop logger could not open `/data/misc/bluetooth/logs/btsnoop_hci.log.filtered` (`Permission denied`).
Root cause: Developer options → "Enable Bluetooth HCI snoop log" was set to "Enabled filtered". Fixed at 19:31 by
setting it to **Disabled**; Bluetooth was re-enabled and holds `state: ON` with no further aborts. Nothing in the
debloat touches that directory (details in README → Known issues).
- **Installed but still worth knowing about:** Moto Launcher (Branch SDK), `paks.notification` (protected,
  Firebase), `motosecurecore`, `coresettingsext`, Google Wallpapers/TTS/SetupWizard/ExtServices, the Play Services
  stack (location/phone-state/accounts/activity-recognition permissions still on), and 100+ stock `android.*` /
  `com.google.android.overlay.*` / `com.google.android.networkstack*` modules.

### Still on the owner's UI checklist (ADB can't reliably flip these)
- **Usage & diagnostics off:** Settings → Security & privacy → More security & privacy → Usage & diagnostics → off
  (this is a Google Play Services/Phenotype flag; no ADB key writes it durably).
- **Ads:** Settings → Google → All services → Ads → **Delete advertising ID** / opt out of Ads Personalization.
- **Network preferences:** Settings → Network & internet → Internet → Network preferences → "Turn on Wi-Fi
  automatically" off (the underlying `auto_wifi`/`wifi_wakeup_enabled` keys are already 0; the GMS-owned
  `network_recommendations_enabled` still resets to 1).
- **RCS chats:** Google Messages → Settings → RCS chats → off (Carrier Services is removed, so RCS won't work
  anyway; turning it off also stops the `:rcs` process being bound).
- **Backups:** Settings → System → Backup → confirm not backing up to Google.
- **Optional later (test one at a time):** removing `com.motorola.motosecurecore`, `com.motorola.coresettingsext`
  or `com.ape.performances` - privileged Moto packages with unknown Settings/Moto Secure dependencies;
  `com.android.settings.intelligence` (Settings suggestions, ~144 MB). Root is still the only way to remove
  `com.motorola.paks.notification` or the Google location permissions (`SYSTEM_FIXED`).

---

## 7. Caveats / honesty

- The numbers in §1-§5 were read on one retail unit (build `VVOB35.78-66`); another build/region may differ.
- "What Google *could* do with these permissions" is not the same as proof they did it. The AppOps timestamps
  show what was last used at the moment of the dump (e.g. `READ_CONTACTS` 31 minutes earlier, SMS/call-log months
  earlier); no live traffic capture was possible because Airplane mode was on while the audit ran.
- Separately from the debloat, this ROM's Bluetooth stack crash-loops when Bluetooth is enabled while Developer
  options → "Enable Bluetooth HCI snoop log" is set to filtered/full (50 aborts between 19:25 and 19:30 on
  2026-12-23). Not caused by anything in this repo; fixed by setting that toggle to Disabled - see README → Known issues.
- While applying the audit I hit two real firmware landmines (`com.android.devicelockcontroller` is required by
  `system_server` at boot; uninstalling the RRO overlay `com.google.android.overlay.gmsconfig.asi` breaks zygote's
  idmap). Both were fixed and are documented in [`AUDIT.md`](AUDIT.md) §Incident and the README's
  "Never uninstall these" section.
- The repo is a record of what was done to this one phone; do not run the lists blind on another build.

---

## 8. Reproduce it yourself

```bash
adb shell dumpsys package                                   # SharedUser [com.google.uid.shared]: 283 install perms
adb shell dumpsys package com.google.android.gms            # runtime perms per user, disabledComponents, services
adb shell dumpsys activity services                         # 41 live GMS services (Clearcut, GCM, Chimera, Cast, ...)
adb shell dumpsys activity processes | grep -E 'ProcessRecord|\*PERS\*'
adb shell 'cmd appops get com.google.android.gms'           # allow/ignore for each data permission
adb shell 'settings list global; settings list secure; settings list system'
adb shell 'pm list packages -u --user 0'                    # pre-uninstalled ad-tech / telemetry packages
adb shell 'dumpsys device_policy' | sed -n '/Packages subject to suspension/,+30p'
adb shell 'pm list features | grep -i nfc'                  # empty on this SKU
# APK SDK scan:
adb shell pm path <pkg>; adb pull <apk>
unzip -p <apk> 'classes*.dex' | strings -a | grep -aE \
  'Lio/branch|Lcom/google/android/gms/(clearcut|measurement|phenotype)|Lcom/google/firebase|Lcom/google/firebase/analytics|Lcom/google/firebase/measurement|Lcom/taboola|Lcom/amplitude|ClearcutLogger|MetricsLogger'
```

Applied with: `debloat.sh` (waves), `privacy.sh`, `gms_privacy.sh`. Undo with `restore.sh` / `gms_privacy.sh --revert`.
See [`AUDIT.md`](AUDIT.md) for the raw audit, incident log and per-package reasoning, the
[`lists/`](lists) directory for every list with one reason per row, and [`MICROG.md`](MICROG.md) for the plan to
replace Play Services itself with microG (blocked on a Linux PC + bootloader unlock/wipe on this locked unit).
