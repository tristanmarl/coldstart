# Changelog

## 0.3.0
- **Streaks allow days off.** The streak still counts the days with a session, but a missed day no longer ends it: it goes on as long as every week (Monday to Sunday) has sessions on enough different days. The weekly goal is 3 days by default. Dots under the streak on Home show the running week and turn green when the goal is reached. The week a streak starts in needs no more days than were left in it.
- **Existing streaks go on.** After the update the same number is shown and counts on. The new rule never gives a lower streak than the old one, so showering every day works as before.
- **Settings on the watch.** Hold UP on Home now opens Settings with the session type (preselected) and the weekly goal (1 to 7 days): UP/DOWN select, START changes, BACK returns. Before, hold UP switched the type directly.
- **Fixed: START and UP could stop working** when the watch had been running for about 25 days without a restart (the system timer turns negative then).
- **Failures are shown.** If saving, discarding or resuming fails, the Paused menu says so instead of not reacting; the session stays paused.
- A session saved while the watch's date was wrong (far in the future) no longer blocks the streak afterwards.
- Home: more space between the lines at the top; "No sessions yet" keeps clear of the DOWN marker.

## 0.2.2
- **Simpler way to finish.** START pauses and opens a Paused menu: Resume (preselected), Save, Discard. BACK resumes, so nothing ends by accident. Save stores the activity immediately and shows a "Saved" screen with the duration, target result and MIN / AVG / MAX heart rate; any key goes Home. Discard asks "Discard session?" with No preselected.
- The old summary with its save/discard keys and the "too short" prompt are gone. Short sessions can be saved from the menu; a session cut off by the app stopping is still saved (or discarded under 10 s).
- The 800 ms START guard covers the press that opened the menu, so a double press cannot resume or save by accident.

## 0.2.1
- **START pauses instead of ending.** An accidental press no longer ends the session. START pauses (time freezes, the Garmin activity timer stops, no vibrations); on the Paused screen START resumes and BACK finishes to the summary. Paused time is not counted in the duration, and the 30 s pulses and the target alert continue from the active time (an already reached target does not fire again). A short vibration confirms pause and resume.
- **Readable heart rate:** a large white number with a small heart icon replaces the "HR 71" text ("--" when there is none).
- **Breathing cue:** throughout a session the top line shows "Breathe in" (4 s) and "Breathe out" (6 s) to help through the cold-shock gasp. Visual only, no vibration.
- **Simpler session screen:** the big time and the heart rate, no target line. Before the target the big number counts down; from the target on it shows the total time. It stays blue throughout (green for 5 s at the target).
- Home: the three-dot marker next to the LIGHT button is gone; "Hold UP to switch" is written on Home instead.

## 0.2.0
- **Cold plunges.** ColdStart now has two session types, Cold Shower and Cold Plunge. Hold UP on Home to switch; the choice is remembered, shown at the top of Home, and becomes the name of the Garmin activity. The streak and "Last" count both types together.
- Wording is neutral for both ("Discard session?", "No sessions yet"). Hold UP does nothing during a session or on the summary, and the summary no longer opens the discard prompt from the menu key (BACK does).
- README notes that optical heart rate is unreliable under water.

## 0.1.3
- **Target alert reworked.** The target now gives a single 1 s vibration at full strength, then a second 1 s vibration 2 s later. The tone plays with the second one, so it can't cut the first short. 0.1.2's three-part pattern with pauses gave no vibration on a Forerunner 965.
- **Stronger 30 s pulses:** 300 ms at full strength (was 200 ms at 60 %).
- **"Target!" cue:** for 5 s after the target, the ring and time turn green and "Target!" shows.
- **Summary heart rate in labelled columns:** MIN, AVG and MAX, with "HR bpm" underneath.
- README notes that Do Not Disturb can silence app vibrations.

## 0.1.2
- **Touch is ignored.** Every screen now reads the physical buttons directly. In 0.1.1, a tap on a touchscreen watch could start or stop a shower.
- Shorter discard-prompt hint ("START ok · BACK no") so it fits the round screen.

## 0.1.1
- **Crash recovery.** A shower in progress is saved every 30 s. If the app dies mid-shower, the next launch keeps the streak day and the last duration and shows "Recovered m:ss". The Garmin activity itself can't be recovered.
- **Steadier timer.** It no longer jumps if the watch syncs its clock mid-shower.
- **Heart rate simplified** to min, avg and max. The cold-shock response and HRV were removed.
- **New app icon:** an ice-blue snowflake with a green start badge, with a 40 px version for smaller watches.
- Fixes found by the strict compile check.

## 0.1.0
- **First release.** A cold-shower timer for 53 five-button Garmin watches on Connect IQ 5 or later:
  - target countdown, set with UP/DOWN in 15 s steps
  - pulses every 30 s and an alert at the target
  - overtime count after the target
  - Garmin Connect activity (Meditation/Breathing) with heart rate
  - daily streak and the last duration on Home

**Not yet confirmed on a real watch:** the 0.1.3 vibrations, and touch being ignored.
