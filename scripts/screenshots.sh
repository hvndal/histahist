#!/bin/bash
# Takes screenshots of the debug build in an iPhone simulator. Usage: screenshots.sh <app> <out-dir>
set -euo pipefail
app=$1 out=$2 id=com.example.histaclock
mkdir -p "$out"
udid=$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d for r, ds in sorted(json.load(sys.stdin)["devices"].items()) if "iOS" in r
         for d in ds if d["name"].startswith("iPhone")]
pro = [d for d in found if d["name"].endswith(" Pro")]
print((pro or found)[-1]["udid"])')
xcrun simctl boot "$udid"
xcrun simctl bootstatus "$udid" -b
xcrun simctl status_bar "$udid" override --time 9:41 --batteryState charged --batteryLevel 100
xcrun simctl install "$udid" "$app"

shot() { # name screen language locale appearance
  xcrun simctl ui "$udid" appearance "$5"
  xcrun simctl terminate "$udid" $id 2>/dev/null || true
  xcrun simctl launch "$udid" $id -demoScreen "$2" -AppleLanguages "($3)" -AppleLocale "$4"
  sleep 20
  xcrun simctl io "$udid" screenshot --type=jpeg "$out/$1.jpg"
}

# The first launch on a fresh simulator is slow, so warm it up.
xcrun simctl launch "$udid" $id && sleep 30

for screen in onboarding fridge dish batch checkin hunch foods settings; do
  shot "en-$screen" "$screen" en en_US light
done
for screen in onboarding fridge checkin; do
  shot "dark-$screen" "$screen" en en_US dark
done
for screen in onboarding fridge batch hunch; do
  shot "de-$screen" "$screen" de de_DE light
done
shot ja-fridge fridge ja ja_JP light

# A short recording, so movement can be reviewed too.
video() { # name screen
  xcrun simctl ui "$udid" appearance light
  xcrun simctl terminate "$udid" $id 2>/dev/null || true
  xcrun simctl io "$udid" recordVideo --codec=h264 "$out/$1.mp4" &
  local recorder=$!
  sleep 3
  xcrun simctl launch "$udid" $id -demoScreen "$2" -AppleLanguages "(en)" -AppleLocale en_US
  sleep 12
  kill -INT $recorder
  wait $recorder || true
}
video motion-fridge fridge
video motion-checkin checkin
shot ja-hunch hunch ja ja_JP light
shot pl-fridge fridge pl pl_PL light
shot es-419-fridge fridge es-419 es_MX light
