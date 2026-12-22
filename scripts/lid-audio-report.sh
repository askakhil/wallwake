#!/usr/bin/env bash
# Prints what macOS did to the lid, mic, speakers, Bluetooth and sleep over the last N minutes.
# Usage: scripts/lid-audio-report.sh [minutes, default 5]
set -euo pipefail
MIN="${1:-5}"
[[ "$MIN" =~ ^[0-9]+$ ]] || { echo "usage: $0 [minutes]"; exit 1; }

echo "== Now"
system_profiler SPAudioDataType 2>/dev/null | awk '/^        [^ ].*:$/ {name=$0} /Default Input Device: Yes/ {print "input: " name} /Default Output Device: Yes/ {print "output:" name}'
pmset -g | grep SleepDisabled || true
pmset -g batt | head -1

echo "== Timeline, last $MIN min"
/usr/bin/log show --last "${MIN}m" --info --style compact --predicate '
 (process == "loginwindow" AND (eventMessage CONTAINS "Clamshell state changed" OR eventMessage CONTAINS "enqueueLockScreenRequest:completion:] | entered"))
 OR (process == "coreaudiod" AND (eventMessage CONTAINS "IOWorkLoopInit" OR eventMessage CONTAINS "IOWorkLoopDeinit" OR eventMessage CONTAINS "HW_StartIO" OR eventMessage CONTAINS "HW_StopIO" OR eventMessage CONTAINS "StartIO: triggered" OR eventMessage CONTAINS "StopIO: triggered"))
 OR (process == "bluetoothd" AND eventMessage CONTAINS "A2DP streaming to device")
 OR (process == "ControlCenter" AND eventMessage CONTAINS "Active activity attributions changed")
 OR (subsystem == "dev.wallwake.Wallwake" AND (category == "lidmode" OR eventMessage CONTAINS "Power changed"))' 2>/dev/null |
awk '/Clamshell/      {e = /closed=1/ ? "LID CLOSED" : "LID OPEN"}
     /enqueueLock/    {e = "SCREEN LOCKED"}
     /IOWorkLoop(Init|Deinit)/ && (/BuiltInMicrophoneDevice/ || /:input/) {
         m = /BuiltInMicrophoneDevice/ ? "BUILT-IN MIC" : "AIRPODS/BLUETOOTH MIC"
         e = (/Deinit/ ? "app stopped using " : "app started using ") m}
     /HW_StartIO/     {e = "Siri listener on built-in mic: ON"}
     /HW_StopIO/      {e = "Siri listener on built-in mic: OFF"}
     /StartIO: trig/  {e = "Bluetooth audio START"}
     /StopIO: trig/   {e = "Bluetooth audio STOP (an app stopped it)"}
     /A2DP streaming/ {e = / on,|: on/ ? "AirPods stream on" : "AirPods stream off"}
     /attributions/   {e = $0; sub(/.*changed to /, "mic/camera users: ", e)}
     /Power changed/  {e = /AC=true/ ? "PLUGGED IN" : "ON BATTERY"}
     /Lid-closed mode/{e = $0; sub(/.*Lid-closed/, "Wallwake lid-closed", e)}
     e != "" && e != p {print "  " substr($2,1,12) "  " e; p = e} {e = ""}'

echo "== Sleep and display (last 8 events)"
pmset -g log | grep -E "Entering Sleep|Wake from|Display is turned" | tail -8 | cut -c12-120
