# LineageOS (GSI) + microG on the Moto G06 (`lagos`) — plan for Linux day

Status: **not started — waiting for a Linux machine / live USB (planned soon). After the 20:30 reset the safe no-root
rebuild was re-applied (user 0 = 192, GMS/GSF + Google apps removed again, Fossify/Brave/eSpeak/HeliBoard defaults);
the bootloader is still locked, so LineageOS-GSI still needs the Linux kaeru unlock first.** This file is the checklist so the
whole thing is copy-paste when we sit down at a Linux PC. For the microG side see [`MICROG.md`](MICROG.md).

## Reality check first

- There is **no official LineageOS build for the Moto G06 2025 (`lagos`, MediaTek Helio G81)**. The community
  route is a **GSI (Generic System Image)** — a LineageOS 22/23 GSI (Android 15/16, arm64 `ab`) or the
  TrebleDroid AOSP 16 / crDroid GSI used in the `HenSeries/moto-g06-crdroid` guide — flashed through fastbootd
  after unlocking.
- **Bootloader must be unlocked first.** Moto's official unlock is not available on this MediaTek model
  (`fastboot oem get_unlock_data` → unknown command). The working route is the free **`kaeru` / `tanuki`** exploit
  (Penumbra + MediaTek BROM), **Linux only**, and it **wipes the phone**. `kaeru` is a bootloader shim that keeps
  the bootloader unlocked across reboots; it is removed if you flash stock bootloader/OTA → re-locks.
- **Never touch the preloader partition** after unlocking (permanent brick). Do not take OTAs on the unlocked setup
  without re-checking the guide.
- Current Mac can't do it: Apple Silicon VM has no USB passthrough for the exploit, and disk is ~1 GB free.
  Any **x86 PC booting a Linux live USB** works — nothing gets installed to that PC's disk.

## What to bring / download on the Linux session

- [ ] Linux PC or live USB (Ubuntu/Fedora live), USB-C **data** cable, phone > 50% battery.
- [ ] `tanuki-lagos` unlock package from the XDA thread
      (<https://xdaforums.com/t/unlock-bootloader-motorola-motorola-g06-g06-power-lagos.4780825>) — use only the
      official attachment; it includes Penumbra/kaeru.
- [ ] Stock firmware for **exactly this build** (`VVOB35.78-66`, or whatever build the phone is on after the wipe)
      — for `init_boot.img` (KernelSU), `boot.img` and as rollback. Do not flash another build's boot images.
- [ ] GSI image, pick on the day (arm64 `ab`, with dynamic partitions):
      - **LineageOS GSI** (AndyYan / phh builds on SourceForge/GitHub — check the latest for Android 15/16), or
      - **TrebleDroid AOSP 16 vanilla** (`ponces/treble_aosp`) — the one used in the Moto G06 guide, microG as
        system app, or
      - **crDroid GSI** v11.16 (Android 15) from the same guide.
- [ ] KernelSU Next app + **Mountify** metamodule (required for KernelSU v3 system modules) if rooting.
- [ ] **microG Services + Companion** (`com.google.android.gms-*.apk`, `com.android.vending-*.apk` from
      <https://github.com/microg/GmsCore/releases>) and a microG-no-sigspoof Magisk/KernelSU module
      (`SelfRef/noogle-magisk` Catfish variant or `IsHacker003/microG_no_sigspoof`) — or, on a LineageOS GSI with
      built-in signature spoofing, the plain microG APKs.
- [ ] Backup: unlock = wipe (again). Everything on the phone now is fresh post-reset, but note accounts/2FA/chat
      history you set up in the meantime.

## Step order on Linux day

1. **Backup & record** the current build number, firmware channel and anything on the phone worth keeping.
2. **Unlock.** Boot the Linux live session, extract `tanuki-lagos`, run `sudo ./tanuki.sh`; power the phone fully
   off, unplug, press Enter twice, plug the powered-off phone into USB. Success = **kaeru logo** → phone lands in
   fastboot. (Tool wipes data.)
3. **Root prep (Option B, keeps Moto camera/telephony):** push `init_boot.img` from the matching stock firmware to
   the phone, patch it in KernelSU Next app, `adb pull` the patched image, `fastboot flash init_boot patched.img`.
   **Option A (GSI):** follow `HenSeries/moto-g06-crdroid/GUIDE.md` exactly: flash the chosen GSI via
   fastbootd (`fastboot flash system <gsi>.img`, per-guide wipe/format steps), then KernelSU Next + Mountify.
4. **MicroG on a GSI:** install microG Services + Companion; enable Google device registration + Cloud Messaging,
   allow background, battery unrestricted, reboot, open WhatsApp/Reddit/etc. once to register push. If staying on
   stock instead, install the microG-no-sigspoof module (system app, no signature-spoofing needed), then microG.
5. **Restore apps/data** (Aurora/F-Droid, HeliBoard, Brave, Fossify suite, Organic Maps, eSpeak NG as desired) and
   run microG Self-Check.
6. **Test:** calls, SMS, mic after a call (known GSI risk), camera, Bluetooth, fingerprint, push notifications with
   screen off, Play Integrity–dependent apps (Snapchat/banking may still refuse — that's normal on microG).

## Rollback

Keep the stock firmware files from step 2. If the GSI/root setup misbehaves: `fastboot` flash stock `boot` /
`init_boot` / `system` (or Penumbra/MTK tool as in the guide) and reboot; kaeru may need re-running if the
bootloader partition is restored. Worst case: stock recovery factory reset still works (it's how we recovered on
2026-12-23).

## Hard-won lessons from this phone (do not relearn the hard way)

- Do **not** uninstall `com.android.devicelockcontroller` (system_server boot crash — fixed by retry-`pm install-existing`
  loop while system_server is briefly alive).
- Do **not** uninstall **`com.google.android.sdksandbox`** (PackageManagerService constructor crash before `pm` exists —
  **only factory reset recovers**; this is what forced the wipe on 2026-12-23).
- Do **not** uninstall RRO overlays (`/product/overlay/...`, `com.google.android.overlay.*`) — zygote idmap crash.
- On this stock ROM `com.google.android.setupwizard` is force-restored/re-enabled every boot; leave it.
- Bluetooth crash-loop when Developer options → "Enable Bluetooth HCI snoop log" is not Disabled.
- The monitor USB hub here re-enumerates the phone slowly after reboots — wait / replug before panicking.

## Sources

- XDA unlock thread: <https://xdaforums.com/t/unlock-bootloader-motorola-motorola-g06-g06-power-lagos.4780825>
- Moto G06 GSI guide: <https://github.com/HenSeries/moto-g06-crdroid> (`GUIDE.md`)
- microG: <https://github.com/microg/GmsCore> · releases: <https://github.com/microg/GmsCore/releases>
- LineageOS GSI builds: check AndyYan's LineageOS GSI thread on XDA / SourceForge; phh Treble; TrebleDroid
  (`ponces/treble_aosp`); crDroid GSI.
