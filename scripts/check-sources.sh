#!/usr/bin/env bash
# Fail when a Swift source is missing from the Xcode project.
#
# SPM (Package.swift) globs Fluor/ and FluorTests/, but the Xcode project
# lists every file by hand, so a new .swift file omitted from
# project.pbxproj compiles under SPM and silently vanishes from the Xcode
# app and test builds.
#
# Limit: this checks bounded basename-token presence in project.pbxproj
# only. A match does not prove the file sits in the right target's
# Sources phase; parsing per-target membership in shell is too brittle
# to trust. Total omission -- the failure mode that bit
# NotificationHelpers.swift -- is what this catches. Duplicate
# basenames anywhere under Fluor/ or FluorTests/ also fail: a single basename
# token cannot tell which copy the project refers to.
#
# Usage: check-sources.sh [PROJECT.PBXPROJ]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
PBXPROJ="${1:-$ROOT/Fluor.xcodeproj/project.pbxproj}"

if [[ ! -f "$PBXPROJ" ]]; then
	echo "check-sources: project file not found: $PBXPROJ" >&2
	exit 1
fi
for dir in Fluor FluorTests; do
	if [[ ! -d "$ROOT/$dir" ]]; then
		echo "check-sources: source directory not found: $ROOT/$dir" >&2
		exit 1
	fi
done

files="$(find "$ROOT/Fluor" "$ROOT/FluorTests" -name '*.swift' -type f | sort)"
if [[ -z "$files" ]]; then
	echo "check-sources: no Swift sources found under $ROOT/Fluor or $ROOT/FluorTests" >&2
	exit 1
fi
duplicates="$(printf '%s\n' "$files" | awk -F/ '{print $NF}' | sort | uniq -d)"
if [[ -n "$duplicates" ]]; then
	echo "check-sources: duplicate Swift basenames found; keep basenames unique anywhere under Fluor/ or FluorTests/:" >&2
	printf '%s\n' "$duplicates" >&2
	exit 1
fi

missing=0
checked=0
while IFS= read -r file; do
	checked=$((checked + 1))
	base="$(basename "$file")"
	esc="$(printf '%s' "$base" | sed 's/[].[^$*+?(){}|\\]/\\&/g')"
	if ! grep -qE -- "(^|[^A-Za-z0-9_.-])${esc}([^A-Za-z0-9_.-]|$)" "$PBXPROJ"; then
		echo "check-sources: $base is not referenced in $PBXPROJ ($file)" >&2
		missing=1
	fi
done <<< "$files"

if [[ "$checked" -eq 0 ]]; then
	echo "check-sources: no Swift sources found under $ROOT/Fluor or $ROOT/FluorTests" >&2
	exit 1
fi
if [[ "$missing" -ne 0 ]]; then
	echo "check-sources: add the file(s) above to the Xcode project, in every target that needs them" >&2
	exit 1
fi
echo "check-sources: all $checked Swift sources are referenced in the Xcode project"
