#!/usr/bin/env bash
# Build a fresh arm64 iOS IPA on Linux through the existing omarchy-apple-dev
# pipeline, injecting the Google Maps key without committing it.
#
#   GOOGLE_MAPS_API_KEY=... tool/build_ipa.sh [--install]
#
# The key falls back to `google.maps.api.key` in android/local.properties.
# BUILD_NAME / BUILD_NUMBER can override the values derived from pubspec.yaml.
# Output: build/ios-linux/wakepoint-<version>+<build>-<commit>.ipa
set -euo pipefail

cd "$(dirname "$0")/.."
project=$(pwd)
pipeline=${WAKEPOINT_IOS_PIPELINE:-$HOME/clones/omarchy-apple-dev/flutter/build.sh}
[ -x "$pipeline" ] || { echo "IPA pipeline not found: $pipeline" >&2; exit 1; }

key=${GOOGLE_MAPS_API_KEY:-}
if [ -z "$key" ] && [ -f android/local.properties ]; then
  key=$(sed -n 's/^google\.maps\.api\.key=//p' android/local.properties | tail -1)
fi
key=$(printf '%s' "$key" | tr -d '\r\n')
[ -n "$key" ] || {
  echo "Google Maps key missing. Set GOOGLE_MAPS_API_KEY or android/local.properties google.maps.api.key." >&2
  exit 1
}
case "$key" in
  BUILD_VERIFICATION_ONLY) echo "Refusing placeholder Maps key." >&2; exit 1 ;;
esac

read -r pub_version pub_build <<<"$(python3 - <<'PY'
import re
text = open('pubspec.yaml').read()
m = re.search(r'^version:\s*([0-9.]+)\+([0-9]+)', text, re.M)
print(m.group(1), m.group(2))
PY
)"
build_name=${BUILD_NAME:-$pub_version}
build_number=${BUILD_NUMBER:-$((pub_build + 1))}
commit=$(git rev-parse --short HEAD)
if [ -n "$(git status --porcelain)" ]; then
  commit="$commit-dirty"
fi
out=build/ios-linux
mkdir -p "$out/archive"
if [ -s "$out/Runner.ipa" ]; then
  cp "$out/Runner.ipa" "$out/archive/wakepoint-previous-$(date +%Y%m%d-%H%M%S).ipa"
fi

generated=ios/Flutter/GoogleMaps.generated.xcconfig
cleanup() { rm -f "$generated"; }
trap cleanup EXIT
umask 077
printf 'GOOGLE_MAPS_API_KEY = %s\n' "$key" > "$generated"

export BUILD_NAME="$build_name" BUILD_NUMBER="$build_number" MIN_IOS=16.0
"$pipeline" "$@" "$project"

artifact="$out/wakepoint-${build_name}+${build_number}-${commit}.ipa"
[ -s "$out/Runner.ipa" ] || { echo "Pipeline produced no IPA." >&2; exit 1; }
cp "$out/Runner.ipa" "$artifact"

python3 - "$artifact" "$build_name" "$build_number" <<'PY'
import plistlib, sys, zipfile
ipa, name, build = sys.argv[1:4]
with zipfile.ZipFile(ipa) as z:
    raw = z.read('Payload/Runner.app/Info.plist')
info = plistlib.loads(raw)
key = (info.get('GMSApiKey') or '').strip()
assert key and not key.startswith('$('), 'GMSApiKey missing from packaged Info.plist'
assert info.get('CFBundleShortVersionString') == name, info.get('CFBundleShortVersionString')
assert info.get('CFBundleVersion') == build, info.get('CFBundleVersion')
print(f"bundle id: {info.get('CFBundleIdentifier')}")
print(f"version:   {name} ({build})")
print(f"maps key:  configured ({len(key)} chars)")
PY

echo "commit:    $commit"
echo "ipa:       $project/$artifact"
echo "sha256:    $(sha256sum "$artifact" | cut -d' ' -f1)"
echo "size:      $(du -h "$artifact" | cut -f1)"
