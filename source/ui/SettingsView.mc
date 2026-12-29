import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Key-only settings, opened by hold UP on Home (all settings live on the watch, none on the phone).
// UP/DOWN move (wrapping), START changes the selected value, BACK returns to Home. Changes are
// stored at once. The session type is preselected, so switching it stays short.
class SettingsView extends WatchUi.View {
    public var selected as Number = ColdLogic.SETTING_TYPE;

    public function initialize() {
        View.initialize();
    }

    public function onUpdate(dc as Dc) as Void {
        Draw.clear(dc);
        var app = getApp();
        var h = dc.getHeight();
        Draw.text(dc, "Settings", h * 17 / 100, Draw.tiny(dc), Graphics.COLOR_WHITE);
        var labels = ["Session", "Weekly goal"] as Array<String>;
        var values = [ColdLogic.typeName(app.sessionType), ColdLogic.goalText(app.weeklyGoal)] as Array<String>;
        for (var i = 0; i < labels.size(); i++) {
            var active = i == selected;
            Draw.text(dc, labels[i], h * (34 + 26 * i) / 100, Graphics.FONT_XTINY, Draw.DIM);
            Draw.text(dc, values[i], h * (43 + 26 * i) / 100,
                active ? Graphics.FONT_MEDIUM : Draw.small(dc), active ? Draw.COLD : Draw.DIM);
        }
        Draw.text(dc, "START changes", h * 84 / 100, Graphics.FONT_XTINY, Draw.DIM);
        Icons.browseMarkers(dc);
        Icons.startMarker(dc, "check");
    }
}

class SettingsDelegate extends KeyDelegate {
    private var _view as SettingsView;

    public function initialize(view as SettingsView) {
        KeyDelegate.initialize();
        _view = view;
        // The release of the hold that opened this screen may still arrive as a KEY_UP action.
        ignoreUpRelease();
    }

    public function onUpKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, -1, ColdLogic.SETTING_COUNT);
        WatchUi.requestUpdate();
        return true;
    }

    public function onDownKey() as Boolean {
        _view.selected = ColdLogic.menuMove(_view.selected, 1, ColdLogic.SETTING_COUNT);
        WatchUi.requestUpdate();
        return true;
    }

    // No 800 ms START guard here: nothing on this screen starts or ends a session, and the goal is
    // changed with several quick presses.
    public function onStartKey() as Boolean {
        if (_view.selected == ColdLogic.SETTING_TYPE) {
            getApp().toggleType();
        } else {
            getApp().nextGoal();
        }
        WatchUi.requestUpdate();
        return true;
    }

    public function onBackKey() as Boolean {
        Navigator.home();
        return true;
    }
}
