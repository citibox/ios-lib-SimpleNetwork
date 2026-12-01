#!/bin/bash
# Picks an iPhone simulator that exists on this machine and exports its UDID as
# SIMULATOR_UDID for the following steps.
#
# The device is discovered, never named: a hard-coded "iPhone 14 Pro Max" is one of
# the reasons the previous workflow could not have run on a current runner image.
# Among the installed iOS runtimes the newest one wins, and the destination is passed
# by UDID so xcodebuild cannot resolve the same name to a different runtime.
set -euo pipefail

selection=$(xcrun simctl list devices available --json | jq -r '
  [ .devices | to_entries[]
    | select(.key | test("SimRuntime\\.iOS-"))
    | (.key | capture("iOS-(?<v>[0-9-]+)$").v | split("-") | map(tonumber)) as $version
    | .value[]
    | select(.name | startswith("iPhone"))
    | { version: $version, name, udid } ]
  | sort_by(.version, .name)
  | last
  | if . == null then empty
    else "\(.udid)\t\(.name)\t\(.version | map(tostring) | join("."))" end')

if [ -z "$selection" ]; then
  echo "::error::No available iPhone simulator on this runner"
  xcrun simctl list devices available
  exit 1
fi

IFS=$'\t' read -r udid name version <<< "$selection"

echo "Using simulator: $name (iOS $version) [$udid]"
xcodebuild -version

if [ -n "${GITHUB_ENV:-}" ]; then
  echo "SIMULATOR_UDID=$udid" >> "$GITHUB_ENV"
fi
