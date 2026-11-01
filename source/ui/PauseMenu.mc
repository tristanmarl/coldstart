import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Key-only Paused menu (no Menu2: menus accept taps). UP/DOWN move (wrapping), START confirms,
// BACK = Resume. Resume is preselected every time the menu opens.
class PausedMenuView extends WatchUi.View {
    public var selected as Number = ColdLogic.MENU_RESUME;

    public function initialize() {
        View.initialize();
    }

    public function onUpdate(dc as Dc) as Void {
        Draw.clear(dc);
        var app = getApp();
        var h = dc.getHeight();
        Draw.text(dc, "Paused", h * 17 / 100, Draw.tiny(dc), Draw.OVER);
        Draw.textAt(dc, ColdLogic.formatClock(app.elapsed), dc.getWidth() / 2, h * 31 / 100,
            Graphics.FONT_NUMBER_MEDIUM, Graphics.COLOR_WHITE);
        var labels = ["Resume", "Save", "Discard"] as Array<String>;
        for (var i = 0; i < labels.size(); i++) {
            var active = i == selected;
            Draw.text(dc, labels[i], h * (52 + 15 * i) / 100,
                active ? Graphics.FONT_MEDIUM : Draw.small(dc), active ? Draw.COLD : Draw.DIM);
        }
        Icons.browseMarkers(dc);
        Icons.startMarker(dc, "check");
    }
}

class PausedMenuDelegate extends KeyDelegate {
    private var _view as PausedMenuView;

    public function initialize(view as PausedMenuView) {
        KeyDelegate.initialize();
        _view = view;
    }

    public function onUpKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, -1, ColdLogic.MENU_COUNT);
        WatchUi.requestUpdate();
        return true;
    }

    public function onDownKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, 1, ColdLogic.MENU_COUNT);
        WatchUi.requestUpdate();
        return true;
    }

    // The 800 ms START guard also covers the START press that opened this menu, so a double
    // press cannot pause and immediately confirm Resume.
    public function onStartKey() as Boolean {
        var app = getApp();
        if (!app.acceptStart()) {
            return true;
        }
        if (_view.selected == ColdLogic.MENU_RESUME) {
            resume();
        } else if (_view.selected == ColdLogic.MENU_SAVE) {
            if (app.saveShower()) {
                Navigator.saved();
            }
        } else {
            Navigator.confirmDiscard();
        }
        return true;
    }

    // BACK is the safe default: it resumes and never ends the session.
    public function onBackKey() as Boolean {
        resume();
        return true;
    }

    private function resume() as Void {
        if (getApp().resumeShower()) {
            Navigator.shower();
        }
    }
}

// "Discard session?" No (preselected) / Yes. BACK = No.
class DiscardConfirmView extends WatchUi.View {
    public var selected as Number = ColdLogic.CONFIRM_NO;

    public function initialize() {
        View.initialize();
    }

    public function onUpdate(dc as Dc) as Void {
        Draw.clear(dc);
        var h = dc.getHeight();
        Draw.text(dc, "Discard session?", h * 28 / 100, Draw.tiny(dc), Draw.OVER);
        var labels = ["No", "Yes"] as Array<String>;
        for (var i = 0; i < labels.size(); i++) {
            var active = i == selected;
            Draw.text(dc, labels[i], h * (50 + 17 * i) / 100,
                active ? Graphics.FONT_MEDIUM : Draw.small(dc), active ? Draw.COLD : Draw.DIM);
        }
        Icons.browseMarkers(dc);
        Icons.startMarker(dc, "check");
    }
}

class DiscardConfirmDelegate extends KeyDelegate {
    private var _view as DiscardConfirmView;

    public function initialize(view as DiscardConfirmView) {
        KeyDelegate.initialize();
        _view = view;
    }

    public function onUpKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, -1, 2);
        WatchUi.requestUpdate();
        return true;
    }

    public function onDownKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, 1, 2);
        WatchUi.requestUpdate();
        return true;
    }

    public function onStartKey() as Boolean {
        var app = getApp();
        if (!app.acceptStart()) {
            return true;
        }
        if (_view.selected == ColdLogic.CONFIRM_YES) {
            if (app.discardShower()) {
                Navigator.home();
            }
        } else {
            Navigator.pausedMenu();
        }
        return true;
    }

    public function onBackKey() as Boolean {
        Navigator.pausedMenu();
        return true;
    }
}

// After Save: the numbers of the saved session. Any key returns to Home.
class SavedView extends WatchUi.View {
    public function initialize() {
        View.initialize();
    }

    public function onUpdate(dc as Dc) as Void {
        Draw.clear(dc);
        var app = getApp();
        var h = dc.getHeight();
        var hit = app.elapsed >= app.target;
        Draw.text(dc, "Saved", h * 18 / 100, Draw.tiny(dc), Draw.DONE);
        Draw.text(dc, hit ? "Target hit" : "Target missed", h * 29 / 100, Draw.small(dc),
            hit ? Draw.COLD : Draw.OVER);
        Draw.big(dc, ColdLogic.formatClock(app.elapsed), Graphics.COLOR_WHITE);
        var cols = ColdLogic.hrColumns(app.hrMin(), app.hrAverage(), app.hrMax());
        if (cols != null) {
            // Three columns inside the safe area: numbers at 70 %, labels at 78 %, unit at 86 %.
            var w = dc.getWidth();
            var xs = [w * 32 / 100, w / 2, w * 68 / 100] as Array<Number>;
            var labels = ["MIN", "AVG", "MAX"] as Array<String>;
            var values = cols as Array<String>;
            for (var i = 0; i < 3; i++) {
                Draw.textAt(dc, values[i], xs[i], h * 70 / 100, Draw.small(dc), Graphics.COLOR_WHITE);
                Draw.textAt(dc, labels[i], xs[i], h * 78 / 100, Graphics.FONT_XTINY, Draw.DIM);
            }
            Draw.text(dc, "HR bpm", h * 86 / 100, Graphics.FONT_XTINY, Draw.DIM);
        }
        Icons.startMarker(dc, "check");
    }
}

class SavedDelegate extends KeyDelegate {
    public function initialize() {
        KeyDelegate.initialize();
    }

    // START and BACK both go Home; the START guard stops the Save press from also leaving here.
    public function onStartKey() as Boolean {
        if (getApp().acceptStart()) {
            Navigator.home();
        }
        return true;
    }

    public function onBackKey() as Boolean {
        if (getApp().acceptStart()) {
            Navigator.home();
        }
        return true;
    }
}
