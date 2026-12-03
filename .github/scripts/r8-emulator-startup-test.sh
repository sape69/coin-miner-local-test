
#!/usr/bin/env bash

set +e

APK="emulator-test-output/stelluriini-r8-test.apk"
LOG="emulator-test-output/logcat-startup.txt"
RESULT="emulator-test-output/test-result.txt"

mkdir -p emulator-test-output

echo "Checking APK file..."
if [ ! -s "$APK" ]; then
  echo "ERROR: APK file missing or empty: $APK"
  echo "Files in emulator-test-output:"
  ls -lah emulator-test-output
  exit 1
fi

echo "APK file found:"
ls -lh "$APK"

echo "Waiting for Android emulator..."
adb wait-for-device

echo "Installing APK..."
adb install -r "$APK"
INSTALL_RESULT=$?

echo "APK_INSTALL_EXIT_CODE=$INSTALL_RESULT" | tee "$RESULT"

if [ "$INSTALL_RESULT" -ne 0 ]; then
  adb logcat -d > "$LOG"
  exit 1
fi

echo "Starting Stelluriini..."
adb logcat -c
adb shell am force-stop com.stelluriini.app

adb shell am start -W \
  -n com.stelluriini.app/.MainActivity

START_RESULT=$?

sleep 45

adb logcat -d -v threadtime > "$LOG"

PID=$(adb shell pidof com.stelluriini.app | tr -d '\r')

echo "APP_PID=$PID" | tee -a "$RESULT"
echo "ACTIVITY_START_EXIT_CODE=$START_RESULT" | tee -a "$RESULT"

if [ "$START_RESULT" -ne 0 ] || [ -z "$PID" ]; then
  echo "RESULT=FAIL_APP_PROCESS_NOT_RUNNING" | tee -a "$RESULT"

  grep -n -A 35 -B 10 -E \
    'FATAL EXCEPTION|AndroidRuntime|UnsatisfiedLinkError|ClassNotFoundException|NoClassDefFoundError|Process: com.stelluriini.app' \
    "$LOG" || true

  exit 1
fi

if grep -q -E \
  'FATAL EXCEPTION.*com.stelluriini.app|Process: com.stelluriini.app.*(crashed|died)' \
  "$LOG"; then

  echo "RESULT=FAIL_FATAL_EXCEPTION" | tee -a "$RESULT"

  grep -n -A 35 -B 10 -E \
    'FATAL EXCEPTION|AndroidRuntime|UnsatisfiedLinkError|ClassNotFoundException|NoClassDefFoundError|Process: com.stelluriini.app' \
    "$LOG" || true

  exit 1
fi

echo "RESULT=PASS_APP_PROCESS_RUNNING" | tee -a "$RESULT"
exit 0
