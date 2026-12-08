#!/usr/bin/env python3
"""Simulates real clicks (QMouseEvent) on buttons and reports StackView state."""
import os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
# real platform (same as screenshot.py)
from PySide6.QtGui import QGuiApplication, QMouseEvent
from PySide6.QtCore import Qt, QPoint, QPointF, QEvent, QTimer
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickWindow  # needed for the correct wrapper

app = QGuiApplication(sys.argv)
from PySide6.QtCore import qInstallMessageHandler
def _mh(t, c, m): print("QT:", m, file=sys.stderr)
qInstallMessageHandler(_mh)
from hr_monitor import HeartRateMonitor
from tracker import ActivityTracker
from store import WorkoutStore
from profile import Profile
from i18n import I18n
from bangle_link import BangleLink
hr, tr, st = HeartRateMonitor(), ActivityTracker(), WorkoutStore()
pr = Profile()
eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE, "qml"))
ctx = eng.rootContext()
ctx.setContextProperty("hrMonitor", hr)
ctx.setContextProperty("tracker", tr)
ctx.setContextProperty("store", st)
ctx.setContextProperty("profile", pr)
i18n_obj = I18n()
ctx.setContextProperty("i18n", i18n_obj)
bangle_obj = BangleLink(tr, hr, pr)
ctx.setContextProperty("bangle", bangle_obj)
eng.load(os.path.join(HERE, "qml", "main.qml"))
win = eng.rootObjects()[0]
print("type win:", type(win))

def iter_items(item):
    yield item
    for ch in item.childItems():
        yield from iter_items(ch)

def find_button(text):
    for it in iter_items(win.contentItem()):
        try:
            t = it.property("text")
        except Exception:
            continue
        if t and text in str(t) and "Button" in it.metaObject().className():
            return it
    return None

def click(item):
    try:
        item.clicked.connect(lambda: print("  >> clicked signal emitido"))
    except Exception:
        pass
    pos = item.mapToScene(QPoint(int(item.width() / 2), int(item.height() / 2)))
    gp = QPointF(pos.x(), pos.y())
    print("  click en", pos.x(), pos.y(), "tam", item.width(), item.height())
    for typ in (QEvent.MouseButtonPress, QEvent.MouseButtonRelease):
        ev = QMouseEvent(typ, gp, Qt.LeftButton, Qt.LeftButton, Qt.NoModifier)
        app.sendEvent(win, ev)
    sv = win.property("stack")
    print("  depth tras click:", sv.property("depth"))

def snap(name):
    out = os.path.join(HERE, "shots", name)
    os.makedirs(os.path.join(HERE, "shots"), exist_ok=True)
    QQuickWindow.grabWindow(win).save(out); print("guardado shots/" + name)

def report_after(label):
    snap(f"click_{label}.png")

def step1():
    snap("click_inicial.png")
    btn = find_button("Nuevo entrenamiento")
    print("boton 'Nuevo entrenamiento' encontrado:", bool(btn))
    if not btn:
        app.quit(); return
    click(btn)
    QTimer.singleShot(600, lambda: (report_after("Nuevo"), step2()))

def step2():
    back = find_button("←")
    print("boton '←' encontrado:", bool(back))
    if back:
        click(back)
    QTimer.singleShot(600, step3)

def step3():
    btn = find_button("Historial")
    print("boton 'Historial' encontrado:", bool(btn))
    if not btn:
        app.quit(); return
    click(btn)
    QTimer.singleShot(600, lambda: (report_after("Historial"), step4()))

def step4():
    back = find_button("←")
    if back:
        click(back)
    QTimer.singleShot(600, step5)

def step5():
    btn = find_button("▶")
    print("boton '▶' encontrado:", bool(btn))
    if not btn:
        app.quit(); return
    click(btn)
    QTimer.singleShot(600, lambda: (report_after("Dashboard"), app.quit()))

QTimer.singleShot(800, step1)
app.exec()