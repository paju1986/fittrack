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


def main():
    app = QGuiApplication(sys.argv)
    app.setApplicationName("FitTrack")
    app.setOrganizationName("FitTrack")

    hr = HeartRateMonitor()
    tracker = ActivityTracker()
    store = WorkoutStore()
    profile = Profile()
    i18n = I18n()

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

    engine.load(os.path.join(HERE, "qml", "main.qml"))
    if not engine.rootObjects():
        sys.exit(1)
    sys.exit(app.exec())


if __name__ == "__main__":
    main()