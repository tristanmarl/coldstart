import Toybox.Application;
import Toybox.Lang;
import Toybox.Time;
import Toybox.Time.Gregorian;

// Persistence in Application.Storage. Every access is guarded: a storage problem must never
// stop a shower from being timed or recorded.
module ColdStore {
    const KEY_TARGET = "target";
    const KEY_STATS = "stats";
    const KEY_OPEN = "open";
    const KEY_TYPE = "type";
    const KEY_GOAL = "goal";

    function loadTarget() as Number {
        try {
            var value = Application.Storage.getValue(KEY_TARGET);
            if (value instanceof Number) {
                return ColdLogic.clampTarget(value as Number);
            }
        } catch (error) {
            // Unreadable: the default target.
        }
        return ColdLogic.TARGET_DEFAULT;
    }

    function saveTarget(sec as Number) as Void {
        try {
            Application.Storage.setValue(KEY_TARGET, sec);
        } catch (error) {
            // Not stored: the value holds until the app closes.
        }
    }

    function loadType() as Number {
        try {
            return ColdLogic.validType(Application.Storage.getValue(KEY_TYPE) as Object?);
        } catch (error) {
            return ColdLogic.TYPE_SHOWER;
        }
    }

    function saveType(type as Number) as Void {
        try {
            Application.Storage.setValue(KEY_TYPE, type);
        } catch (error) {
            // Not stored: the value holds until the app closes.
        }
    }

    // Weekly goal, 1 to 7 days (set on the watch).
    function loadGoal() as Number {
        try {
            return ColdLogic.clampGoal(Application.Storage.getValue(KEY_GOAL) as Object?);
        } catch (error) {
            return ColdLogic.GOAL_DEFAULT;
        }
    }

    function saveGoal(goal as Number) as Void {
        try {
            Application.Storage.setValue(KEY_GOAL, goal);
        } catch (error) {
            // Not stored: the value holds until the app closes.
        }
    }

    function loadStats(goal as Number) as Dictionary {
        try {
            var value = Application.Storage.getValue(KEY_STATS);
            if (ColdLogic.validStats(value as Object?)) {
                if (ColdLogic.isUpgraded(value as Object?)) {
                    return value as Dictionary;
                }
                // First start after an update from 0.2.2 or older: existing streaks go on.
                var upgraded = ColdLogic.upgradeStats(value as Dictionary, goal);
                saveStats(upgraded);
                return upgraded;
            }
        } catch (error) {
            // Unreadable: start with empty stats.
        }
        return ColdLogic.emptyStats();
    }

    function saveStats(stats as Dictionary) as Boolean {
        try {
            Application.Storage.setValue(KEY_STATS,
                stats as Dictionary<Application.Storage.KeyType, Application.Storage.ValueType>);
            return true;
        } catch (error) {
            return false;
        }
    }

    // Open-shower record for crash recovery: [startedAtUtc, dayIndex, target, elapsedSec].
    function saveOpen(open as Array<Number>) as Void {
        try {
            Application.Storage.setValue(KEY_OPEN, open as Array<Application.Storage.ValueType>);
        } catch (error) {
            // The session goes on; after a crash the last stored record counts, if any.
        }
    }

    function loadOpen() as Object? {
        try {
            return Application.Storage.getValue(KEY_OPEN) as Object?;
        } catch (error) {
            return null;
        }
    }

    function clearOpen() as Void {
        try {
            Application.Storage.deleteValue(KEY_OPEN);
        } catch (error) {
            // A leftover record is credited at the next start, like after a crash.
        }
    }

    // Local offset from UTC in seconds, derived from the local calendar fields so DST is included.
    function localOffset(now as Time.Moment) as Number {
        try {
            var info = Gregorian.info(now, Time.FORMAT_SHORT);
            var asUtc = Gregorian.moment({:year => info.year, :month => info.month as Number,
                :day => info.day, :hour => info.hour, :minute => info.min, :second => info.sec});
            return asUtc.value() - now.value();
        } catch (error) {
            return 0;
        }
    }

    function today() as Number {
        var now = Time.now();
        return ColdLogic.dayIndex(now.value(), localOffset(now));
    }
}
