#!/usr/bin/env python3
"""Offscreen check: Options page shows the Bangle card and BanglePopup opens.

Flow: home -> hamburger -> Opciones -> Bangle card button -> popup visible.
Saves shots/options_bangle.png as proof.

PySide quirk: the QML root wrapper can come back as a plain QWindow and
item wrappers may lose their QML types depending on first-touch order.
We re-cast the root with shiboken6.wrapInstance and traverse from
win.contentItem() so childItems() yield proper QML-type wrappers.
"""
import os, sys
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")

from PySide6.QtGui import QGuiApplication, QMouseEvent
from PySide6.QtCore import Qt, QPointF, QEvent, QTimer
from PySide6.QtQml import QQmlApplicationEngine
from PySide6.QtQuick import QQuickItem, QQuickWindow
import shiboken6

from hr_monitor import HeartRateMonitor
from tracker import ActivityTracker
from store import WorkoutStore
from profile import Profile
from i18n import I18n
from bangle_link import BangleLink

app = QGuiApplication(sys.argv)
hr, tr, st, pr = HeartRateMonitor(), ActivityTracker(), WorkoutStore(), Profile()
bangle = BangleLink(tr, hr, pr)
i18n_obj = I18n()  # keep refs: setContextProperty does not own QObjects

eng = QQmlApplicationEngine()
eng.addImportPath(os.path.join(HERE, "qml"))
ctx = eng.rootContext()
for name, obj in (("hrMonitor", hr), ("tracker", tr), ("store", st),
                  ("profile", pr), ("i18n", i18n_obj), ("bangle", bangle)):
    ctx.setContextProperty(name, obj)
eng.load(os.path.join(HERE, "qml", "main.qml"))
root = eng.rootObjects()[0]
if hasattr(root, "contentItem"):
    win = root
else:
    ptr = shiboken6.getCppPointer(root)
    win = shiboken6.wrapInstance(ptr[0] if isinstance(ptr, tuple) else ptr,
                                 QQuickWindow)
win.setWidth(480)
win.setHeight(900)


def all_items():
    out = []

    def rec(it):
        out.append(it)
        for ch in it.childItems():
            rec(ch)

    rec(win.contentItem())
    return out


def txt(it):
    try:
        return str(it.property("text") or "")
    except Exception:
        return ""


def find_text(sub, need_button=True):
    for it in all_items():
        t = txt(it)
        if sub in t and (not need_button
                         or "Button" in it.metaObject().className()):
            return it
    return None


def click(item):
    p = item.mapToScene(QPointF(item.width() / 2, item.height() / 2))
    for typ in (QEvent.MouseButtonPress, QEvent.MouseButtonRelease):
        ev = QMouseEvent(typ, QPointF(p.x(), p.y()),
                         Qt.LeftButton, Qt.LeftButton, Qt.NoModifier)
        app.sendEvent(win, ev)


def dump(label, keys):
    print("== after", label, flush=True)
    for it in all_items():
        t = txt(it)
        if t and any(k in t for k in keys):
            print("  ", repr(t[:50]), it.metaObject().className(),
                  flush=True)


def snap(name):
    out = os.path.join(HERE, "shots", name)
    os.makedirs(os.path.join(HERE, "shots"), exist_ok=True)
    QQuickWindow.grabWindow(win).save(out)
    print("saved shots/" + name, flush=True)


def step_menu():
    items = all_items()
    print("scene items:", len(items), flush=True)
    ham = find_text("\u2630")  # ☰
    print("hamburger found:", bool(ham), flush=True)
    if not ham:
        app.quit()
        return
    click(ham)
    QTimer.singleShot(500, step_options)


def step_options():
    dump("hamburger", ("Opciones", "Options", "Men"))
    # diagnostics: all non-empty texts + overlay children
    its = all_items()
    print("items now:", len(its), flush=True)
    for it in its:
        if "Overlay" in it.metaObject().className():
            print("overlay children:", len(it.childItems()), flush=True)
            for ch in it.childItems():
                print("  pop:", ch.metaObject().className(),
                      "vis:", ch.property("visible"), flush=True)
                def rec2(x, d=1):
                    if d <= 4:
                        mo = x.metaObject()
                        props = []
                        for i in range(mo.propertyCount()):
                            p = mo.property(i)
                            if p.name() in ("text", "QT_ANNOTATION_TEXT"):
                                try:
                                    props.append((p.name(), str(x.property(p.name()))[:40]))
                                except Exception as e:
                                    props.append((p.name(), "ERR " + str(e)[:30]))
                        print("    "*d + mo.className() + " " + str(props), flush=True)
                    for c in x.childItems():
                        if d < 5:
                            rec2(c, d+1)
                rec2(ch)

    opt = find_text("Opciones") or find_text("Options")
    print("options item found:", bool(opt), flush=True)
    if not opt:
        app.quit()
        return
    click(opt)
    QTimer.singleShot(800, step_bangle)


def step_bangle():
    labels = [it for it in all_items() if "Bangle" in txt(it)]
    print("items mentioning Bangle:", len(labels), flush=True)
    for it in labels:
        print("   ", repr(txt(it)[:60]), it.metaObject().className(),
              flush=True)
    if not labels:
        print("FAIL: no Bangle text on Options page", flush=True)
        app.quit()
        return

    def y_of(it):
        return it.mapToScene(QPointF(0, 0)).y()

    ref_y = min(y_of(l) for l in labels)
    target = None
    for it in all_items():
        t = txt(it)
        if "Button" in it.metaObject().className() and y_of(it) > ref_y \
                and ("Descubrir" in t or "etect" in t or "escub" in t):
            target = it
            break
    print("bangle card button found:", bool(target),
          repr(txt(target)) if target else "", flush=True)
    if not target:
        app.quit()
        return
    click(target)
    QTimer.singleShot(600, step_popup)


def step_popup():
    dump("bangle popup", ("Bangle", "Scan", "Escanear", "Disconnect",
                          "Desconectar", "Esperando", "Conectar"))
    print("bangle.connected:", bangle.connected,
          "| statusText:", bangle.statusText, flush=True)
    snap("options_bangle.png")
    app.quit()


QTimer.singleShot(1200, step_menu)
app.exec()