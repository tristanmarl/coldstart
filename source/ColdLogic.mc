import Toybox.Lang;

// Pure logic (no UI, storage or clock access) so the unit tests can cover it.
module ColdLogic {
    const TARGET_MIN = 15;
    const TARGET_MAX = 900;
    const TARGET_STEP = 15;
    const TARGET_DEFAULT = 120;
    const PULSE_EVERY = 30;
    const MIN_SAVE_SEC = 10;
    const DAY_SEC = 86400;
    const HR_MIN = 30;
    const HR_MAX = 250;

    const GOAL_MIN = 1;
    const GOAL_MAX = 7;
    const GOAL_DEFAULT = 3;
    const SETTING_TYPE = 0;
    const SETTING_GOAL = 1;
    const SETTING_COUNT = 2;
    const TYPE_SHOWER = 0;
    const TYPE_PLUNGE = 1;
    const LONG_PRESS_MS = 700;
    const START_GUARD_MS = 800;
    const HOLD_RELEASE_MS = 1500;

    const VIBE_NONE = 0;
    const VIBE_PULSE = 1;
    const VIBE_TARGET = 2;
    const VIBE_REPEAT = 3;
    const ALERT_REPEAT_SEC = 2;
    const ALERT_SHOW_SEC = 5;
    const BREATH_IN_SEC = 4;
    const BREATH_CYCLE_SEC = 10;

    function floorDiv(a as Number, b as Number) as Number {
        var q = a / b;
        if ((a % b != 0) && ((a < 0) != (b < 0))) {
            q -= 1;
        }
        return q;
    }

    // --- Target -------------------------------------------------------------------------------

    function clampTarget(sec as Number) as Number {
        if (sec < TARGET_MIN) {
            return TARGET_MIN;
        }
        return sec > TARGET_MAX ? TARGET_MAX : sec;
    }

    // One UP (direction > 0) or DOWN (direction < 0) step; odd stored values snap to the grid.
    function stepTarget(sec as Number, direction as Number) as Number {
        var base = clampTarget(sec);
        var rest = base % TARGET_STEP;
        var result = base;
        if (direction > 0) {
            result = base - rest + TARGET_STEP;
        } else if (direction < 0) {
            result = rest == 0 ? base - TARGET_STEP : base - rest;
        }
        return clampTarget(result);
    }

    // --- Formatting ---------------------------------------------------------------------------

    function formatClock(sec as Number) as String {
        var s = sec < 0 ? 0 : sec;
        return (s / 60).toString() + ":" + (s % 60).format("%02d");
    }

    // 0.0 .. 1.0 progress toward the target.
    function progress(elapsed as Number, target as Number) as Float {
        if (target <= 0 || elapsed <= 0) {
            return 0.0;
        }
        if (elapsed >= target) {
            return 1.0;
        }
        return elapsed.toFloat() / target.toFloat();
    }

    // --- Vibration schedule -------------------------------------------------------------------

    // Vibration due at exactly this elapsed second: a pulse every 30 s, a long one at the target.
    function vibeAt(sec as Number, target as Number) as Number {
        if (sec <= 0) {
            return VIBE_NONE;
        }
        if (sec == target) {
            return VIBE_TARGET;
        }
        // A pulse right after the target alert would cut its 1 s vibration short.
        if (sec > target && sec - target < ALERT_REPEAT_SEC + 1) {
            return VIBE_NONE;
        }
        return (sec % PULSE_EVERY == 0) ? VIBE_PULSE : VIBE_NONE;
    }

    // One vibration decision per tick: returns [kind, repeatAt]. The target alert fires once and
    // schedules a second identical one ALERT_REPEAT_SEC later (repeatAt, 0 = none) from a later
    // tick, so no timer is needed. Late ticks cannot lose or duplicate either alert.
    function alertStep(previous as Number, now as Number, target as Number,
                       repeatAt as Number) as Array<Number> {
        var kind = vibeBetween(previous, now, target);
        if (kind == VIBE_TARGET) {
            return [VIBE_TARGET, now + ALERT_REPEAT_SEC] as Array<Number>;
        }
        if (repeatAt > 0 && now >= repeatAt) {
            return [VIBE_REPEAT, 0] as Array<Number>;
        }
        return [kind, repeatAt] as Array<Number>;
    }

    // The Shower screen flashes "Target!" for the first few seconds after the target.
    function justReached(elapsed as Number, target as Number) as Boolean {
        return elapsed >= target && elapsed - target < ALERT_SHOW_SEC;
    }

    // Calm-breathing cue against the cold-shock gasp: "Breathe in" for 4 s, "Breathe out" for
    // 6 s, for the whole session (active time). Visual only (no vibration).
    function breathCue(elapsed as Number) as String? {
        if (elapsed < 0) {
            return null;
        }
        return elapsed % BREATH_CYCLE_SEC < BREATH_IN_SEC ? "Breathe in" : "Breathe out";
    }

    // Strongest vibration due in the seconds after `previous` up to and including `now`, so a
    // late tick does not lose the target alert. Looks back at most 60 s.
    function vibeBetween(previous as Number, now as Number, target as Number) as Number {
        var from = previous + 1;
        if (now - from > 60) {
            from = now - 60;
        }
        var result = VIBE_NONE;
        for (var s = from; s <= now; s++) {
            var kind = vibeAt(s, target);
            if (kind > result) {
                result = kind;
            }
        }
        return result;
    }

    // --- Calendar (days since 1970-01-01 in local time) ----------------------------------------

    function dayIndex(utcSec as Number, utcOffsetSec as Number) as Number {
        return floorDiv(utcSec + utcOffsetSec, DAY_SEC);
    }

    // --- Heart rate -----------------------------------------------------------------------------

    function validHr(hr as Number?) as Boolean {
        return hr != null && hr >= HR_MIN && hr <= HR_MAX;
    }

    // Heart-rate summary as three column strings [min, avg, max]; null when nothing was measured.
    function hrColumns(min as Number?, avg as Number?, max as Number?) as Array<String>? {
        if (min == null || avg == null || max == null) {
            return null;
        }
        return [min.toString(), avg.toString(), max.toString()] as Array<String>;
    }

    // --- Session type ---------------------------------------------------------------------------

    // Anything but a known type (garbage in storage) becomes the default, Cold Shower.
    function validType(value as Object?) as Number {
        if (value instanceof Number && (value as Number) == TYPE_PLUNGE) {
            return TYPE_PLUNGE;
        }
        return TYPE_SHOWER;
    }

    function toggleType(type as Number) as Number {
        return type == TYPE_PLUNGE ? TYPE_SHOWER : TYPE_PLUNGE;
    }

    // Also the name of the Garmin activity (fixed when the session is created).
    function typeName(type as Number) as String {
        return type == TYPE_PLUNGE ? "Cold Plunge" : "Cold Shower";
    }

    // System.getTimer() rolls over to negative values about 25 days after a reboot, so a reading is
    // never compared with a fixed number: "not seen yet" is null, and only differences are used.

    // A press of at least LONG_PRESS_MS counts as a hold; downAt null = press start not seen.
    function isLongPress(downAt as Number?, nowMs as Number) as Boolean {
        return downAt != null && nowMs - downAt >= LONG_PRESS_MS;
    }

    // True when `sinceMs` was less than windowMs ago (null = never).
    function isWithin(sinceMs as Number?, nowMs as Number, windowMs as Number) as Boolean {
        if (sinceMs == null) {
            return false;
        }
        var delta = nowMs - sinceMs;
        return delta >= 0 && delta < windowMs;
    }

    // --- Active time (pause/resume) ----------------------------------------------------------------
    // Active time = accumulated ms of finished runs + the current run (System.getTimer() ms, which
    // wraps like int32; the difference of two readings is still right). Paused time is never counted.

    function runMs(runStartMs as Number, nowMs as Number) as Number {
        var delta = nowMs - runStartMs;
        return delta < 0 ? 0 : delta;
    }

    function activeMs(accMs as Number, runStartMs as Number, nowMs as Number, running as Boolean) as Number {
        return running ? accMs + runMs(runStartMs, nowMs) : accMs;
    }

    function activeSec(accMs as Number, runStartMs as Number, nowMs as Number, running as Boolean) as Number {
        return activeMs(accMs, runStartMs, nowMs, running) / 1000;
    }

    // --- Paused menu (Resume / Save / Discard) -------------------------------------------------------

    const MENU_RESUME = 0;
    const MENU_SAVE = 1;
    const MENU_DISCARD = 2;
    const MENU_COUNT = 3;
    const CONFIRM_NO = 0;
    const CONFIRM_YES = 1;

    // Moves the selection by delta (+1 DOWN, -1 UP) and wraps around.
    function menuMove(selected as Number, delta as Number, count as Number) as Number {
        var n = (selected + delta) % count;
        return n < 0 ? n + count : n;
    }

    // --- Shower screen text ---------------------------------------------------------------------

    // Before the target the big number counts down; from the target on it shows the total time.
    function targetReached(elapsed as Number, target as Number) as Boolean {
        return elapsed >= target;
    }

    function bigText(elapsed as Number, target as Number) as String {
        return targetReached(elapsed, target) ? formatClock(elapsed) : formatClock(target - elapsed);
    }

    // --- Crash recovery ----------------------------------------------------------

    // The checkpoint is written 15 s after each vibration second, so a vibrating tick never writes.
    function checkpointDue(sec as Number) as Boolean {
        return sec > 0 && sec % PULSE_EVERY == PULSE_EVERY / 2;
    }

    // Open-shower record: [startedAtUtc, dayIndex, target, elapsedSec]. Returns [day, elapsedSec]
    // to credit when it is well-formed and at least MIN_SAVE_SEC long, else null.
    function openCredit(open as Object?) as Array<Number>? {
        if (!(open instanceof Array)) {
            return null;
        }
        var a = open as Array;
        if (a.size() != 4) {
            return null;
        }
        for (var i = 0; i < 4; i++) {
            if (!(a[i] instanceof Number)) {
                return null;
            }
        }
        var sec = a[3] as Number;
        if (sec < MIN_SAVE_SEC) {
            return null;
        }
        return [a[1] as Number, sec] as Array<Number>;
    }

    // --- Streak ---------------------------------------------------------------------------------
    // The streak counts the days with a session. It survives days off as long as every finished week
    // (Monday to Sunday, local time) had sessions on enough different days: the weekly goal.
    // Stats dictionary: last (local day index of the last saved session, or -1), streak, lastSec
    // (duration of the last saved session, 0 before the first), days (different days with a session
    // in the week of `last`), need (days that week needs) and run (days in a row up to `last`).
    // 0.2.2 and older stored only the first three; upgradeStats adds the others, and those versions
    // can still read the result.
    //
    // The streak is never lower than the one 0.2.2 would show, which counted days in a row: when a
    // week misses the goal, the run goes on as the new streak. The week a streak starts in needs no
    // more days than were left in it. `need` only goes down within a week, so lowering the goal helps
    // at once and raising it counts from the next week.

    function clampGoal(value as Object?) as Number {
        if (!(value instanceof Number)) {
            return GOAL_DEFAULT;
        }
        var goal = value as Number;
        return goal < GOAL_MIN ? GOAL_MIN : (goal > GOAL_MAX ? GOAL_MAX : goal);
    }

    function nextGoal(goal as Number) as Number {
        return goal >= GOAL_MAX ? GOAL_MIN : goal + 1;
    }

    function goalText(goal as Number) as String {
        return goal == 1 ? "1 day" : goal.toString() + " days";
    }

    function lower(a as Number, b as Number) as Number {
        return a < b ? a : b;
    }

    // Weeks since the Monday before 1970-01-01 (a Thursday).
    function weekIndex(day as Number) as Number {
        return floorDiv(day + 3, 7);
    }

    // Days from `day` to Sunday, both included (Monday 7, Sunday 1).
    function daysLeftInWeek(day as Number) as Number {
        return weekIndex(day) * 7 + 4 - day;
    }

    function emptyStats() as Dictionary {
        return {"last" => -1, "streak" => 0, "lastSec" => 0, "days" => 0, "need" => GOAL_DEFAULT,
            "run" => 0};
    }

    function weekMet(stats as Dictionary, goal as Number) as Boolean {
        return (stats["days"] as Number) >= lower(goal, stats["need"] as Number);
    }

    // Returns a new stats dictionary with one saved session on `day` added. A second session on the
    // same day, or a day before the last one (clock moved back), only updates the duration. If `last`
    // is more than a week ahead, the clock was wrong back then: counting goes on from `day` with the
    // streak kept, otherwise nothing would count until that future day.
    function recordShower(stats as Dictionary, day as Number, sec as Number, goal as Number) as Dictionary {
        var last = stats["last"] as Number;
        var streak = stats["streak"] as Number;
        var days = stats["days"] as Number;
        var need = lower(goal, stats["need"] as Number);
        var run = stats["run"] as Number;
        var gap = weekIndex(day) - weekIndex(last);
        if (last < 0 || day > last || last - day > 7) {
            run = (last >= 0 && day == last + 1) ? run + 1 : 1;
        }
        if (last < 0 || gap > 1 || (gap == 1 && !weekMet(stats, goal))) {
            streak = run;
            days = 1;
            need = lower(goal, daysLeftInWeek(day));
            last = day;
        } else if (gap == 1 || last - day > 7) {
            streak++;
            days = 1;
            need = goal;
            last = day;
        } else if (day > last) {
            streak++;
            days++;
            last = day;
        }
        return {"last" => last, "streak" => streak, "lastSec" => sec, "days" => days, "need" => need,
            "run" => run};
    }

    // Streak shown today: a running week never ends it, a finished week below the goal does (unless
    // the last days were in a row up to yesterday).
    function currentStreak(stats as Dictionary, today as Number, goal as Number) as Number {
        var last = stats["last"] as Number;
        if (last < 0) {
            return 0;
        }
        var gap = weekIndex(today) - weekIndex(last);
        if (gap <= 0 || (gap == 1 && weekMet(stats, goal))) {
            return stats["streak"] as Number;
        }
        return today - last == 1 ? stats["run"] as Number : 0;
    }

    // Different days with a session in the week of `today`.
    function daysThisWeek(stats as Dictionary, today as Number) as Number {
        var last = stats["last"] as Number;
        return (last < 0 || weekIndex(today) > weekIndex(last)) ? 0 : stats["days"] as Number;
    }

    // Accepts a stored value only if it has the expected shape (of this or an older version).
    function validStats(value as Object?) as Boolean {
        return hasNumbers(value, ["last", "streak", "lastSec"] as Array<String>);
    }

    function isUpgraded(value as Object?) as Boolean {
        return hasNumbers(value, ["days", "need", "run"] as Array<String>);
    }

    function hasNumbers(value as Object?, keys as Array<String>) as Boolean {
        if (!(value instanceof Dictionary)) {
            return false;
        }
        var d = value as Dictionary;
        for (var i = 0; i < keys.size(); i++) {
            if (!(d[keys[i]] instanceof Number)) {
                return false;
            }
        }
        return true;
    }

    // Stats of 0.2.2 and older: the streak number is kept as it is. Its days were consecutive, so the
    // days of the last week follow from it.
    function upgradeStats(old as Dictionary, goal as Number) as Dictionary {
        var last = old["last"] as Number;
        if (last < 0) {
            return emptyStats();
        }
        var streak = old["streak"] as Number;
        if (streak < 1) {
            streak = 1;
        }
        var sinceMonday = 8 - daysLeftInWeek(last);
        var need = streak <= sinceMonday ? lower(goal, daysLeftInWeek(last - streak + 1)) : goal;
        return {"last" => last, "streak" => streak, "lastSec" => old["lastSec"] as Number,
            "days" => lower(streak, sinceMonday), "need" => need, "run" => streak};
    }
}

// Running min / max / average of the valid heart-rate samples of one shower (sums only).
class HrTracker {
    public var min as Number? = null;
    public var max as Number? = null;
    private var _sum as Number = 0;
    private var _count as Number = 0;

    public function initialize() {
    }

    // Samples outside 30-250 bpm (and null) are ignored.
    public function add(hr as Number?) as Void {
        if (!ColdLogic.validHr(hr)) {
            return;
        }
        var v = hr as Number;
        if (min == null || v < (min as Number)) {
            min = v;
        }
        if (max == null || v > (max as Number)) {
            max = v;
        }
        _sum += v;
        _count++;
    }

    // Rounded average; null without samples.
    public function average() as Number? {
        return _count > 0 ? (_sum + _count / 2) / _count : null;
    }
}
