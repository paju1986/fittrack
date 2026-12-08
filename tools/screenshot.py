"""Captures app screens for visual verification.

Usage: python3 tools/screenshot.py [home|new|dashboard|history]
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)

from PySide6.QtGui import QGuiApplication
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow
from PySide6.QtCore import QTimer, QDateTime, QUrl
from PySide6.QtPositioning import QGeoPositionInfo, QGeoCoordinate

from hr_monitor import HeartRateMonitor
from tracker import ActivityTracker
from store import WorkoutStore
from profile import Profile
from i18n import I18n
from bangle_link import BangleLink

MODE = sys.argv[1] if len(sys.argv) > 1 else "home"
FLAGS = {"home": None, "dashboard": "--dashboard",
         "new": "--new", "history": "--history"}


def main():
    flag = FLAGS[MODE]
    argv = [sys.argv[0]] + ([flag] if flag else [])
    app = QGuiApplication(argv)
    hr = HeartRateMonitor()
    tracker = ActivityTracker()
    store = WorkoutStore()
    profile = Profile()
    if MODE == "dashboard" and profile.getAge() == 0:
        profile._age = 35  # in-memory demo, not persisted
    hr.bpmChanged.connect(lambda: tracker.setHeartRate(hr.getBpm()))

    if not store.getWorkouts():
        store.addWorkout("Rodaje suave 8k", "correr", True)
        store.addWorkout("Series de intervalos", "correr", True)
        store.addWorkout("Salida en bici", "bici", True)
        store.addWorkout("Fuerza gimnasio", "gimnasio", False)

    if MODE == "dashboard":
        tracker.start("Rodaje suave 8k", "correr", True)
        base_lat, base_lon = 40.4168, -3.7038
        for i in range(60):
            lat = base_lat + i * 0.000035
            lon = base_lon + i * 0.00005 + math.sin(i / 6) * 0.00004
            coord = QGeoCoordinate(lat, lon, 12)
            info = QGeoPositionInfo(coord, QDateTime.currentDateTime())
            info.setAttribute(QGeoPositionInfo.Attribute.HorizontalAccuracy, 8.0)
            tracker._on_position(info)
        hr._bpm = 142
        hr._connected = True
        hr._device_name = "POLAR H9"
        hr.connectedChanged.emit()
        hr.deviceNameChanged.emit()
        hr.bpmChanged.emit()

    if MODE == "history" and not store.getSessions():
        import datetime
        pts = []
        base_lat, base_lon = 40.4168, -3.7038
        t0 = datetime.datetime.now()
        for i in range(60):
            pts.append({
                "lat": round(base_lat + i * 0.000035, 6),
                "lon": round(base_lon + i * 0.00005 + math.sin(i / 6) * 0.00004, 6),
                "time": (t0 + datetime.timedelta(seconds=i * 3)).isoformat(),
                "dist": round(i * 4.5, 1),
                "hr": 120 + (i % 30),
                "speed": 3.0 + (i % 5) * 0.2,
            })
        store.saveSession({
            "name": "Rodaje suave 8k", "type": "correr", "gps": True,
            "created": t0.isoformat(), "duration": 1800, "distance": 270.0,
            "avg_speed": 3.1, "max_speed": 4.2, "hr_avg": 138,
            "hr_min": 96, "hr_max": 161, "points": pts,
        })

    engine = QQmlApplicationEngine()
    engine.addImportPath(HERE)
    ctx = engine.rootContext()
    ctx.setContextProperty("hrMonitor", hr)
    ctx.setContextProperty("tracker", tracker)
    ctx.setContextProperty("store", store)
    ctx.setContextProperty("profile", profile)
    i18n_obj = I18n()
    ctx.setContextProperty("i18n", i18n_obj)
    bangle_obj = BangleLink(tracker, hr, profile)
    ctx.setContextProperty("bangle", bangle_obj)
    engine.load(QUrl.fromLocalFile(os.path.join(HERE, "qml", "main.qml")))

    roots = engine.rootObjects()
    if not roots:
        print("NO ROOTS")
        sys.exit(1)
    win = roots[0]

    def grab():
        os.makedirs(os.path.join(HERE, "shots"), exist_ok=True)
        img = QQuickWindow.grabWindow(win)
        out = os.path.join(HERE, "shots", MODE + ".png")
        img.save(out)
        print("saved", out, img.width(), "x", img.height())
        app.quit()

    QTimer.singleShot(2500, grab)
    app.exec()


if __name__ == "__main__":
    main()