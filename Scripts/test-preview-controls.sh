#!/bin/sh
set -eu
ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT HUP INT TERM
swiftc -swift-version 5 "$ROOT/Sources/MoniView/PreviewControls.swift" \
    "$ROOT/Sources/MoniView/Localization.swift" "$ROOT/Sources/MoniView/AlignedPicker.swift" \
    "$ROOT/Sources/MoniView/AccessChecks.swift" \
    "$ROOT/Tests/PreviewControlsTests.swift" -o "$WORK/preview-controls"
"$WORK/preview-controls"
