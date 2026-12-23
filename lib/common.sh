#!/usr/bin/env bash
# Shared helpers for the moto-g06-debloat scripts. Sourced, never executed.
# Compatible with bash 3.2 (stock macOS).

die() { printf 'error: %s\n' "$*" >&2; exit 1; }

need_adb() {
  command -v adb >/dev/null 2>&1 || die "adb not found. Install Android SDK Platform-Tools (https://developer.android.com/tools/releases/platform-tools) and add adb to PATH."
}

# Print serials of devices that are connected and authorised.
adb_devices() {
  adb devices 2>/dev/null | awk 'NR>1 && $2=="device" {print $1}'
}

# Run adb against the resolved device (or the only connected one).
adb_cmd() {
  if [ -n "${SERIAL:-}" ]; then
    adb -s "$SERIAL" "$@"
  else
    adb "$@"
  fi
}

# Make sure SERIAL is usable. SERIAL may be empty when exactly one device is attached.
resolve_device() {
  need_adb
  local count
  count=$(adb_devices | wc -l | tr -d ' ')
  if [ "$count" -eq 0 ]; then
    die "No authorised ADB device found. Connect the phone, enable USB debugging and accept the 'Allow USB debugging' prompt."
  fi
  if [ -n "${SERIAL:-}" ]; then
    if ! adb_devices | grep -qx "$SERIAL"; then
      die "Device '$SERIAL' is not connected or not authorised. Connected: $(adb_devices | tr '\n' ' ')"
    fi
  elif [ "$count" -gt 1 ]; then
    die "Multiple ADB devices connected. Pass --serial <id> (or set ANDROID_SERIAL). Connected: $(adb_devices | tr '\n' ' ')"
  fi
}

# Ensure the target user exists (pm list packages --user silently returns nothing otherwise).
check_user_exists() {
  if ! adb_cmd shell pm list users </dev/null 2>/dev/null | tr -d '\r' | grep -q "UserInfo{$1:"; then
    die "Android user $1 does not exist on this device. Check 'adb shell pm list users'."
  fi
}

# Refuse to touch anything that is not a Moto G06 unless --force was passed.
check_moto_g06() {
  local model codename probe
  model=$(adb_cmd shell getprop ro.product.model </dev/null 2>/dev/null | tr -d '\r')
  codename=$(adb_cmd shell getprop ro.product.device </dev/null 2>/dev/null | tr -d '\r')
  printf 'Device: %s (%s)\n' "${model:-unknown}" "${codename:-unknown}"
  probe=$(printf '%s %s' "$model" "$codename" | tr '[:upper:]' '[:lower:]')
  case "$probe" in
    *g06*|*lagos*) ;;
    *)
      printf 'warning: this does not look like a Moto G06 (expected model "moto g06" / device "lagos").\n' >&2
      printf '         Package names differ between models and builds; review lists/heavy.tsv first.\n' >&2
      if [ "${FORCE:-0}" -ne 1 ]; then
        die "Refusing to run on a different device. Re-run with --force if you are sure."
      fi
      ;;
  esac
}

# Escape a value for display in TSV-ish logs.
clean_field() {
  printf '%s' "$1" | tr '\t\r\n' '   '
}
