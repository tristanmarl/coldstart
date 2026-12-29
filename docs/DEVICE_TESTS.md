# Device and simulator evidence

Simulator checks are not hardware acceptance; marks are upgraded only from recorded device results.

## Simulator (0.1.1)

- [x] Unit tests: `PASSED (passed=11, failed=0, errors=0)` in the fr965 simulator (`scripts/test.sh`).
- [x] Build: `fr965` and `fr255s` compile without errors or warnings; all 53 manifest products compile.
- [x] Layout screenshots of Home, Shower and Summary on fr965 (`docs/screenshots/`, taken with fixed debug data in a temporary build; the fr255s shots from 0.1.0 were removed as stale): content balanced top to bottom, nothing clipped, button hints at the edge.
- [x] Strict typecheck `monkeyc -l 3` builds clean for fr965 and fr255s.
- [ ] Not exercised in the simulator: real HR, beat intervals, vibration, saving a FIT activity, keys.

## Touch bug in 0.1.1 (user report, physical FR965)

0.1.1 consumed `onTap`, `onSwipe`, `onFlick`, `onDrag`, `onHold` and `onRelease`, but on the user's FR965 touch still triggered actions (unusable in the shower): the firmware evidently delivers behaviours (`onSelect`, `onBack`, `onNextPage`, ...) from touch without going through those callbacks. The first 0.1.2 attempt (commit 7c1505f: behaviour callbacks as no-ops on a `BehaviorDelegate`, actions in `onKey`) broke the physical buttons in the simulator, because on a `BehaviorDelegate` the buttons arrive only as behaviours. The fix makes `KeyDelegate` an `InputDelegate`, where taps reach only `onTap` and the buttons reach `onKey`. The simulator reproduces the 0.1.1 bug (a mouse click on Home starts a shower) and shows the fixed 0.1.2 ignoring clicks and drags on Home and Shower while the drawn buttons work: UP changes the target, START starts, a tap and a swipe during the shower do nothing, START stops, BACK opens the discard prompt, BACK closes it, START saves (Home shows "Saved" and the last duration), BACK on Home exits the app (checked 2026-10-30 with injected mouse events on the fr965 simulator). This is not a device result.

- [ ] **PENDING** (0.1.2, FR965) Touch really ignored on the watch: tap, long-press and swipe on Home, Shower, Summary and the discard choice do nothing; the five physical keys still work as listed below (START, BACK, UP, DOWN, hold UP does nothing). LIGHT keeps its firmware behaviour.
- [ ] **PENDING** (0.1.2) Physical keys reach `onKey` with one action per press (no double action from press/release), including BACK on Home exiting the app. Verified only in the simulator by clicking the drawn buttons.

## Target vibration (user report, physical FR965)

- [x] **FAILED** (0.1.2, user report) No vibration was felt when the target was reached. The schedule logic was unit-tested but the target alert used a multi-profile pattern (3 pulses with pauses) and the 30 s pulses 60 % strength. Details (2026-10-31): a 15 s target, Do Not Disturb and sleep mode off; nothing at the target, and the shower was too short to reach a 30 s pulse, so no vibration of any kind was observed. Working theory: the pattern's 0 % pause profiles made `Attention.vibrate` throw, and the `try/catch` swallowed it (0.1.3 uses single profiles only).
- [ ] **PENDING** (0.1.3) Target alert: 1 s full-strength vibration, repeat 2 s later with a tone on watches with a beeper (tone moved off the first vibration in 0.1.3), green "Target!" screen for 5 s; 30 s pulses (300 ms, full strength) are felt in the shower; also with the target off the 30 s grid (e.g. 2:15). Check with Do Not Disturb on and off (DND can suppress app vibrations).
- [ ] **PENDING** (0.1.3) Summary heart-rate columns (MIN / AVG / MAX, "HR bpm") are readable and clear of the START/BACK markers on the FR965; simulator screenshots on fr965 and fr255s are in `docs/screenshots/`.

## 0.3.0 (streak with weekly goal, Settings screen)

- [x] Unit tests (fr965 simulator, 2026-12-29): `PASSED (passed=30, failed=0, errors=0)`, including daily streaks at every starting weekday, the update from 0.2.2 data, goal changes, the timer rollover and the Settings keys.
- [x] The old and the new streak rule were compared outside the app over every pattern of 14 days (goals 1, 3, 5, 7, every starting weekday): the new streak is never lower, also when the update happens in between.
- [x] Layout on fr965 and fr255s (harness build with fixed data): Home with 0, 12 and 128 days and 3 or 7 dots, Settings, and "Can't save" on the Paused menu.
- [ ] **PENDING** (FR965) Updating from 0.2.2 keeps the streak number on Home, and the next session adds one.
- [ ] **PENDING** (FR965) Hold UP opens Settings with Session selected (the release does not move the selection); START changes the type and the goal; BACK returns; both are kept after a restart of the app.
- [ ] **PENDING** START and UP still work when the watch has been on for more than 25 days (timer rollover; covered by a unit test only).

## 0.2.2 (Paused menu: Resume / Save / Discard)

- [x] Unit tests: menu selection wrap, defaults (Resume, No), BACK consumed without ending anything, touch ignored by the new delegates. Layout screenshots of the Paused menu (each item selected), the discard confirmation and the Saved screen on fr965 and fr255s are in `docs/screenshots/` (harness builds with fixed values).
- [ ] **NOT DONE** Click-through in the simulator: the front application was Firefox, not the simulator, and raising the simulator did not work, so no clicks were injected.
- [ ] **PENDING** (FR965) START pauses and the Paused menu opens with Resume selected; a double press of START does not resume or save; UP/DOWN wrap; BACK resumes.
- [ ] **PENDING** (FR965) Save stores the activity at once (also a session under 10 s) and the Saved screen shows duration, target result and MIN/AVG/MAX HR; START and BACK both go Home; the activity timer and Garmin Connect show the active (unpaused) time.
- [ ] **PENDING** (FR965) Discard shows "Discard session?" with No preselected; BACK/No returns to the menu, Yes returns Home with "Discarded" and nothing is stored.
- [ ] **PENDING** Touch ignored on the Paused menu, discard confirmation and Saved screens; the app stopping while paused or in the menu saves the session.

## 0.2.1 (pause, readable HR, target line)

- [x] Simulator (fr965, harness timer driving the app, 2026-10-31): start, pause at 3 s, resume, pause at 7 s active, finish: the summary showed 0:07 after 13 s of wall time (events logged P3 R3 P7 F7), so paused time is excluded. Screenshots of Shower before and after the target and of Paused on fr965 and fr255s are in `docs/screenshots/`.
- [ ] **NOT DONE** Clicking the drawn buttons through pause, resume, pause and BACK on the fr965 simulator could not be completed: other windows covered the simulator and the injected clicks did not reach it.
- [ ] **PENDING** (FR965) Heart rate is legible on a wet watch in the shower (large white number, heart icon).
- [ ] **PENDING** (FR965) START pauses, the Garmin activity timer is paused (check the saved activity's elapsed time and Connect), START resumes with the time continuing, BACK on Paused goes to the summary; a target already reached does not buzz again after a resume; pause and resume give one short vibration; no vibrations while paused.
- [ ] **PENDING** (FR965) The total time after the target and the "Target m:ss" line are readable; the "Hold UP to switch" text on Home is clear and the LIGHT button no longer looks like it has a function.

## Cold plunge (0.2.0)

- [x] Simulator (fr965, 2026-10-31, injected mouse events on the drawn UP button): a short UP changes the target exactly once; a 1.5 s hold toggles Cold Shower / Cold Plunge without changing the target; the type is remembered after relaunch; hold UP during a session and on the summary does nothing. The simulator reports a hold as a `KEY_UP` action at release after the press time, not as `KEY_MENU`, so the timing path is what was exercised.
- [ ] **PENDING** (FR965) Hold UP is recognised on the watch (as `KEY_MENU` or as a long UP press) exactly once, without also changing the target; a short UP still changes the target once. (It opens Settings since 0.3.0; before, it switched the type.)
- [x] (FR965, software 29.05, activity of 2026-11-06, app version not recorded) Garmin Connect web shows the title "Cold Shower" for a shower, with the account's *Activity Name* preference on *Location & Device Activity Name* (the other settings were not tried). The type is shown as "Meditation"; the user reports "Other" / "Meditation" on the watch itself.
- [ ] **PENDING** (FR965) Garmin Connect shows the activity name "Cold Plunge" for a plunge.
- [ ] **PENDING** Heart rate in a cold plunge: optical HR may be patchy underwater; the summary hides the HR columns when nothing valid was measured.

## Pending physical-watch checks (FR965)

- [ ] **PENDING** (0.1.1) Crash recovery: kill the app (or pull the battery path via a forced restart) during a shower of 30 s or more; on the next launch Home shows "Recovered m:ss", the streak day and "Last" are credited from the checkpoint, and no FIT activity exists for it. A kill within the first 10 s credits nothing.
- [ ] **PENDING** (0.1.1) Elapsed time survives a phone/clock sync mid-shower without jumping; no checkpoint write lands in a vibrating second (no crash at 30 s pulses or at the target).

- [ ] **PENDING** Touch ignored during the shower: tapping, swiping, long-pressing and wiping the screen with a wet finger on Home, Shower, Summary and the discard choice never starts, stops, saves, discards or changes the target.
- [ ] **PENDING** Keys: UP/DOWN change the target in 15 s steps and it is remembered after relaunch; START begins, START stops; a second START within 800 ms is ignored; BACK is ignored during the shower and exits on Home.
- [ ] **PENDING** Countdown reaches 0:00, then shows the total time in blue (0.2.1; earlier versions showed orange `+m:ss`); 30 s pulses; long vibration at the target (also with targets not on the 30 s grid).
- [ ] **PENDING** (0.2.1) Breathing cue: "Breathe in" / "Breathe out" (4 s / 6 s) shows on the session screen for the whole session (active time) and is readable on a wet watch. Simulator: fits on fr965 and fr255s (harness screenshot, 2026-10-31).
- [x] (FR965, activity of 2026-11-06) Saved activity appears in Garmin Connect as Meditation with duration and heart rate (average and maximum shown).
- [ ] **PENDING** Fallback to Generic if the sport is rejected.
- [ ] **PENDING** FIT field `target_s` is present and Connect shows min/max/avg heart rate natively.
- [ ] **PENDING** Summary "HR min · avg · max" matches Garmin Connect for the saved activity; it is hidden when no HR was measured; `Sensor.getInfo()` fallback delivers HR if `Activity.getActivityInfo()` does not.
- [ ] **PENDING** Launcher icon is readable on a 65 px device (fr965) and on a 40 px device (fr255s, per-device 40 px variant).
- [ ] **PENDING** Streak across midnight and "Last m:ss" after saving; days off keep the streak while the weekly goal is met.
- [ ] **PENDING** Summary: showers under 10 s offer discard by default; BACK asks before discarding; stopping the app mid-shower saves the activity.
- [ ] **PENDING** Backlight stays on during the shower; no crash or watchdog at the vibration tick (no storage writes there).
- [ ] **PENDING** Layout on other watches (small MIP screens beyond fr255s) and button hint positions on watches other than fr965.
