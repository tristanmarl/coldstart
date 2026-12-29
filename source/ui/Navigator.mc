import Toybox.Lang;
import Toybox.WatchUi;

module Navigator {
    function home() as Void {
        var view = new HomeView();
        WatchUi.switchToView(view, new HomeDelegate(view), WatchUi.SLIDE_DOWN);
    }

    function settings() as Void {
        var view = new SettingsView();
        WatchUi.switchToView(view, new SettingsDelegate(view), WatchUi.SLIDE_IMMEDIATE);
    }

    function shower() as Void {
        WatchUi.switchToView(new ShowerView(), new ShowerDelegate(), WatchUi.SLIDE_UP);
    }

    function pausedMenu() as Void {
        var view = new PausedMenuView();
        WatchUi.switchToView(view, new PausedMenuDelegate(view), WatchUi.SLIDE_IMMEDIATE);
    }

    function confirmDiscard() as Void {
        var view = new DiscardConfirmView();
        WatchUi.switchToView(view, new DiscardConfirmDelegate(view), WatchUi.SLIDE_IMMEDIATE);
    }

    function saved() as Void {
        WatchUi.switchToView(new SavedView(), new SavedDelegate(), WatchUi.SLIDE_UP);
    }
}
