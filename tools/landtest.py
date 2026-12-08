#!/usr/bin/env python3
"""Landscape smoke test: render the dashboard at 1000x420 and save shots/landscape_test.png."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.argv = ["fittrack"]
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
import PySide6.QtQuick  # register QQuickWindow wrapper
from PySide6.QtGui import QGuiApplication, QMouseEvent
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtCore import QTimer, QPointF, Qt
from hr_monitor import HeartRateMonitor
from tracker import ActivityTracker
from store import WorkoutStore
from profile import Profile
from i18n import I18n
from bangle_link import BangleLink

app = QGuiApplication(sys.argv)
hr, tr, st, pr, i18 = HeartRateMonitor(), ActivityTracker(), WorkoutStore(), Profile(), I18n()
eng = QQmlApplicationEngine()
ctx = eng.rootContext()
bangle = BangleLink(tr, hr, pr)  # keep a ref: context props don't own QObjects
for name, obj in [("hrMonitor", hr), ("tracker", tr), ("store", st), ("profile", pr), ("i18n", i18), ("bangle", bangle)]:
    ctx.setContextProperty(name, obj)
eng.load("qml/main.qml")
win = None


def items(it, out=None):
    out = out if out is not None else []
    for c in it.childItems():
        out.append(c)
        items(c, out)
    return out


def find(txt):
    for it in items(win.contentItem()):
        try:
            if it.property("text") == txt and "Button" in it.metaObject().className():
                return it
        except Exception:
            pass
    return None


def click(it):
    r = it.mapToScene(QPointF(it.width() / 2, it.height() / 2))
    ev1 = QMouseEvent(QMouseEvent.Type.MouseButtonPress, r, Qt.MouseButton.LeftButton,
                      Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier)
    ev2 = QMouseEvent(QMouseEvent.Type.MouseButtonRelease, r, Qt.MouseButton.LeftButton,
                      Qt.MouseButton.NoButton, Qt.KeyboardModifier.NoModifier)
    app.sendEvent(win, ev1)
    app.sendEvent(win, ev2)


def setup():
    b = find("▶")
    print("btn:", bool(b))
    click(b)
    tr.setHeartRate(140)
    QTimer.singleShot(1200, shot)


def shot():
    from PySide6.QtQuick import QQuickWindow
    img = QQuickWindow.grabWindow(win)
    img.save("shots/landscape_test.png")
    print("saved", img.width(), img.height())
    app.quit()


def boot():
    global win
    win = eng.rootObjects()[0]
    win.setProperty("width", int(os.environ.get("FT_W", "1000")))
    win.setProperty("height", int(os.environ.get("FT_H", "420")))
    tr.start("Landscape test", "correr", True)
    QTimer.singleShot(600, setup)


QTimer.singleShot(400, boot)
app.exec()