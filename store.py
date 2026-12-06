"""Almacenamiento de workouts, sesiones y exportación GPX.

Datos en ~/FitTrack:
  workouts.json          plantillas de entrenamiento
  sesiones/<id>.json     sesiones completas (con puntos GPS/HR)
  gpx/<id>.gpx           exportaciones GPX
"""
import json
import os
import re
import uuid
from datetime import datetime

from PySide6.QtCore import QObject, Signal, Slot

DATA_DIR = os.path.join(os.path.expanduser("~"), "FitTrack")
SESSIONS_DIR = os.path.join(DATA_DIR, "sesiones")
GPX_DIR = os.path.join(DATA_DIR, "gpx")
WORKOUTS_FILE = os.path.join(DATA_DIR, "workouts.json")

ACTIVITY_TYPES = {
    "correr":     {"label": "Correr",     "icon": "🏃", "outdoor": True},
    "bici":       {"label": "Bici",       "icon": "🚴", "outdoor": True},
    "caminar":    {"label": "Caminar",    "icon": "🚶", "outdoor": True},
    "senderismo": {"label": "Senderismo", "icon": "🥾", "outdoor": True},
    "trail":      {"label": "Trail",      "icon": "⛰️", "outdoor": True},
    "mtb":        {"label": "BTT",        "icon": "🚵", "outdoor": True},
    "gimnasio":   {"label": "Gimnasio",   "icon": "🏋️", "outdoor": False},
    "natacion":   {"label": "Natación",   "icon": "🏊", "outdoor": False},
    "otro":       {"label": "Otro",       "icon": "⚡", "outdoor": False},
}


def _ensure_dirs():
    os.makedirs(SESSIONS_DIR, exist_ok=True)
    os.makedirs(GPX_DIR, exist_ok=True)


def _esc(s):
    return (str(s).replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace('"', "&quot;"))


def _slug(s):
    return re.sub(r"[^A-Za-z0-9_\-]+", "_", s).strip("_") or "entreno"


class WorkoutStore(QObject):
    workoutsChanged = Signal()
    sessionsChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        _ensure_dirs()

    # ---------- workouts ----------
    @Slot(result='QVariantList')
    def getWorkouts(self):
        try:
            with open(WORKOUTS_FILE, "r", encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return []

    @Slot(str, str, bool, result=str)
    def addWorkout(self, name: str, actype: str, use_gps: bool):
        workouts = self.getWorkouts()
        w = {
            "id": uuid.uuid4().hex[:10],
            "name": name.strip() or "Entrenamiento",
            "type": actype if actype in ACTIVITY_TYPES else "otro",
            "gps": bool(use_gps),
        }
        workouts.append(w)
        with open(WORKOUTS_FILE, "w", encoding="utf-8") as f:
            json.dump(workouts, f, ensure_ascii=False, indent=2)
        self.workoutsChanged.emit()
        return w["id"]

    @Slot(str)
    def deleteWorkout(self, wid: str):
        workouts = [w for w in self.getWorkouts() if w["id"] != wid]
        with open(WORKOUTS_FILE, "w", encoding="utf-8") as f:
            json.dump(workouts, f, ensure_ascii=False, indent=2)
        self.workoutsChanged.emit()

    # ---------- sesiones ----------
    @Slot(result='QVariantList')
    def getSessions(self):
        _ensure_dirs()
        out = []
        try:
            for fn in sorted(os.listdir(SESSIONS_DIR), reverse=True):
                if not fn.endswith(".json"):
                    continue
                try:
                    with open(os.path.join(SESSIONS_DIR, fn), encoding="utf-8") as f:
                        s = json.load(f)
                    s["_file"] = fn[:-5]
                    out.append(s)
                except Exception:
                    continue
        except FileNotFoundError:
            pass
        return out

    @Slot('QVariantMap', result=str)
    def saveSession(self, session: dict):
        """Guarda la sesión devuelta por ActivityTracker.finish()."""
        _ensure_dirs()
        sid = datetime.now().strftime("%Y%m%d_%H%M%S") + "_" + _slug(session.get("name", "entreno"))
        session = dict(session)
        session["id"] = sid
        with open(os.path.join(SESSIONS_DIR, sid + ".json"), "w", encoding="utf-8") as f:
            json.dump(session, f, ensure_ascii=False)
        self.sessionsChanged.emit()
        return sid

    @Slot(str)
    def deleteSession(self, sid: str):
        for d, ext in ((SESSIONS_DIR, ".json"), (GPX_DIR, ".gpx")):
            p = os.path.join(d, sid + ext)
            if os.path.exists(p):
                os.remove(p)
        self.sessionsChanged.emit()

    @Slot(str, result='QVariantMap')
    def loadSession(self, sid: str):
        try:
            with open(os.path.join(SESSIONS_DIR, sid + ".json"), encoding="utf-8") as f:
                return json.load(f)
        except Exception:
            return {}

    # ---------- GPX ----------
    @Slot(str, result=str)
    def exportGpx(self, sid: str):
        """Genera el GPX de una sesión guardada y devuelve la ruta."""
        session = self.loadSession(sid)
        if not session:
            return ""
        name = session.get("name", "Entrenamiento")
        actype = session.get("type", "otro")
        meta = ACTIVITY_TYPES.get(actype, ACTIVITY_TYPES["otro"])
        created = session.get("created") or datetime.now().isoformat()

        lines = [
            '<?xml version="1.0" encoding="UTF-8"?>',
            '<gpx version="1.1" creator="FitTrack"',
            '  xmlns="http://www.topografix.com/GPX/1/1"',
            '  xmlns:gpxtpx="http://www.garmin.com/xmlschemas/TrackPointExtension/v1"',
            '  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"',
            '  xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">',
            "  <metadata>",
            f"    <name>{_esc(name)}</name>",
            f"    <time>{_esc(created)}</time>",
            "  </metadata>",
            "  <trk>",
            f"    <name>{_esc(name)}</name>",
            f"    <type>{_esc(meta['label'])}</type>",
            "    <trkseg>",
        ]
        n = 0
        for p in session.get("points", []):
            lat, lon = p.get("lat"), p.get("lon")
            if lat is None or lon is None:
                continue
            t = p.get("time") or ""
            if not t:
                try:
                    t = datetime.fromtimestamp(p.get("ts", 0)).isoformat()
                except Exception:
                    t = created
            lines.append(f'      <trkpt lat="{lat}" lon="{lon}">')
            if t:
                lines.append(f"        <time>{_esc(t)}</time>")
            hr = p.get("hr", 0)
            if hr:
                lines.append("        <extensions>")
                lines.append("          <gpxtpx:TrackPointExtension>")
                lines.append(f"            <gpxtpx:hr>{hr}</gpxtpx:hr>")
                lines.append("          </gpxtpx:TrackPointExtension>")
                lines.append("        </extensions>")
            lines.append("      </trkpt>")
            n += 1
        lines += ["    </trkseg>", "  </trk>", "</gpx>", ""]

        out = os.path.join(GPX_DIR, sid + ".gpx")
        with open(out, "w", encoding="utf-8") as f:
            f.write("\n".join(lines))
        self.sessionsChanged.emit()
        return out