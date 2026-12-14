#!/usr/bin/env python3
"""FitTrack — Qt/QML fitness app.

Backend: Polar H9 heart rate (BLE), GPS, timer, storage and GPX.
"""
import os
import sys

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

from hr_monitor import HeartRateMonitor      # noqa: E402
from tracker import ActivityTracker          # noqa: E402
from store import WorkoutStore               # noqa: E402
from profile import Profile                  # noqa: E402
from i18n import I18n                        # noqa: E402
from bangle_link import BangleLink           # noqa: E402


def _fix_wayland_env():
    """Some mobile launchers do not export WAYLAND_DISPLAY to the apps they
    start; without it Qt falls back to the offscreen plugin and no window
    appears. Detect a wayland socket as a fallback before Qt starts."""
    if os.environ.get("WAYLAND_DISPLAY") or os.environ.get("DISPLAY"):
        return
    import glob
    for pat in ("/run/user/*/wayland-[0-9]*", "/run/flatpak/wayland-*"):
        for path in sorted(glob.glob(pat)):
            if os.path.exists(path):
                os.environ["WAYLAND_DISPLAY"] = os.path.basename(path)
                os.environ["QT_QPA_PLATFORM"] = "wayland"
                return


def main():
    _fix_wayland_env()
    data_dir = os.path.expanduser("~/FitTrack")
    app = QGuiApplication(sys.argv)
    app.setApplicationName("FitTrack")
    app.setOrganizationName("FitTrack")
    # geoclue2 identifica la app con este nombre al pedir permiso de ubicación
    app.setDesktopFileName("io.github.paju1986.FitTrack")

    # diagnostic: record what the launch environment looked like
    try:
        data_dir = os.path.expanduser("~/FitTrack")
        os.makedirs(data_dir, exist_ok=True)
        with open(os.path.join(data_dir, "last_launch.txt"), "w") as fh:
            fh.write(
                "platform=%s wayland=%s display=%s session=%s\n"
                % (app.platformName(), os.environ.get("WAYLAND_DISPLAY"),
                   os.environ.get("DISPLAY"), os.environ.get("XDG_SESSION_TYPE"))
            )
    except OSError:
        pass

    hr = HeartRateMonitor()
    tracker = ActivityTracker()
    store = WorkoutStore()
    profile = Profile()
    i18n = I18n()
    bangle = BangleLink(tracker, hr, profile)

    # feed the tracker with heart rate
    hr.bpmChanged.connect(lambda: tracker.setHeartRate(hr.getBpm()))

    engine = QQmlApplicationEngine()
    engine.addImportPath(HERE)
    ctx = engine.rootContext()
    ctx.setContextProperty("hrMonitor", hr)
    ctx.setContextProperty("tracker", tracker)
    ctx.setContextProperty("store", store)
    ctx.setContextProperty("profile", profile)
    ctx.setContextProperty("i18n", i18n)
    ctx.setContextProperty("bangle", bangle)

    engine.load(os.path.join(HERE, "qml", "main.qml"))
    if not engine.rootObjects():
        sys.exit(1)

    # optional self-screenshot for debugging (FITTRACK_SHOT=/path.png)
    shot_path = os.environ.get("FITTRACK_SHOT")
    if shot_path:
        from PySide6.QtCore import QTimer

        def _shot():
            from PySide6.QtQuick import QQuickWindow
            roots = engine.rootObjects()
            if roots:
                img = QQuickWindow.grabWindow(roots[0])
                img.save(shot_path)

        QTimer.singleShot(4000, _shot)

    rc = app.exec()
    try:
        with open(os.path.join(data_dir, "last_exit.txt"), "a") as fh:
            fh.write("rc=%s platform=%s wayland=%s session=%s\n"
                     % (rc, app.platformName(),
                        os.environ.get("WAYLAND_DISPLAY"),
                        os.environ.get("XDG_SESSION_TYPE")))
    except OSError:
        pass
    return rc


if __name__ == "__main__":
    main()