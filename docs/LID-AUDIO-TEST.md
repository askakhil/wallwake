# Lid-closed audio test

Question: when the lid closes during a voice call on AirPods, does Bluetooth drop, or does something else break?

## Known so far (logs from one uncontrolled session, on battery)

| Time | Event |
|---|---|
| 0:00 | Claude's call starts on the built-in mic and speakers (AirPods not connected yet) |
| 2:09 | AirPods connect and become the default input and output. Sound moves to them; the call's mic stays on the built-in mic |
| 3:42 to 4:07 | Lid closed. AirPods stay connected and sound keeps streaming |
| 4:16 | The call's mic is released |
| 4:42 | Lid closed. AirPods stay connected; 3.5 s later the app stops playing (reason unknown) |

Bluetooth did not drop on lid close. Apple documents that the built-in mic is cut off in hardware while the lid is shut, so a call still holding that mic goes deaf.
Hypothesis: connect the AirPods **before** starting the call and it survives the lid closing.

## Rules for every run

1. Lid-closed mode on (amber laptop), timer "No limit", "No lock". Quit other call apps.
2. Start a **new** call for each run. Change only what the table says.
3. Lid open: say "one, two, three" and get a reply. Close the lid and wait 5 s.
4. Lid closed: ask "what is two plus two?" Note **heard me?** and **did I hear it?** Keep it closed 60 s, ask again.
5. Open the lid and run `scripts/lid-audio-report.sh 5`. Paste the timeline under the table.

## Runs

| # | Power | AirPods | Call mic (from the report) | Expected | Heard me? | I heard it? |
|---|---|---|---|---|---|---|
| 1 | Plugged in | Off, Mac mic and speakers | Built-in | Mic dead with lid shut | | |
| 2 | Plugged in | Connected **before** the call | AirPods | Works both ways | | |
| 3 | Plugged in | Connected **after** the call starts | Built-in | I hear it, it can't hear me | | |
| 4 | Battery | Connected **before** the call | AirPods | Same as run 2 | | |
| 5 | Battery, "Can lock" | Connected **before** the call | AirPods | Screen locks after about 2 min; does the call survive? (keep it closed 3 min) | | |
| 6 | Battery, phone hotspot | Connected **before** the call | AirPods | Same as run 4 | | |
| 7 | Plugged in, lid-closed mode **off** | Connected **before** the call | AirPods | Mac may sleep and Bluetooth drops (control) | | |

Run 2 against run 3 decides the hypothesis. If run 2 fails too, the cause is in the call app or Bluetooth, and the timeline shows which one stopped first.
