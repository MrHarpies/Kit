#!/bin/sh
# Requires the Near Field Communication Tag Reading capability and a matching profile.
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root/Kit.swiftpm"
exec xcodebuild -scheme Kit -destination 'generic/platform=iOS' \
    CODE_SIGN_ENTITLEMENTS="$root/KitNFC.entitlements" \
    'SWIFT_ACTIVE_COMPILATION_CONDITIONS=$(inherited) KIT_NFC' "$@" build
