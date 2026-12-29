import Toybox.Lang;
import Toybox.Test;

function check(logger as Test.Logger, condition as Boolean, message as String) as Boolean {
    if (!condition) {
        logger.error(message);
        return false;
    }
    return true;
}

// 2026-01-05 is a Monday; day index below is computed from the calendar, not hard-coded guesses.
const D_MON = 20458;  // 2026-01-05 (Mon)

(:test)
function testTargetClampAndSteps(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.clampTarget(0) == 15, "clamp low");
    ok = ok && check(logger, ColdLogic.clampTarget(5000) == 900, "clamp high");
    ok = ok && check(logger, ColdLogic.clampTarget(120) == 120, "clamp inside");
    ok = ok && check(logger, ColdLogic.stepTarget(120, 1) == 135, "step up");
    ok = ok && check(logger, ColdLogic.stepTarget(120, -1) == 105, "step down");
    ok = ok && check(logger, ColdLogic.stepTarget(15, -1) == 15, "floor at 0:15");
    ok = ok && check(logger, ColdLogic.stepTarget(900, 1) == 900, "ceiling at 15:00");
    ok = ok && check(logger, ColdLogic.stepTarget(100, 1) == 105, "odd value snaps up");
    ok = ok && check(logger, ColdLogic.stepTarget(100, -1) == 90, "odd value snaps down");
    ok = ok && check(logger, ColdLogic.stepTarget(0, 1) == 30, "bad stored value is clamped first");
    return ok;
}

(:test)
function testCountdownFormatting(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.formatClock(0).equals("0:00"), "zero");
    ok = ok && check(logger, ColdLogic.formatClock(125).equals("2:05"), "125 s");
    ok = ok && check(logger, ColdLogic.formatClock(900).equals("15:00"), "15 min");
    ok = ok && check(logger, ColdLogic.progress(60, 120) == 0.5, "half progress");
    ok = ok && check(logger, ColdLogic.progress(500, 120) == 1.0, "progress clamps");
    return ok;
}

(:test)
function testVibrationSchedule(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.vibeAt(0, 120) == ColdLogic.VIBE_NONE, "nothing at 0");
    ok = ok && check(logger, ColdLogic.vibeAt(29, 120) == ColdLogic.VIBE_NONE, "nothing at 29");
    ok = ok && check(logger, ColdLogic.vibeAt(30, 120) == ColdLogic.VIBE_PULSE, "pulse at 30");
    ok = ok && check(logger, ColdLogic.vibeAt(90, 120) == ColdLogic.VIBE_PULSE, "pulse at 90");
    ok = ok && check(logger, ColdLogic.vibeAt(120, 120) == ColdLogic.VIBE_TARGET, "long at target");
    ok = ok && check(logger, ColdLogic.vibeAt(150, 120) == ColdLogic.VIBE_PULSE, "pulse in overtime");
    ok = ok && check(logger, ColdLogic.vibeAt(45, 45) == ColdLogic.VIBE_TARGET, "target off the 30 s grid");
    ok = ok && check(logger, ColdLogic.vibeAt(60, 45) == ColdLogic.VIBE_PULSE, "pulse after odd target");
    ok = ok && check(logger, ColdLogic.vibeBetween(28, 29, 120) == ColdLogic.VIBE_NONE, "tick without event");
    ok = ok && check(logger, ColdLogic.vibeBetween(29, 30, 120) == ColdLogic.VIBE_PULSE, "tick onto 30");
    ok = ok && check(logger, ColdLogic.vibeBetween(118, 121, 120) == ColdLogic.VIBE_TARGET, "late tick keeps the target alert");
    ok = ok && check(logger, ColdLogic.vibeBetween(119, 120, 15) == ColdLogic.VIBE_PULSE, "pulse, target long passed");
    var count = 0;
    for (var s = 1; s <= 300; s++) {
        if (ColdLogic.vibeAt(s, 120) != ColdLogic.VIBE_NONE) {
            count++;
        }
    }
    ok = ok && check(logger, count == 10, "10 events in 300 s");
    return ok;
}

(:test)
function testCalendar(logger as Test.Logger) as Boolean {
    // Local midnight: 23:30 and 00:30 local fall on different days.
    var offset = 7200;
    var lateUtc = (D_MON * 86400) - offset + 23 * 3600 + 1800;
    var ok = check(logger, ColdLogic.dayIndex(lateUtc, offset) == D_MON, "23:30 local");
    ok = ok && check(logger, ColdLogic.dayIndex(lateUtc + 3600, offset) == D_MON + 1, "00:30 local next day");
    ok = ok && check(logger, ColdLogic.dayIndex(0, 0) == 0, "epoch is day 0");
    ok = ok && check(logger, ColdLogic.dayIndex(-1, 0) == -1, "floor for negative times");
    return ok;
}

// Records one session of 90 s on each day offset from Monday 2026-01-05.
function recordDays(stats as Dictionary, offsets as Array<Number>, goal as Number) as Dictionary {
    for (var i = 0; i < offsets.size(); i++) {
        stats = ColdLogic.recordShower(stats, D_MON + offsets[i], 90, goal);
    }
    return stats;
}

function streakOn(stats as Dictionary, offset as Number, goal as Number) as Number {
    return ColdLogic.currentStreak(stats, D_MON + offset, goal);
}

(:test)
function testWeekIndex(logger as Test.Logger) as Boolean {
    var week = ColdLogic.weekIndex(D_MON);
    var ok = check(logger, ColdLogic.weekIndex(D_MON + 6) == week, "Sunday is in Monday's week");
    ok = ok && check(logger, ColdLogic.weekIndex(D_MON + 7) == week + 1, "next Monday starts a week");
    ok = ok && check(logger, ColdLogic.weekIndex(D_MON - 1) == week - 1, "Sunday before is the previous week");
    ok = ok && check(logger, ColdLogic.daysLeftInWeek(D_MON) == 7, "Monday has 7 days left");
    ok = ok && check(logger, ColdLogic.daysLeftInWeek(D_MON + 6) == 1, "Sunday has 1 day left");
    return ok;
}

(:test)
function testStreakWithDaysOff(logger as Test.Logger) as Boolean {
    var s = ColdLogic.emptyStats();
    var ok = check(logger, streakOn(s, 0, 3) == 0, "empty streak");
    ok = ok && check(logger, ColdLogic.daysThisWeek(s, D_MON) == 0, "empty week");
    s = recordDays(s, [0, 0, 2] as Array<Number>, 3);
    ok = ok && check(logger, ColdLogic.daysThisWeek(s, D_MON + 2) == 2, "two sessions on one day are one day");
    ok = ok && check(logger, streakOn(s, 5, 3) == 2, "days off keep the streak");
    s = recordDays(s, [6] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(s, 13, 3) == 3, "goal met: kept through the whole next week");
    ok = ok && check(logger, ColdLogic.daysThisWeek(s, D_MON + 7) == 0, "new week starts empty");
    ok = ok && check(logger, streakOn(s, 14, 3) == 0, "a week without a session ends it");
    s = recordDays(s, [8, 9] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(s, 13, 3) == 5, "goes on in the next week");
    ok = ok && check(logger, streakOn(s, 14, 3) == 0, "a finished week below the goal ends it");
    var missed = recordDays(s, [14] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(missed, 14, 3) == 1, "and the next session starts a new one");
    s = recordDays(s, [12, 14] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(s, 14, 3) == 7, "third day saves the week");
    // Monday and Sunday only: below the goal, but Sunday-Monday-Tuesday are days in a row.
    var again = recordDays(ColdLogic.emptyStats(), [0, 6] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(again, 7, 3) == 1, "yesterday still counts after a missed week");
    ok = ok && check(logger, streakOn(again, 8, 3) == 0, "but not the day after");
    again = recordDays(again, [7, 8] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(again, 8, 3) == 3, "the days in a row become the new streak");
    return ok;
}

(:test)
function testStreakFirstWeek(logger as Test.Logger) as Boolean {
    var sunday = recordDays(ColdLogic.emptyStats(), [6] as Array<Number>, 3);
    var ok = check(logger, streakOn(sunday, 7, 3) == 1, "started on Sunday: one day is enough");
    var friday = recordDays(ColdLogic.emptyStats(), [4] as Array<Number>, 5);
    ok = ok && check(logger, streakOn(friday, 7, 5) == 0, "started on Friday: three days needed at goal 5");
    friday = recordDays(friday, [5, 6] as Array<Number>, 5);
    ok = ok && check(logger, streakOn(friday, 7, 5) == 3, "and three are enough");
    friday = recordDays(friday, [7, 8, 9] as Array<Number>, 5);
    ok = ok && check(logger, streakOn(friday, 14, 5) == 0, "the second week needs the full goal");
    return ok;
}

// Showering every day must keep the streak at every goal and starting weekday, as in 0.2.2.
(:test)
function testDailyStreakNeverBreaks(logger as Test.Logger) as Boolean {
    var goals = [1, 3, 7] as Array<Number>;
    for (var g = 0; g < goals.size(); g++) {
        for (var start = 0; start < 7; start++) {
            var s = ColdLogic.emptyStats();
            for (var n = 1; n <= 16; n++) {
                var day = start + n - 1;
                s = recordDays(s, [day] as Array<Number>, goals[g]);
                if (streakOn(s, day, goals[g]) != n || streakOn(s, day + 1, goals[g]) != n) {
                    logger.error("goal " + goals[g] + " start " + start + " day " + n);
                    return false;
                }
            }
        }
    }
    return true;
}

// Update from 0.2.2: every streak that was alive shows the same number and goes on.
(:test)
function testUpgradeKeepsStreaks(logger as Test.Logger) as Boolean {
    var goals = [1, 3, 7] as Array<Number>;
    for (var g = 0; g < goals.size(); g++) {
        for (var last = 21; last < 28; last++) {
            for (var n = 1; n <= 16; n++) {
                var old = {"last" => D_MON + last, "streak" => n, "lastSec" => 154};
                var s = ColdLogic.upgradeStats(old, goals[g]);
                var next = recordDays(s, [last + 1] as Array<Number>, goals[g]);
                var same = streakOn(s, last, goals[g]) == n && streakOn(s, last + 1, goals[g]) == n;
                if (!same || streakOn(next, last + 1, goals[g]) != n + 1) {
                    logger.error("goal " + goals[g] + " last " + last + " streak " + n);
                    return false;
                }
            }
        }
    }
    return true;
}

(:test)
function testUpgradeFormat(logger as Test.Logger) as Boolean {
    var old = {"last" => D_MON + 16, "streak" => 12, "lastSec" => 154};
    var ok = check(logger, ColdLogic.validStats(old as Object?), "old stats are accepted");
    ok = ok && check(logger, !ColdLogic.isUpgraded(old as Object?), "and recognised as old");
    var s = ColdLogic.upgradeStats(old, 3);
    ok = ok && check(logger, ColdLogic.isUpgraded(s as Object?), "upgraded once");
    ok = ok && check(logger, ColdLogic.validStats(s as Object?), "0.2.2 can still read it");
    ok = ok && check(logger, (s["days"] as Number) == 3, "Monday to Wednesday count for the week");
    ok = ok && check(logger, (s["lastSec"] as Number) == 154, "last duration kept");
    var none = ColdLogic.upgradeStats({"last" => -1, "streak" => 0, "lastSec" => 0}, 3);
    ok = ok && check(logger, streakOn(none, 0, 3) == 0, "never used");
    return ok;
}

(:test)
function testStreakLastSession(logger as Test.Logger) as Boolean {
    var s = ColdLogic.recordShower(ColdLogic.emptyStats(), D_MON + 3, 90, 3);
    var ok = check(logger, (s["lastSec"] as Number) == 90, "last duration is stored");
    s = ColdLogic.recordShower(s, D_MON + 3, 135, 3);
    ok = ok && check(logger, (s["lastSec"] as Number) == 135, "last duration follows the newest session");
    // Out-of-order save (clock moved back) keeps the last day and the counts.
    s = ColdLogic.recordShower(s, D_MON + 1, 60, 3);
    ok = ok && check(logger, (s["last"] as Number) == D_MON + 3, "out-of-order keeps the last day");
    ok = ok && check(logger, (s["days"] as Number) == 1 && (s["streak"] as Number) == 1, "and adds no day");
    // The same across a week boundary (Monday, then back to Sunday).
    var m = recordDays(ColdLogic.emptyStats(), [4, 5, 6, 7, 6] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(m, 7, 3) == 4 && (m["days"] as Number) == 1, "back over midnight on Sunday");
    // A session saved while the clock was years ahead must not block counting afterwards.
    var ahead = {"last" => D_MON + 1000, "streak" => 4, "lastSec" => 90, "days" => 1, "need" => 3,
        "run" => 1};
    ahead = recordDays(ahead, [0, 1, 2] as Array<Number>, 3);
    ok = ok && check(logger, (ahead["last"] as Number) == D_MON + 2, "wrong future day is dropped");
    ok = ok && check(logger, streakOn(ahead, 2, 3) == 7, "streak kept and counting again");
    return ok;
}

(:test)
function testWeeklyGoalChange(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.clampGoal(null) == 3, "default goal");
    ok = ok && check(logger, ColdLogic.clampGoal("5") == 3, "wrong type gives the default");
    ok = ok && check(logger, ColdLogic.clampGoal(0) == 1 && ColdLogic.clampGoal(9) == 7, "goal is 1 to 7");
    ok = ok && check(logger, ColdLogic.nextGoal(3) == 4 && ColdLogic.nextGoal(7) == 1, "goal steps and wraps");
    ok = ok && check(logger, ColdLogic.goalText(1).equals("1 day") && ColdLogic.goalText(3).equals("3 days"), "goal text");
    var s = recordDays(ColdLogic.emptyStats(), [0, 1, 2] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(s, 7, 5) == 3, "goal raised after the week: kept");
    var more = recordDays(s, [4] as Array<Number>, 5);
    ok = ok && check(logger, streakOn(more, 7, 5) == 4, "raised within the week: an extra session never breaks it");
    var raised = recordDays(s, [7] as Array<Number>, 5);
    ok = ok && check(logger, streakOn(raised, 7, 5) == 4, "goes on in the next week");
    ok = ok && check(logger, streakOn(raised, 14, 5) == 0, "which needs the new goal");
    var two = recordDays(ColdLogic.emptyStats(), [0, 1] as Array<Number>, 3);
    ok = ok && check(logger, streakOn(two, 7, 3) == 0 && streakOn(two, 7, 2) == 2, "a lower goal helps at once");
    return ok;
}

(:test)
function testStatsValidation(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.validStats(ColdLogic.emptyStats() as Object?), "valid stats");
    ok = ok && check(logger, ColdLogic.isUpgraded(ColdLogic.emptyStats() as Object?), "current format");
    ok = ok && check(logger, !ColdLogic.validStats(null), "null rejected");
    ok = ok && check(logger, !ColdLogic.validStats({"last" => 1} as Object?), "partial rejected");
    ok = ok && check(logger, !ColdLogic.validStats({"last" => "x", "streak" => 1, "lastSec" => 1} as Object?), "wrong type rejected");
    return ok;
}

(:test)
function testHrTracker(logger as Test.Logger) as Boolean {
    var t = new HrTracker();
    var ok = check(logger, t.min == null && t.max == null && t.average() == null, "empty tracker");
    t.add(70);
    t.add(0);
    t.add(null);
    t.add(300);
    t.add(29);
    ok = ok && check(logger, t.min == 70 && t.max == 70 && t.average() == 70, "invalid samples ignored");
    t.add(62);
    t.add(118);
    t.add(30);
    t.add(250);
    ok = ok && check(logger, t.min == 30 && t.max == 250, "30 and 250 are valid bounds");
    var u = new HrTracker();
    u.add(62);
    u.add(75);
    u.add(80);
    ok = ok && check(logger, u.min == 62 && u.max == 80 && u.average() == 72, "min, max, rounded average");
    return ok;
}

(:test)
function testHrColumns(logger as Test.Logger) as Boolean {
    var cols = ColdLogic.hrColumns(62, 74, 118);
    var ok = check(logger, cols != null, "columns present");
    if (cols != null) {
        var c = cols as Array<String>;
        ok = ok && check(logger, c[0].equals("62") && c[1].equals("74") && c[2].equals("118"), "min, avg, max order");
    }
    ok = ok && check(logger, ColdLogic.hrColumns(null, null, null) == null, "hidden without HR");
    ok = ok && check(logger, ColdLogic.validHr(30) && ColdLogic.validHr(250), "valid range");
    ok = ok && check(logger, !ColdLogic.validHr(29) && !ColdLogic.validHr(251) && !ColdLogic.validHr(null), "invalid range");
    return ok;
}

// Runs the per-tick alert decision over a list of elapsed seconds; returns [targets, repeats,
// secondOfRepeat].
function runAlerts(ticks as Array<Number>, target as Number) as Array<Number> {
    var prev = 0;
    var repeatAt = 0;
    var targets = 0;
    var repeats = 0;
    var repeatSec = -1;
    for (var i = 0; i < ticks.size(); i++) {
        var step = ColdLogic.alertStep(prev, ticks[i], target, repeatAt);
        repeatAt = step[1];
        if (step[0] == ColdLogic.VIBE_TARGET) {
            targets++;
        } else if (step[0] == ColdLogic.VIBE_REPEAT) {
            repeats++;
            repeatSec = ticks[i];
        }
        prev = ticks[i];
    }
    return [targets, repeats, repeatSec] as Array<Number>;
}

function everySecond(last as Number) as Array<Number> {
    var out = [] as Array<Number>;
    for (var s = 1; s <= last; s++) {
        out.add(s);
    }
    return out;
}

(:test)
function testTargetAlertFiresOnce(logger as Test.Logger) as Boolean {
    var targets = [120, 135, 45, 30, 15] as Array<Number>;
    var ok = true;
    for (var i = 0; i < targets.size(); i++) {
        var r = runAlerts(everySecond(targets[i] + 40), targets[i]);
        ok = ok && check(logger, r[0] == 1, "one target alert for " + targets[i].toString());
        ok = ok && check(logger, r[1] == 1, "one repeat for " + targets[i].toString());
        ok = ok && check(logger, r[2] == targets[i] + 2, "repeat 2 s later for " + targets[i].toString());
    }
    return ok;
}

(:test)
function testTargetAlertWithSkippedTicks(logger as Test.Logger) as Boolean {
    // Target 135 (not a multiple of 30): ticks skip 134-136, then 137 is late for the repeat.
    var ticks = [100, 133, 137, 138, 150] as Array<Number>;
    var r = runAlerts(ticks, 135);
    var ok = check(logger, r[0] == 1, "late tick still gives one target alert");
    ok = ok && check(logger, r[1] == 1 && r[2] == 150, "repeat fires once, on the first tick at or after +2 s");
    // Target 120 with the target second skipped.
    var r2 = runAlerts([60, 119, 121, 122, 123, 124] as Array<Number>, 120);
    ok = ok && check(logger, r2[0] == 1 && r2[1] == 1 && r2[2] == 123, "multiple of 30, skipped target tick");
    // No alert before the target.
    var r3 = runAlerts(everySecond(100), 120);
    ok = ok && check(logger, r3[0] == 0 && r3[1] == 0, "nothing before the target");
    // No pulse right after the target alert (it would cut the vibration).
    ok = ok && check(logger, ColdLogic.vibeAt(30, 29) == ColdLogic.VIBE_NONE, "pulse at 30 suppressed after target 29");
    ok = ok && check(logger, ColdLogic.vibeAt(60, 29) == ColdLogic.VIBE_PULSE, "pulses resume later");
    ok = ok && check(logger, ColdLogic.justReached(120, 120) && ColdLogic.justReached(124, 120), "Target! shown for 5 s");
    ok = ok && check(logger, !ColdLogic.justReached(119, 120) && !ColdLogic.justReached(125, 120), "and not outside that window");
    return ok;
}

// System.getTimer() rolls over from 2147483647 to -2147483648 about 25 days after a reboot. START,
// UP and holds must keep working then (up to 0.2.2 START was ignored while the timer was negative).
(:test)
function testTimerRollover(logger as Test.Logger) as Boolean {
    var min = -2147483647 - 1;
    var ok = check(logger, !ColdLogic.isWithin(null, min, 800), "first press with a negative timer counts");
    ok = ok && check(logger, !ColdLogic.isWithin(null, 5, 800), "first press right after boot counts");
    ok = ok && check(logger, ColdLogic.isWithin(-5000, -4300, 800), "double press with a negative timer is caught");
    ok = ok && check(logger, !ColdLogic.isWithin(-5000, -4200, 800), "800 ms later it counts");
    ok = ok && check(logger, ColdLogic.isWithin(2147483600, min + 100, 800), "double press across the rollover");
    ok = ok && check(logger, ColdLogic.isLongPress(-5000, -4300), "hold with a negative timer");
    ok = ok && check(logger, ColdLogic.activeSec(0, 2147483600, min + 9953, true) == 10, "session time across the rollover");
    return ok;
}

(:test)
function testCheckpointAndRecoveryCredit(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.checkpointDue(15) && ColdLogic.checkpointDue(45), "due at 15 and 45");
    ok = ok && check(logger, !ColdLogic.checkpointDue(0) && !ColdLogic.checkpointDue(30), "not in a vibration second");
    for (var s = 1; s <= 300; s++) {
        if (ColdLogic.checkpointDue(s) && ColdLogic.vibeAt(s, 120) != ColdLogic.VIBE_NONE) {
            ok = false;
        }
    }
    ok = ok && check(logger, ok, "checkpoint never shares a vibrating second (target 120)");
    var credit = ColdLogic.openCredit([1000, D_MON, 120, 75] as Object?);
    ok = ok && check(logger, credit != null && (credit as Array<Number>)[0] == D_MON, "credits the day");
    ok = ok && check(logger, credit != null && (credit as Array<Number>)[1] == 75, "credits the checkpointed duration");
    ok = ok && check(logger, ColdLogic.openCredit([1000, D_MON, 120, 9] as Object?) == null, "too short is not credited");
    ok = ok && check(logger, ColdLogic.openCredit([1000, D_MON, 120, 10] as Object?) != null, "10 s is credited");
    ok = ok && check(logger, ColdLogic.openCredit(null) == null, "null");
    ok = ok && check(logger, ColdLogic.openCredit([1, 2, 3] as Object?) == null, "wrong size");
    ok = ok && check(logger, ColdLogic.openCredit([1, 2, 3, "x"] as Object?) == null, "wrong type");
    ok = ok && check(logger, ColdLogic.openCredit("open" as Object?) == null, "not an array");
    return ok;
}

(:test)
function testSessionType(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.toggleType(ColdLogic.TYPE_SHOWER) == ColdLogic.TYPE_PLUNGE, "shower to plunge");
    ok = ok && check(logger, ColdLogic.toggleType(ColdLogic.TYPE_PLUNGE) == ColdLogic.TYPE_SHOWER, "plunge to shower");
    ok = ok && check(logger, ColdLogic.validType(1 as Object?) == ColdLogic.TYPE_PLUNGE, "stored plunge");
    ok = ok && check(logger, ColdLogic.validType(0 as Object?) == ColdLogic.TYPE_SHOWER, "stored shower");
    ok = ok && check(logger, ColdLogic.validType(null) == ColdLogic.TYPE_SHOWER, "null gives the default");
    ok = ok && check(logger, ColdLogic.validType(7 as Object?) == ColdLogic.TYPE_SHOWER, "unknown number gives the default");
    ok = ok && check(logger, ColdLogic.validType("plunge" as Object?) == ColdLogic.TYPE_SHOWER, "string gives the default");
    ok = ok && check(logger, ColdLogic.validType([1] as Object?) == ColdLogic.TYPE_SHOWER, "array gives the default");
    ok = ok && check(logger, ColdLogic.typeName(ColdLogic.TYPE_SHOWER).equals("Cold Shower"), "shower name");
    ok = ok && check(logger, ColdLogic.typeName(ColdLogic.TYPE_PLUNGE).equals("Cold Plunge"), "plunge name");
    return ok;
}

(:test)
function testLongPressDecision(logger as Test.Logger) as Boolean {
    var ok = check(logger, !ColdLogic.isLongPress(1000, 1300), "300 ms is a short press");
    ok = ok && check(logger, !ColdLogic.isLongPress(1000, 1699), "699 ms is short");
    ok = ok && check(logger, ColdLogic.isLongPress(1000, 1700), "700 ms is a hold");
    ok = ok && check(logger, ColdLogic.isLongPress(1000, 2500), "1.5 s is a hold");
    ok = ok && check(logger, !ColdLogic.isLongPress(null, 5000), "unseen press start is not a hold");
    return ok;
}

(:test)
function testActiveTimeAcrossPauses(logger as Test.Logger) as Boolean {
    // Run 1000..4000 ms (3 s), pause, run 9000..12000 ms (3 s), pause, run 20000..20500 ms.
    var acc = 0;
    var ok = check(logger, ColdLogic.activeSec(acc, 1000, 4000, true) == 3, "first run counts while running");
    acc = ColdLogic.activeMs(acc, 1000, 4000, true);
    ok = ok && check(logger, ColdLogic.activeSec(acc, 1000, 9000, false) == 3, "frozen while paused");
    ok = ok && check(logger, ColdLogic.activeSec(acc, 9000, 12000, true) == 6, "resume continues from the frozen time");
    acc = ColdLogic.activeMs(acc, 9000, 12000, true);
    ok = ok && check(logger, acc == 6000, "two runs accumulate");
    ok = ok && check(logger, ColdLogic.activeSec(acc, 20000, 20500, true) == 6, "half a second more is still 6 s");
    ok = ok && check(logger, ColdLogic.activeSec(acc, 20000, 21000, true) == 7, "and 7 s a second later");
    ok = ok && check(logger, ColdLogic.activeSec(0, 5000, 4000, true) == 0, "negative run is clamped");
    return ok;
}

(:test)
function testActiveTimeTimerWrap(logger as Test.Logger) as Boolean {
    // System.getTimer() wraps like int32; the difference of the two readings stays right.
    var start = 2147483000;
    var later = start + 1500;
    var ok = check(logger, ColdLogic.runMs(start, later) == 1500, "run across the wrap point");
    ok = ok && check(logger, ColdLogic.activeSec(2000, start, later, true) == 3, "accumulated plus wrapped run");
    return ok;
}

(:test)
function testShowerScreenTexts(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.bigText(0, 120).equals("2:00"), "countdown at the start");
    ok = ok && check(logger, ColdLogic.bigText(119, 120).equals("0:01"), "countdown before the target");
    ok = ok && check(logger, ColdLogic.bigText(120, 120).equals("2:00"), "total at the target");
    ok = ok && check(logger, ColdLogic.bigText(150, 120).equals("2:30"), "total time after the target");
    ok = ok && check(logger, !ColdLogic.targetReached(119, 120) && ColdLogic.targetReached(120, 120), "reached from the target on");
    return ok;
}

(:test)
function testAlertsContinueAfterPause(logger as Test.Logger) as Boolean {
    // Active time simply continues: a reached target does not fire again, a pending one still does.
    var after = ColdLogic.alertStep(121, 122, 120, 0);
    var ok = check(logger, after[0] == ColdLogic.VIBE_NONE, "no second target alert after a resume");
    var before = ColdLogic.alertStep(100, 101, 120, 0);
    ok = ok && check(logger, before[0] == ColdLogic.VIBE_NONE, "nothing yet before the target");
    var hit = ColdLogic.alertStep(119, 120, 120, 0);
    ok = ok && check(logger, hit[0] == ColdLogic.VIBE_TARGET, "target alert still fires after a pause");
    // A pause between the target and its repeat clears the pending repeat (pauseShower resets it).
    var cleared = ColdLogic.alertStep(121, 122, 120, 0);
    ok = ok && check(logger, cleared[0] != ColdLogic.VIBE_REPEAT, "no repeat after a pause");
    return ok;
}

(:test)
function testBreathCue(logger as Test.Logger) as Boolean {
    var start = ColdLogic.breathCue(0);
    var lastIn = ColdLogic.breathCue(3);
    var firstOut = ColdLogic.breathCue(4);
    var lastOut = ColdLogic.breathCue(9);
    var nextIn = ColdLogic.breathCue(10);
    var ok = check(logger, start != null && (start as String).equals("Breathe in"), "starts with in");
    ok = ok && check(logger, lastIn != null && (lastIn as String).equals("Breathe in"), "in lasts 4 s");
    ok = ok && check(logger, firstOut != null && (firstOut as String).equals("Breathe out"), "then out");
    ok = ok && check(logger, lastOut != null && (lastOut as String).equals("Breathe out"), "out lasts 6 s");
    ok = ok && check(logger, nextIn != null && (nextIn as String).equals("Breathe in"), "cycle repeats every 10 s");
    var later = ColdLogic.breathCue(120);
    ok = ok && check(logger, later != null && (later as String).equals("Breathe in"), "kept for the whole session");
    ok = ok && check(logger, ColdLogic.breathCue(-1) == null, "nothing for negative time");
    return ok;
}

(:test)
function testMenuSelection(logger as Test.Logger) as Boolean {
    var ok = check(logger, ColdLogic.MENU_RESUME == 0, "Resume is the first item and the default");
    ok = ok && check(logger, ColdLogic.menuMove(0, 1, 3) == 1 && ColdLogic.menuMove(1, 1, 3) == 2, "DOWN moves down");
    ok = ok && check(logger, ColdLogic.menuMove(2, 1, 3) == 0, "DOWN wraps from the last item");
    ok = ok && check(logger, ColdLogic.menuMove(0, -1, 3) == 2, "UP wraps from the first item");
    ok = ok && check(logger, ColdLogic.menuMove(2, -1, 3) == 1, "UP moves up");
    ok = ok && check(logger, ColdLogic.menuMove(0, 1, 2) == 1 && ColdLogic.menuMove(1, 1, 2) == 0, "two-item confirm toggles");
    ok = ok && check(logger, ColdLogic.CONFIRM_NO == 0, "No is the default of the discard confirmation");
    return ok;
}
