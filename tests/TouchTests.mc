import Toybox.Lang;
import Toybox.Test;
import Toybox.WatchUi;

// Calls every touch callback of a delegate; all must return true (consumed).
function touchConsumed(d as KeyDelegate) as Boolean {
    var t1 = d.onTap(null as WatchUi.ClickEvent) && d.onSwipe(null as WatchUi.SwipeEvent);
    var t2 = d.onFlick(null as WatchUi.FlickEvent) && d.onDrag(null as WatchUi.DragEvent);
    var t3 = d.onHold(null as WatchUi.ClickEvent) && d.onRelease(null as WatchUi.ClickEvent);
    return t1 && t2 && t3;
}

(:test)
function testTouchChangesNothing(logger as Test.Logger) as Boolean {
    var app = getApp();
    var targetBefore = app.target;
    var stateBefore = app.state();
    var ok = check(logger, stateBefore == app.STATE_IDLE, "tests start idle");
    ok = ok && check(logger, touchConsumed(new KeyDelegate()), "base delegate");
    ok = ok && check(logger, touchConsumed(new HomeDelegate(new HomeView())), "home delegate");
    ok = ok && check(logger, touchConsumed(new ShowerDelegate()), "shower delegate");
    ok = ok && check(logger, touchConsumed(new SavedDelegate()), "saved delegate");
    var menuView = new PausedMenuView();
    ok = ok && check(logger, touchConsumed(new PausedMenuDelegate(menuView)), "paused menu delegate");
    ok = ok && check(logger, menuView.selected == ColdLogic.MENU_RESUME, "touch does not move the menu selection");
    var settingsView = new SettingsView();
    ok = ok && check(logger, touchConsumed(new SettingsDelegate(settingsView)), "settings delegate");
    ok = ok && check(logger, settingsView.selected == ColdLogic.SETTING_TYPE, "touch does not move the settings selection");
    var view = new DiscardConfirmView();
    ok = ok && check(logger, touchConsumed(new DiscardConfirmDelegate(view)), "discard confirm delegate");
    ok = ok && check(logger, app.target == targetBefore, "target unchanged by touch");
    ok = ok && check(logger, app.state() == stateBefore, "state unchanged by touch");
    ok = ok && check(logger, view.selected == ColdLogic.CONFIRM_NO, "confirm selection unchanged");
    return ok;
}

// onKey dispatches real key presses to the onXxxKey methods; press/release edges do not.
(:test)
function testOnKeyDispatch(logger as Test.Logger) as Boolean {
    var app = getApp();
    var saved = app.target;
    app.target = 120;
    var home = new HomeDelegate(new HomeView());
    var up = new WatchUi.KeyEvent(WatchUi.KEY_UP, WatchUi.PRESS_TYPE_ACTION);
    var down = new WatchUi.KeyEvent(WatchUi.KEY_DOWN, WatchUi.PRESS_TYPE_ACTION);
    var upEdgeDown = new WatchUi.KeyEvent(WatchUi.KEY_UP, WatchUi.PRESS_TYPE_DOWN);
    var upEdgeUp = new WatchUi.KeyEvent(WatchUi.KEY_UP, WatchUi.PRESS_TYPE_UP);
    var ok = check(logger, home.onKey(up) && app.target == 135, "KEY_UP action raises the target");
    ok = ok && check(logger, home.onKey(down) && app.target == 120, "KEY_DOWN action lowers it");
    var edge1 = home.onKey(upEdgeDown);
    var edge2 = home.onKey(upEdgeUp);
    ok = ok && check(logger, edge1 && edge2, "press edges are consumed");
    ok = ok && check(logger, app.target == 120, "press edges do not act");
    // A hold arriving as KEY_MENU toggles nothing on the base delegate and is consumed; Summary,
    // Shower and Confirm ignore it.
    var menu = new WatchUi.KeyEvent(WatchUi.KEY_MENU, WatchUi.PRESS_TYPE_ACTION);
    var menuOk = new ShowerDelegate().onKey(menu) && new SavedDelegate().onKey(menu);
    ok = ok && check(logger, menuOk, "hold UP is a consumed no-op in Shower and Saved");
    ok = ok && check(logger, app.state() == app.STATE_IDLE && app.target == 120, "and changes nothing");
    var light = new WatchUi.KeyEvent(WatchUi.KEY_LIGHT, WatchUi.PRESS_TYPE_ACTION);
    ok = ok && check(logger, !home.onKey(light), "unhandled keys go to the firmware");
    var view = new DiscardConfirmView();
    var confirm = new DiscardConfirmDelegate(view);
    ok = ok && check(logger, view.selected == ColdLogic.CONFIRM_NO, "discard confirm defaults to No");
    ok = ok && check(logger, confirm.onKey(up) && view.selected == ColdLogic.CONFIRM_YES, "confirm moves on KEY_UP");
    ok = ok && check(logger, confirm.onKey(down) && view.selected == ColdLogic.CONFIRM_NO, "and back on KEY_DOWN");
    var menuView = new PausedMenuView();
    var menu2 = new PausedMenuDelegate(menuView);
    ok = ok && check(logger, menuView.selected == ColdLogic.MENU_RESUME, "paused menu defaults to Resume");
    ok = ok && check(logger, menu2.onKey(down) && menuView.selected == ColdLogic.MENU_SAVE, "DOWN selects Save");
    ok = ok && check(logger, menu2.onKey(down) && menuView.selected == ColdLogic.MENU_DISCARD, "DOWN selects Discard");
    ok = ok && check(logger, menu2.onKey(down) && menuView.selected == ColdLogic.MENU_RESUME, "DOWN wraps to Resume");
    ok = ok && check(logger, menu2.onKey(up) && menuView.selected == ColdLogic.MENU_DISCARD, "UP wraps to Discard");
    var back = new WatchUi.KeyEvent(WatchUi.KEY_ESC, WatchUi.PRESS_TYPE_ACTION);
    ok = ok && check(logger, menu2.onKey(back), "BACK on the paused menu is consumed (it resumes, never ends)");
    ok = ok && check(logger, app.state() == app.STATE_IDLE, "BACK in the menu changed no session state");
    var base = new KeyDelegate();
    var enter = new WatchUi.KeyEvent(WatchUi.KEY_ENTER, WatchUi.PRESS_TYPE_ACTION);
    var esc = new WatchUi.KeyEvent(WatchUi.KEY_ESC, WatchUi.PRESS_TYPE_ACTION);
    ok = ok && check(logger, base.onKey(enter) && base.onKey(esc), "default START/BACK keys are consumed no-ops");
    app.target = saved;
    ColdStore.saveTarget(saved);
    return ok;
}

// Settings: DOWN/UP move, START changes only the selected value, a leftover KEY_UP release of the
// hold that opened the screen is ignored.
(:test)
function testSettingsKeys(logger as Test.Logger) as Boolean {
    var app = getApp();
    var typeBefore = app.sessionType;
    var goalBefore = app.weeklyGoal;
    app.sessionType = ColdLogic.TYPE_SHOWER;
    app.weeklyGoal = 6;
    var up = new WatchUi.KeyEvent(WatchUi.KEY_UP, WatchUi.PRESS_TYPE_ACTION);
    var down = new WatchUi.KeyEvent(WatchUi.KEY_DOWN, WatchUi.PRESS_TYPE_ACTION);
    var enter = new WatchUi.KeyEvent(WatchUi.KEY_ENTER, WatchUi.PRESS_TYPE_ACTION);
    var view = new SettingsView();
    var settings = new SettingsDelegate(view);
    var ok = check(logger, view.selected == ColdLogic.SETTING_TYPE, "session type is preselected");
    ok = ok && check(logger, settings.onKey(up) && view.selected == ColdLogic.SETTING_TYPE, "release of the opening hold is ignored");
    ok = ok && check(logger, settings.onKey(enter) && app.sessionType == ColdLogic.TYPE_PLUNGE, "START changes the type");
    ok = ok && check(logger, app.weeklyGoal == 6, "and not the goal");
    ok = ok && check(logger, settings.onKey(down) && view.selected == ColdLogic.SETTING_GOAL, "DOWN selects the goal");
    ok = ok && check(logger, settings.onKey(enter) && app.weeklyGoal == 7, "START raises the goal");
    ok = ok && check(logger, ColdStore.loadGoal() == 7, "goal is stored");
    ok = ok && check(logger, settings.onKey(enter) && app.weeklyGoal == 1, "quick second press wraps to 1");
    ok = ok && check(logger, app.sessionType == ColdLogic.TYPE_PLUNGE, "and not the type");
    ok = ok && check(logger, app.state() == app.STATE_IDLE, "no session started");
    app.sessionType = typeBefore;
    app.weeklyGoal = goalBefore;
    ColdStore.saveType(typeBefore);
    ColdStore.saveGoal(goalBefore);
    return ok;
}
