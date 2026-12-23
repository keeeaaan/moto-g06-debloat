#!/usr/bin/env bash
# Strip dangerous runtime permissions from the shared Google Play services UID.
#
# com.google.android.gms and com.google.android.gsf share UID 10144
# (com.google.uid.shared) and are granted the whole dangerous-permission
# catalogue at first boot. The fresh-install defaults are usually not needed by
# GCM/FCM push or fused location; this script revokes them per user, from both
# packages. Reversible with --revert.
#
# Left alone on purpose: location (ACCESS_FINE/COARSE/BACKGROUND), READ_PHONE_STATE,
# GET_ACCOUNTS, ACTIVITY_RECOGNITION, BLUETOOTH_CONNECT. These are needed for
# push, accounts and fused location (and are mostly SYSTEM_FIXED anyway).
set -u

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib/common.sh
. "$ROOT_DIR/lib/common.sh"

MODE="apply"
USER_ID=0
SERIAL="${ANDROID_SERIAL:-${SERIAL:-}}"

PERMS="
READ_SMS
RECEIVE_SMS
SEND_SMS
RECEIVE_MMS
READ_CALL_LOG
WRITE_CALL_LOG
PROCESS_OUTGOING_CALLS
CALL_PHONE
READ_CONTACTS
WRITE_CONTACTS
CAMERA
RECORD_AUDIO
READ_MEDIA_IMAGES
READ_MEDIA_VIDEO
READ_MEDIA_AUDIO
READ_MEDIA_VISUAL_USER_SELECTED
ACCESS_MEDIA_LOCATION
NEARBY_WIFI_DEVICES
BODY_SENSORS
UWB_RANGING
BLUETOOTH_SCAN
BLUETOOTH_ADVERTISE
POST_NOTIFICATIONS
READ_CALENDAR
WRITE_CALENDAR
READ_EXTERNAL_STORAGE
WRITE_EXTERNAL_STORAGE
"
PACKAGES="com.google.android.gms com.google.android.gsf"

usage() {
  cat <<'EOF'
Usage: ./gms_privacy.sh [--apply | --revert | --show] [--user N] [--serial ID]

  --apply   Revoke the dangerous data permissions listed in the script from
            com.google.android.gms and com.google.android.gsf (default).
  --revert  Grant them back (restores the stock GRANTED_BY_DEFAULT state).
  --show    Print which of the listed permissions are currently granted.
  --user N  Android user id (default: 0). Run once per profile.
  --serial  ADB serial when more than one device is connected.

Notes:
  * pm revoke kills the Google Play services processes at that moment; they
    respawn automatically. Wait a few seconds and check `adb shell pidof com.google.android.gms`.
  * Revoking READ_SMS/RECEIVE_SMS turns off Google's SMS OTP autofill (SMS
    Retriever) for apps that rely on Play services; the codes still arrive as
    normal SMS notifications. Contact sync inside Google Contacts is unaffected.
  * Do not add location, READ_PHONE_STATE, GET_ACCOUNTS or ACTIVITY_RECOGNITION
    to the list: GMS needs them and they are SYSTEM_FIXED on the reference build.
  * Verified on the reference G06 (VVOB35.78-66) on 2026-12-23 for users 0 and 10:
    25 of 32 runtime permissions revoked, 7 left (the five core ones above plus
    BLUETOOTH_CONNECT, and health permissions that were already denied).
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) MODE="apply" ;;
    --revert) MODE="revert" ;;
    --show) MODE="show" ;;
    --user)
      shift; [ $# -gt 0 ] || die "--user needs a value"; USER_ID="$1" ;;
    --user=*) USER_ID="${1#*=}" ;;
    --serial)
      shift; [ $# -gt 0 ] || die "--serial needs a value"; SERIAL="$1" ;;
    --serial=*) SERIAL="${1#*=}" ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "unknown option: $1" ;;
  esac
  shift
done

case "$USER_ID" in
  ''|*[!0-9]*) die "--user must be a numeric Android user id (see: adb shell pm list users)" ;;
esac

resolve_device
check_user_exists "$USER_ID"

# Print "<perm> granted|denied" for the listed permissions, reading the
# User <N> runtime-permissions block of dumpsys package for gms.
show_state() {
  local pkg="$1" dump perm line state
  dump=$(adb_cmd shell dumpsys package "$pkg" </dev/null 2>/dev/null | tr -d '\r')
  local block
  block=$(printf '%s\n' "$dump" | awk -v u="$USER_ID" '
    $0 ~ "^    User " u ": $" { inuser=1; next }
    inuser && /^    User [0-9]+:/ { inuser=0 }
    inuser && /^    [A-Za-z]/ { inuser=0 }
    inuser { print }')
  for perm in $PERMS; do
    line=$(printf '%s\n' "$block" | grep -m1 "^        android.permission.$perm: granted=" || true)
    case "$line" in
      *granted=true*) state=granted ;;
      *granted=false*) state=denied ;;
      *) state=absent ;;
    esac
    printf '  %-28s %s\n' "$perm" "$state"
  done
}

if [ "$MODE" = "show" ]; then
  printf 'Google Play services runtime permissions for user %s:\n' "$USER_ID"
  show_state com.google.android.gms
  exit 0
fi

if [ "$MODE" = "apply" ]; then
  printf 'Revoking dangerous runtime permissions from GMS/GSF (user %s)...\n' "$USER_ID"
  ACTION=revoke
else
  printf 'Re-granting the GMS/GSF runtime permissions (user %s)...\n' "$USER_ID"
  ACTION=grant
fi

FAILED=0
for pkg in $PACKAGES; do
  for perm in $PERMS; do
    if ! OUT=$(adb_cmd shell pm "$ACTION" --user "$USER_ID" "$pkg" "android.permission.$perm" </dev/null 2>&1 | tr -d '\r'); then
      FAILED=$((FAILED + 1))
    fi
    if printf '%s\n' "$OUT" | grep -qiE 'exception|error|denied|not granted'; then
      FAILED=$((FAILED + 1))
      printf '  issue %-22s %-28s %s\n' "$pkg" "$perm" "$(printf '%s' "$OUT" | tr '\n' ' ' | cut -c1-100)"
    fi
  done
done

printf '\n'
printf 'Done for user %s (%s issues; some permissions are not declared by one of the packages, which is harmless).\n' "$USER_ID" "$FAILED"
printf 'Current state (com.google.android.gms):\n'
show_state com.google.android.gms
