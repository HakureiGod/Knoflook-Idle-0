#!/usr/bin/env bash
# Builds the signed test app into builds/android/knoflook-idle.apk.
#
# Needs Godot 4.8 with its export templates, ANDROID_HOME, JAVA_HOME, and ANDROID_SIGNING_KEY:
# the key's password, a colon, and the keystore file as base64 (one line).
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?}" "${JAVA_HOME:?}" "${ANDROID_SIGNING_KEY:?}"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
key="$(tr -d '[:space:]' <<<"$ANDROID_SIGNING_KEY")"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="${key%%:*}"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="idle"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$work/idle.keystore"
[ -z "${GITHUB_ACTIONS:-}" ] || echo "::add-mask::$GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD"
base64 -d <<<"${key#*:}" >"$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" || {
	echo "ANDROID_SIGNING_KEY is damaged: copy the whole line again" >&2; exit 1; }

# Godot reads the SDK's location from the editor's settings: use a separate, temporary set.
export XDG_CONFIG_HOME="$work/config"
mkdir -p "$XDG_CONFIG_HOME/godot"
cat >"$XDG_CONFIG_HOME/godot/editor_settings-4.8.tres" <<SETTINGS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$ANDROID_HOME"
export/android/java_sdk_path = "$JAVA_HOME"
SETTINGS

apk=builds/android/knoflook-idle.apk
rm -rf builds/android
mkdir -p builds/android
godot --headless --path game --export-release "Android" "../$apk"
test -s "$apk" || { echo "The Android export made no APK" >&2; exit 1; }

apksigner="$(find -L "$ANDROID_HOME/build-tools" -name apksigner -type f | sort -V | tail -1)"
"$apksigner" verify --print-certs "$apk"
rm -f "$apk.idsig"
