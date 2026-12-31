# ColdStart

[![Lint](https://github.com/tristanmarl/coldstart/actions/workflows/lint.yml/badge.svg?branch=main)](https://github.com/tristanmarl/coldstart/actions/workflows/lint.yml)

<img src="docs/store/icon-500.png" width="96" align="right" alt="ColdStart icon">

ColdStart is a Garmin Connect IQ watch app that times cold showers and cold plunges and saves each one as a Garmin activity (named "Cold Shower" or "Cold Plunge") (Meditation / Breathing, falling back to Generic). It targets 53 five-button Connect IQ 5+ watches (see `manifest.xml`), developed against the Forerunner 965 simulator. Touch is ignored everywhere, so water on the screen cannot start, stop, save or discard anything.

![Home](docs/screenshots/fr965-home.png) ![Session](docs/screenshots/fr965-shower.png) ![After target](docs/screenshots/fr965-shower-after-target.png) ![Paused](docs/screenshots/fr965-paused-resume.png) ![Saved](docs/screenshots/fr965-saved.png)

**Store text:** Time your cold showers and cold plunges. Set a target, count down (then overtime), feel a pulse every 30 s and a long buzz at the target, and save each session as a Garmin activity with heart rate. Keeps a streak that allows days off (you set the weekly goal) and your last time. Made for wet hands: button-only, touch is ignored, so water and wet fingers can not trigger anything.

## Usage

- **Home:** the session type (Cold Shower or Cold Plunge) at the top, target time in the middle (default 2:00), the current streak and the dots of the running week above, the last saved shower below. UP/DOWN change the target in 15 s steps (0:15 to 15:00, remembered), START begins, BACK exits. **Hold UP** opens the settings (written under the last time). The type is the name of the Garmin activity and is fixed once a session starts; streak and "Last" count both types together.
- **Session:** the screen shows the big time and the heart rate, and a calm breathing cue above them for the whole session ("Breathe in" 4 s, "Breathe out" 6 s) to get through the cold-shock gasp. Before the target the big number counts down; from the target on it shows the total time, still in blue (green for 5 s after the target). A ring shows progress and the heart rate is the large number with a heart below. The watch pulses every 30 s (300 ms), and at the target vibrates for 1 s, then 2 s later vibrates again for 1 s with a tone where the watch has a beeper. Garmin's "Do Not Disturb" can suppress app vibrations and tones, so turn it off for sessions. The backlight is kept on where supported.
- **Pause and finish:** START during a session pauses it (short vibration): the time freezes, the Garmin activity timer stops and nothing vibrates. A key-only menu follows: **Resume** (preselected), **Save**, **Discard**. UP/DOWN move (wrapping), START confirms, BACK = Resume, so an accidental press never ends a session. Resume continues from where it was (paused time is not counted, and a target already reached does not fire again). Save stores the activity right away (even a very short one) and shows a "Saved" screen with the duration, target hit or missed and MIN / AVG / MAX heart rate; START or BACK returns to Home. Discard asks "Discard session?" (No is preselected; BACK = No) and then returns to Home. BACK is ignored while a session runs. If the app is stopped while running or paused, the session is saved as it is (discarded when under 10 s).

The activity is saved with duration and heart rate (Garmin Connect shows min, max and average HR natively) plus one custom session field, `target_s`. The Summary shows MIN, AVG and MAX heart rate in three labelled columns and hides them when no heart rate was measured.

**If Garmin Connect does not show "Cold Shower":** the app always passes the name "Cold Shower" or "Cold Plunge", but Garmin Connect can title activities by type instead. In the Garmin Connect web [display preferences](https://connect.garmin.com/modern/settings/displayPreferences), set *Activity Name* to *Location & Device Activity Name*. It applies to activities synced afterwards; older ones can be renamed by hand. The activity type itself stays Meditation, because Garmin has no cold exposure type.

**Settings** (hold UP on Home, on the watch only): *Session* switches between Cold Shower and Cold Plunge, *Weekly goal* sets 1 to 7 days (default 3). UP/DOWN select, START changes, BACK returns. Both are remembered.

The streak counts the local calendar days with at least one saved session. Days off are fine as long as every finished week (Monday to Sunday) has sessions on as many different days as the weekly goal; the running week never ends a streak. The week a streak starts in needs no more days than were left in it. A lower goal helps at once, a higher one counts from the next week. If a week misses the goal, days in a row up to yesterday go on as the new streak, so the number is never lower than a plain daily streak. Streaks from 0.2.2 and older keep their number. Only the streak with the counts it needs and the last duration are stored, in `Application.Storage`.

## Install (sideload)

Build a `.prg` (see CLAUDE.md) or take one from a release, connect the watch over USB and copy it to `GARMIN/APPS/` on the watch. A build is signed with the developer key, so updating an installed copy needs a build signed with the same key.

## Limitations

- Optical heart rate is unreliable under water, so heart rate in a cold plunge (and often in a shower) may be patchy or missing; the HR columns are hidden when nothing valid was measured.
- Hold UP is read as a long UP press (or the firmware's menu key); it is unverified on a physical watch.

- Heart-rate values need an optical HR reading and may be empty or noisy in water.
- Only simulator results exist so far; physical-watch checks are listed in `docs/DEVICE_TESTS.md`.
- Layouts were checked on fr965 and fr255s only.
- If the app crashes or is killed mid-shower the FIT activity is lost (it cannot be recovered). The streak day and last duration are credited from a checkpoint written every 30 s on the next launch (shown as "Recovered m:ss"), if the shower lasted at least 10 s.
- No phone sync or settings: no `Communications` permission.

## License

[GNU AGPL v3.0](LICENSE) © 2026 Tristan Marl
