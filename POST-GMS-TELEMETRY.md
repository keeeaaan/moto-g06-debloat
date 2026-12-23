# Telemetry left after removing Google Play Services (audit 2026-12-23 ~20:13)

> **Audit status 2026-12-23 20:30:** later the same evening the phone was factory-reset (Recovery → Wipe data) after
> removing `com.google.android.sdksandbox` proved boot-critical (see §5 and [`AGENTS.md`](AGENTS.md)). The phone is
> stock Android 15 again; this document records the audit evidence and the candidate cuts. **Do not run the candidate
> list as a batch** — `sdksandbox` was the one that killed boot; the Moto rows were never independently reboot-verified.

Snapshot taken after GMS/GSF + Google Phone/Messages/Contacts/Clock/SetupWizard were removed from both profiles
(user 0 = 189 packages, user 10 = 205; zero `gms`/`gsf` processes; no GMS services). Method: `dumpsys package`,
`dumpsys activity services/processes`, `settings list …`, `ps`, `logcat`, plus streaming-dex scans of installed
third-party APKs. Phone was **not connected to any network** at the time (`Airplane mode off`, Wi-Fi enabled but
`Wifi is not connected`, `Active default network: none`), so this is a static capability audit, not a capture.

## 1. Remaining Google-signed packages — what's left and whether it phones home

Everything that actually did telemetry/push/ads under Google's account stack is gone: **no `com.google.android.gms`,
`gsf`, Play Store, Gboard, Carrier Services, Find My Device, Google Home, Google One, Wallet, Photos, Search,
Assistant, ASI, AdServices, On-Device Personalization, Federated Compute, GMS Supervision, Location History,
clearcut/GCM/Phenotype services or processes.** The remaining `com.google.*` packages are Android mainline modules
or standalone utilities. The only ones with INTERNET:

| Package | What it is | INTERNET / sensitive perms | Running now? | Notes |
|---|---|---|---|---|
| `com.google.android.tts` (SpeechServicesByGoogle) | Google TTS + speech recognition | INTERNET, CHANGE_NETWORK_STATE, QUERY_ALL_PACKAGES | no | Dormant until TTS is used (Organic Maps voice guidance uses it). Replace with eSpeak NG to drop it. |
| `com.google.android.apps.wallpaper` (GoogleWallpaper) | Google Wallpapers / "Wallpaper & style" | INTERNET, ACCESS_WIFI_STATE, WRITE_SECURE_SETTINGS, READ_DEVICE_CONFIG | no | Only `SET_WALLPAPER` picker installed; removing leaves no way to change wallpaper. |
| `com.google.android.configupdater` (ConfigUpdater) | Google's background config updater (APN/carrier/captive-portal/feature configs) | INTERNET, RECEIVE_BOOT_COMPLETED | no | **Candidate cut** — inert without GMS; nothing on the phone depends on it for calls/SMS. |
| `com.google.android.sdksandbox` (from `SdkSandboxGoogle` in the adservices APEX) | Privacy Sandbox **SDK Runtime** (hosts ad SDKs in isolation) | INTERNET, ACCESS_ADSERVICES_AD_ID, READ_BASIC_PHONE_STATE | no | **DO NOT REMOVE — boot-critical.** PackageManagerService requires exactly one sdk sandbox package at boot; uninstalling it bootloops the phone before `pm` exists. |
| `com.google.android.ext.services` | Mainline ExtServices (autofill, notification assistant) | INTERNET, ACCESS_NETWORK_STATE, QUERY_ALL_PACKAGES | **yes** — `android.ext.services.notification.Assistant` | OS module, not a user-data telemetry pipeline. Keep. |
| `com.google.android.setupwizard` | Google Setup Wizard | INTERNET, READ_PRIVILEGED_PHONE_STATE, READ_WIFI_CREDENTIAL, MANAGE_ACCOUNTS, MODIFY_PHONE_STATE, LOCATION_HARDWARE, WRITE_SECURE_SETTINGS, RECEIVE_BOOT_COMPLETED… | no (crashes once per boot) | **Force-reset to installed+enabled by the Moto ROM every boot**; uninstall/disable/suspend are undone, `pm hide` refused. Crashes silently once per boot because GSF/gservices is gone. Harmless logcat noise. |
| `com.google.android.webview` | Chromium WebView | INTERNET | loaded on demand | Browser engine, required by apps. |
| `com.google.android.captiveportallogin`, `networkstack`, `networkstack.tethering`, `wifi.dialog`, `connectivity.resources`, `wifi.resources`, `uwb.resources`, `permissioncontroller`, `packageinstaller`, `photopicker`, `documentsui`, `providers.media.module`, `cellbroadcastreceiver`, `cellbroadcastservice`, `appsearch.apk`, `modulemetadata`, `mainline.telemetry`, `safetycenter.resources`, `server.deviceconfig.resources`, `setupwizardstrings.overlay*`, `cellbroadcastuiresoverlay`, `com.google.android.ext.shared` | AOSP/Mainline OS plumbing (signed by Google) | mostly net/stack perms | some (network/media/permission) | Required for Android itself (Wi-Fi, tethering, media store, permissions, emergency alerts). Not the Google account/push/ads stack; **do not remove**. |
| `com.google.android.overlay.gmsconfig.*` (8 overlays), `overlay.modules.*` | Static RRO resource overlays | none | no | Tiny static configs; **do not uninstall** (uninstalling the ASI overlay earlier broke zygote's idmap — see AUDIT.md). |
| `com.google.mainline.telemetry` | Mainline version-marker stub (not an app) | none | no | Keep (bookkeeping). |

Active services after GMS removal: 24 system services across `com.android.phone`/`com.mediatek.ims`/telephony,
Bluetooth, devicelockcontroller, AOSP fused location, `com.google.android.networkstack(.tethering)`,
`com.google.android.cellbroadcastservice`, `com.google.android.ext.services` (notification assistant),
`com.google.android.providers.media.module` (FUSE), Moto Launcher (TouchInteraction + NotificationListener),
Face Unlock, Dolby, MediaTek capctrl/LPPe/telephony-assist, HeliBoard. **No telemetry/analytics/checkin/metrics
services left.**

## 2. Motorola / ODM / MediaTek leftovers that can still talk to the network

| Package | What it is | Network / sensitive perms | Running now? | Verdict |
|---|---|---|---|---|
| `com.motorola.launcher3` | Moto Launcher (only HOME app) | INTERNET, ACCESS_WIFI_STATE, PACKAGE_USAGE_STATS, QUERY_ALL_PACKAGES, WRITE_SECURE_SETTINGS, `AD_ID`, Moto ACCESS_CHECKIN | **yes** (HOME, ~292 MB + notification listener) | **Bundles Branch SDK** (`Lio/branch` ×91, `legal.poweredbybranch.com`). Can't remove (no other launcher, and HOME role). Mitigate with DNS/VPN blocking of `*.branch.io` / `app.link` or a firewall. |
| `com.motorola.paks.notification` | Moto push/notification component | INTERNET, ACCESS_NETWORK_STATE, RECEIVE_BOOT_COMPLETED, WAKE_LOCK, C2DM RECEIVE | no | **Bundles Firebase (98 class refs)**. **Protected** — uninstall/disable/suspend all refused. With GMS gone FCM is dead, so it is inert; only root removes it. |
| `com.motorola.paks` | PAKS (privacy/analytics service kit) | INTERNET, READ_PRIVILEGED_PHONE_STATE, MANAGE_USERS, QUERY_ALL_PACKAGES, CHANGE_WIFI_STATE, RECEIVE_BOOT_COMPLETED | no — **disabled** (`enabled=2`, stock) | Protected and already disabled. Leave. |
| `com.ape.setupwizard` (MotoSetupWizard) | Moto setup wizard | INTERNET, ACCESS_NETWORK_STATE, CHANGE_NETWORK_STATE/WIFI_STATE, GET_ACCOUNTS_PRIVILEGED, READ_PRIVILEGED_PHONE_STATE, ACCESS_CHECKIN, WRITE_SECURE_SETTINGS, RECEIVE_BOOT_COMPLETED | no | Dormant after setup. Dex strings include `taboola`, `family-app.sandclowd.com`, `www.baidu.com`, `help.motorola.com`. **Candidate cut** (test; low risk expected but untested). |
| `com.ontim.coresettingsext` (MotoLegalSettings) | Moto legal/settings content | INTERNET, ACCESS_NETWORK_STATE | no | Probably just loads legal/privacy pages. **Candidate cut** (may affect Settings → Legal/About links). |
| `com.mediatek.duraspeed` (DuraSpeed 3.0) | MediaTek app-preload/performance daemon | INTERNET, QUERY_ALL_PACKAGES, WRITE_SECURE_SETTINGS, RECEIVE_BOOT_COMPLETED | no | Odd to have INTERNET for a performance daemon; dormant. **Candidate disable** (test performance/boot). |
| `com.motorola.coresettingsext` | Moto settings backend | no INTERNET; MANAGE_USERS, READ_PRIVILEGED_PHONE_STATE, READ_DEVICE_CONFIG, RECEIVE_BOOT_COMPLETED, Moto WRITE_SECURE_SETTINGS | no (was ~88 MB when Settings open before GMS removal) | Local settings only — cannot phone home without INTERNET. Keep. |
| `com.motorola.motosecurecore` | Moto Secure backend | no INTERNET; MANAGE_USERS, QUERY_ALL_PACKAGES, WRITE_SECURE_SETTINGS, ACCESS_CHECKIN | no | Local only. Optional cut, untested. |
| `com.motorola.android.providers.settings` | Moto settings provider (runs inside `android.uid.system`) | no INTERNET | inside system_server | Keep. |
| `com.ape.faceunlock`, `com.ape.performances`, `com.ape.soundrecorder`, `com.ontim.gesture`, `com.ontim.dolby.dolbyui.ui`, `com.dolby.daxservice`, `com.ontim.wcndefaultswitch` | Face unlock, perf helper, recorder, gestures, Dolby | no INTERNET (some have ACCESS_NETWORK_STATE only) | faceunlock/dolby services yes | Local hardware/UI services; no network egress possible. |
| `com.mediatek.*` (ims, telephony, location.lppe.main, capctrl.service, datachannel.service, omacp, simprocessor, batterywarning, miravision.ui, overlays) | Modem/IMS/telephony/LPPe/ODM plumbing | no INTERNET | yes (IMS, capctrl, LPPe, telephony assist) | Carrier/telephony stack — keep. |
| `com.trustonic.teeservice` | DRM/TEE service | no INTERNET | yes | Keep. |
| `com.android.settings.intelligence` | AOSP Settings suggestions | no INTERNET | yes | Local on-device; keep. |
| `com.android.devicelockcontroller` | Device Lock Controller | no INTERNET | **yes** (GlobalParametersService) | Required at boot; keep (installed). |

## 3. Settings / logs / traffic

- Privacy keys still 0: `wifi_wakeup_enabled`, `wifi_scan_always_enabled`, `ble_scan_always_enabled`, `auto_wifi`,
  `upload_apk_enable`. No analytics/telemetry toggles were on (`grep -i telemetry|analytic|usage_stats|diagnos|
  upload|checkin|track|ads|market|metric` on all three settings tables returned only unrelated keys; a leftover
  `global gms_checkin_timeout_min=6` and `show_first_crash_dialog=0` are inert).
- `logcat` since 20:12: only `artd` dexopt lines for the packages above — **no clearcut / checkin / firebase /
  analytics / branch.io / app-measurement traffic lines** (and no network to send them anyway).
- `netstats` has only placeholder set entries; no live per-app traffic because Wi-Fi is not connected.
- Crash buffer: exactly one entry — the silent SetupWizard boot crash (see above). Nothing else.

## 4. Third-party apps carry their own telemetry (independent of GMS)

Dex SDK scan of installed third-party APKs (streamed over adb, no copies left on the Mac):

| App | Tracker / analytics SDK class refs found | Still works without GMS? |
|---|---|---|
| **TikTok** | **AppsFlyer ×540**, own SDK/TE ×93,099, **GMS Measurement/Clearcut ×39**, **Google Ads ×24**, Facebook SDK ×6, Firebase ×6 | Own trackers use direct HTTPS (AppsFlyer, ByteDance) → still phone home; FCM push lost. |
| **Reddit** | **AppsFlyer ×533**, **Firebase ×360**, **Branch ×74**, GMS Measurement/Clearcut ×28, Google Ads ×24 | AppsFlyer/Branch still send direct HTTPS; FCM lost. |
| **LinkedIn** | **Facebook SDK ×222**, GMS Measurement/Clearcut ×11, Google Ads ×10, Firebase ×1 | Own/Facebook telemetry still direct; FCM lost. |
| **Snapchat** | Firebase ×7 | Snapchat likely won't work without GMS (login/Play Integrity). |
| Amazon, eBay, Copilot, Perplexity, Adobe Scan, Brave, Aurora, sydpower | **not scanned yet** — the phone dropped off USB during the scan (USB-hub quirk). Likely Firebase/AppsFlyer/own SDKs; re-run when the hub behaves. | Apps with own sockets still work; FCM push gone for those without fallback. |

**Takeaway:** with Google Play Services gone, the remaining Google-signed code on the phone is OS plumbing + a few
dormant utilities (TTS, Wallpapers, ConfigUpdater, dormant SDK Sandbox, ROM-forced SetupWizard). The live telemetry
risk now is **Motorola's Branch SDK in the launcher** and **closed-source third-party apps' own tracker SDKs**
(AppsFlyer/Branch/Facebook/Firebase), which do not need GMS to send over HTTPS. Tools that don't need root:
RethinkDNS or PCAPdroid (VPN-based firewall + connection log) to see and block `*.branch.io`, `*.appsflyer.com`,
`graph.facebook.com`, `app-measurement.com`, etc.; Private DNS with a blocking resolver (NextDNS/ControlD) also
works.

## 5. Candidate cuts from this audit (policy: one at a time, reboot-verify each; see AGENTS.md)

1. `com.google.android.configupdater` — uninstall per user (harmless without GMS).
2. `com.mediatek.duraspeed` — disable/uninstall (test boot/performance).
3. `com.ape.setupwizard` (MotoSetupWizard) — uninstall per user (test that no Moto settings page needs it).
4. `com.ontim.coresettingsext` (MotoLegalSettings) — uninstall per user (Settings legal pages may lose content).
5. `com.google.android.tts` → only after installing **eSpeak NG** (F-Droid) and checking Organic Maps voice works.
6. ~~`com.google.android.sdksandbox`~~ — **DO NOT TOUCH. Boot-critical.** Removing it makes PackageManagerService throw
   `There should exactly one sdk sandbox package; found 0: matches=[]` before the package service registers; only a
   factory reset fixes it (this happened on 2026-12-23 20:20).
7. Launcher Branch SDK — no cut possible; block via DNS/VPN (`*.branch.io`, `app.link`).
8. Third-party app hygiene — remove apps you don't need (TikTok/Reddit/LinkedIn etc. carry AppsFlyer/Facebook
   trackers); use RethinkDNS to block tracker domains.
