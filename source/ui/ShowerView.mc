import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class ShowerView extends WatchUi.View {
    public function initialize() {
        View.initialize();
    }

    public function onUpdate(dc as Dc) as Void {
        Draw.clear(dc);
        var app = getApp();
        var h = dc.getHeight();
        var w = dc.getWidth();
        var reached = ColdLogic.justReached(app.elapsed, app.target);
        var color = reached ? Draw.DONE : Draw.COLD;

        // Progress arc inside the button-hint ring: clockwise from 12 o'clock, full once the
        // target is reached.
        var radius = (w < h ? w : h) / 2 - dc.getHeight() / 16;
        var fraction = ColdLogic.progress(app.elapsed, app.target);
        dc.setPenWidth(h / 40 + 2);
        dc.setColor(0x223344, Graphics.COLOR_TRANSPARENT);
        dc.drawCircle(w / 2, h / 2, radius);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (fraction >= 1.0) {
            dc.drawCircle(w / 2, h / 2, radius);
        } else if (fraction > 0.0) {
            var end = (90.0 - 360.0 * fraction).toNumber();
            dc.drawArc(w / 2, h / 2, radius, Graphics.ARC_CLOCKWISE, 90, end);
        }
        dc.setPenWidth(1);

        // Top line: a slow breathing cue for the whole session (4 s in, 6 s out).
        var cue = ColdLogic.breathCue(app.elapsed);
        if (cue != null) {
            Draw.text(dc, cue as String, h * 28 / 100, Draw.small(dc), Graphics.COLOR_WHITE);
        }
        // Big number: countdown before the target, total time from the target on.
        Draw.big(dc, ColdLogic.bigText(app.elapsed, app.target), color);
        Draw.heartRate(dc, app.hrNow, h * 75 / 100, radius - (h / 40 + 2) / 2);
        Icons.startMarker(dc, "pause");
    }
}

class ShowerDelegate extends KeyDelegate {
    public function initialize() {
        KeyDelegate.initialize();
    }

    public function onStartKey() as Boolean {
        var app = getApp();
        if (!app.acceptStart()) {
            return true;
        }
        if (app.pauseShower()) {
            Navigator.pausedMenu();
        }
        return true;
    }

    // Never leave silently while recording.
    public function onBackKey() as Boolean {
        return true;
    }
}
