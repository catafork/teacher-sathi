#!/bin/sh
# Run non-camera tests without compiling OpenCV for the host.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d "${TMPDIR:-/tmp}/teacher-sathi-test.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
cp -R lib test assets pubspec.lock "$work/"
sed 's/skip_build: false/skip_build: true/' pubspec.yaml > "$work/pubspec.yaml"
cd "$work"
flutter pub get --offline
flutter test --no-pub "$@"
