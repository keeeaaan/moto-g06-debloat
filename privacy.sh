#!/usr/bin/env bash
# Privacy tweaks that are NOT package removals: stop Google network suggestions and
# location-based Wi-Fi wakeups. All reversible.
set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

MODE="apply"
SERIAL="${ANDROID_SERIAL:-${SERIAL:-}}"

usage() {
  cat <<'EOF'
Usage: ./privacy.sh [--apply | --revert | --show] [--serial ID]

  --apply   Apply privacy-friendly global settings (default):
              wifi_wakeup_enabled      = 0   (no location-based Wi-Fi auto-wake)
              wifi_scan_always_enabled = 0   (no background Wi-Fi scanning)
              ble_scan_always_enabled  = 0   (no background Bluetooth LE scanning)
              auto_wifi                = 0   ("Turn on Wi-Fi automatically" helper key)
              upload_apk_enable        = 0   (do not upload unknown APKs to Google for scanning)
  --revert  Put the stock values back (1, 0, 0, 1, 1 on the reference G06)
  --show    Print current values

On the reference G06 build, network_recommendations_enabled could be written
but Play services immediately set it back to 1 (it is a GMS-controlled key),
so the script only touches the keys above. auto_wifi and upload_apk_enable were
added after reading the 2026-12-23 audit dump (both were 1 on the reference
unit) and were applied and read back as 0 on the reference unit on 2026-12-23.
Usage & diagnostics, Ads ID, etc. are GMS settings and need the manual toggles
listed in the README.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) MODE="apply" ;;
    --revert) MODE="revert" ;;
    --show) MODE="show" ;;
    --serial)
      shift; [ $# -gt 0 ] || die "--serial needs a value"; SERIAL="$1" ;;
    --serial=*) SERIAL="${1#*=}" ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

resolve_device

KEYS="wifi_wakeup_enabled wifi_scan_always_enabled ble_scan_always_enabled auto_wifi upload_apk_enable"

show_values() {
  local k v
  for k in $KEYS; do
    v=$(adb_cmd shell settings get global "$k" </dev/null 2>/dev/null | tr -d '\r')
    printf '  %-34s %s\n' "$k" "${v:-null}"
  done
}

if [ "$MODE" = "show" ]; then
  printf 'Global privacy settings:\n'
  show_values
  exit 0
fi

if [ "$MODE" = "apply" ]; then
  printf 'Applying privacy-friendly network/scanning settings...\n'
  adb_cmd shell settings put global wifi_wakeup_enabled 0 </dev/null
  adb_cmd shell settings put global wifi_scan_always_enabled 0 </dev/null
  adb_cmd shell settings put global ble_scan_always_enabled 0 </dev/null
  adb_cmd shell settings put global auto_wifi 0 </dev/null
  adb_cmd shell settings put global upload_apk_enable 0 </dev/null
else
  printf 'Reverting to stock values (Wi-Fi wakeup on)...\n'
  adb_cmd shell settings put global wifi_wakeup_enabled 1 </dev/null
  adb_cmd shell settings put global wifi_scan_always_enabled 0 </dev/null
  adb_cmd shell settings put global ble_scan_always_enabled 0 </dev/null
  adb_cmd shell settings put global auto_wifi 1 </dev/null
  adb_cmd shell settings put global upload_apk_enable 1 </dev/null
fi

printf 'Current values:\n'
show_values
