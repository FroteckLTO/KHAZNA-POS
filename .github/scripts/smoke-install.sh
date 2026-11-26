#!/usr/bin/env bash
set -euo pipefail

apk_path="${1:?APK path required}"
adb wait-for-device
adb logcat -c
adb install -r "$apk_path"
adb shell am start -W -n com.khazna.pos/.MainActivity
sleep 10
adb shell pidof com.khazna.pos
adb shell pm path com.khazna.pos
adb logcat -d > artifacts/device-logcat.txt
adb shell uiautomator dump /sdcard/khazna-window.xml
adb pull /sdcard/khazna-window.xml artifacts/device-window.xml
adb exec-out screencap -p > artifacts/device-screen.png
if grep -E 'FATAL EXCEPTION|Fatal signal|Unable to start activity|Uncaught (TypeError|ReferenceError|Error)' artifacts/device-logcat.txt; then
  echo 'Application failed during startup.' >&2
  exit 1
fi
grep -q 'com.khazna.pos' artifacts/device-window.xml
echo 'APK installed and application remained running after launch.'
