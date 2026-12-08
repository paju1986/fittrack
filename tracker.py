"""Workout session tracking: time, GPS, distance, speed, pace and heart rate.

Emits observable properties for QML and accumulates track points
for GPX export.
"""
import math
import time
from datetime import datetime, timezone

from PySide6.QtCore import QObject, Signal, Property, QTimer, Slot
from PySide6.QtPositioning import (
    QGeoPositionInfoSource,
    QGeoPositionInfo,
)

IDLE, RUNNING, PAUSED = 0, 1, 2

OUTDOOR_TYPES = ("correr", "bici", "caminar", "senderismo", "trail", "mtb")


def haversine(lat1, lon1, lat2, lon2):
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp = math.radians(lat2 - lat1)
    dl = math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


class ActivityTracker(QObject):
    stateChanged = Signal()
    statsChanged = Signal()
    gpsChanged = Signal()
    trackPointAdded = Signal(float, float, float)  # lat, lon, dist_m

    def __init__(self, parent=None):
        super().__init__(parent)
        self._state = IDLE
        self._name = ""
        self._type = "otro"
        self._use_gps = False
        self._waiting_gps = False
        self._start_ts = 0.0
        self._elapsed = 0            # accumulated seconds (excluding pauses)
        self._waiting_gps = False       # waiting for first GPS fix before timing
        self._paused_at = 0.0
        self._distance = 0.0
        self._max_speed = 0.0
        self._hr = 0
        self._hr_min = 0
        self._hr_max = 0
        self._hr_sum = 0
        self._hr_n = 0
        self._points = []            # [{lat, lon, t, dist, hr, speed}]
        self._last_fix = None        # (lat, lon, t)
        self._has_fix = False
        self._accuracy = -1.0
        self._lat = 0.0
        self._lon = 0.0
        self._gps_source = None

        self._tick = QTimer(self)
        self._tick.setInterval(1000)
        self._tick.timeout.connect(self._on_tick)

    # ---------- properties ----------
    def getState(self): return self._state
    def getName(self): return self._name
    def getType(self): return self._type
    def getElapsed(self): return int(self._elapsed)
    def getDistance(self): return self._distance
    def getSpeed(self):
        if self._points and self._state == RUNNING:
            return self._points[-1].get("speed", 0.0)
        return 0.0
    def getAvgSpeed(self):
        return self._distance / self._elapsed if self._elapsed > 0 else 0.0
    def getMaxSpeed(self): return self._max_speed
    def getHr(self): return self._hr
    def getHrMin(self): return self._hr_min
    def getHrMax(self): return self._hr_max
    def getHrAvg(self): return int(self._hr_sum / self._hr_n) if self._hr_n else 0
    def getUseGps(self): return self._use_gps
    def getHasFix(self): return self._has_fix
    def getAccuracy(self): return self._accuracy
    def getLat(self): return self._lat
    def getLon(self): return self._lon
    def getPointCount(self): return len(self._points)

    state = Property(int, getState, notify=stateChanged)
    active = Property(bool, lambda: self._state != IDLE, notify=stateChanged)
    name = Property(str, getName, notify=stateChanged)
    activityType = Property(str, getType, notify=stateChanged)
    elapsed = Property(int, getElapsed, notify=statsChanged)
    distance = Property(float, getDistance, notify=statsChanged)
    speed = Property(float, getSpeed, notify=statsChanged)
    avgSpeed = Property(float, getAvgSpeed, notify=statsChanged)
    maxSpeed = Property(float, getMaxSpeed, notify=statsChanged)
    hr = Property(int, getHr, notify=statsChanged)
    hrMin = Property(int, getHrMin, notify=statsChanged)
    hrMax = Property(int, getHrMax, notify=statsChanged)
    hrAvg = Property(int, getHrAvg, notify=statsChanged)
    useGps = Property(bool, getUseGps, notify=gpsChanged)
    waitingGps = Property(bool, lambda self: self._waiting_gps, notify=gpsChanged)
    hasGpsFix = Property(bool, getHasFix, notify=gpsChanged)
    accuracy = Property(float, getAccuracy, notify=gpsChanged)
    latitude = Property(float, getLat, notify=gpsChanged)
    longitude = Property(float, getLon, notify=gpsChanged)
    pointCount = Property(int, getPointCount, notify=statsChanged)

    # ---------- session control ----------
    @Slot(str, str, bool)
    def start(self, name: str, actype: str, use_gps: bool):
        self.reset()
        self._name = name
        self._type = actype
        self._use_gps = bool(use_gps) and actype in OUTDOOR_TYPES
        self._waiting_gps = self._use_gps
        self._state = RUNNING
        self._start_ts = time.time() if not self._waiting_gps else 0.0
        self._tick.start()
        if self._use_gps:
            self._open_gps()
        self.stateChanged.emit()
        self.gpsChanged.emit()
        self.statsChanged.emit()

    @Slot()
    def pause(self):
        if self._state == RUNNING:
            # freeze the exact accumulated time (tick only runs every 1 s)
            self._elapsed = time.time() - self._start_ts
            self._state = PAUSED
            self._paused_at = time.time()
            self.stateChanged.emit()
            self.statsChanged.emit()

    @Slot()
    def resume(self):
        if self._state == PAUSED:
            # re-base the start so elapsed = accumulated + time since resume
            self._start_ts = time.time() - self._elapsed
            self._paused_at = 0.0
            self._state = RUNNING
            self.stateChanged.emit()
            self.statsChanged.emit()

    @Slot(result='QVariantMap')
    def finish(self):
        """Returns a dict with the full session and goes back to IDLE."""
        session = {
            "name": self._name,
            "type": self._type,
            "gps": self._use_gps,
            "created": datetime.now(timezone.utc).astimezone().isoformat(),
            "duration": int(self._elapsed),
            "distance": round(self._distance, 1),
            "avg_speed": round(self.getAvgSpeed(), 3),
            "max_speed": round(self._max_speed, 3),
            "hr_avg": self.getHrAvg(),
            "hr_min": self._hr_min,
            "hr_max": self._hr_max,
            "points": [
                {
                    "lat": round(p["lat"], 6),
                    "lon": round(p["lon"], 6),
                    "time": p["t"],
                    "dist": round(p["dist"], 1),
                    "hr": p.get("hr", 0),
                    "speed": round(p.get("speed", 0.0), 3),
                }
                for p in self._points
            ],
        }
        self._stop_everything()
        return session

    @Slot()
    def cancel(self):
        self._stop_everything()

    @Slot()
    def reset(self):
        self._stop_everything()

    def _stop_everything(self):
        self._tick.stop()
        self._close_gps()
        self._state = IDLE
        self._name = ""
        self._type = "otro"
        self._use_gps = False
        self._elapsed = 0
        self._paused_at = 0.0
        self._distance = 0.0
        self._max_speed = 0.0
        self._hr = 0
        self._hr_min = self._hr_max = self._hr_sum = self._hr_n = 0
        self._points = []
        self._last_fix = None
        self._has_fix = False
        self._accuracy = -1.0
        self.stateChanged.emit()
        self.gpsChanged.emit()
        self.statsChanged.emit()

    # ---------- heart rate ----------
    @Slot(int)
    def setHeartRate(self, bpm: int):
        if self._state == IDLE or bpm <= 0:
            return
        self._hr = bpm
        if self._state == RUNNING:
            self._hr_min = bpm if self._hr_min == 0 else min(self._hr_min, bpm)
            self._hr_max = max(self._hr_max, bpm)
            self._hr_sum += bpm
            self._hr_n += 1
        self.statsChanged.emit()

    @Slot(result='QVariantList')
    def getTrackPoints(self):
        return [{"lat": p["lat"], "lon": p["lon"], "dist": p["dist"]}
                for p in self._points]

    # ---------- GPS ----------
    def _open_gps(self):
        try:
            self._gps_source = QGeoPositionInfoSource.createDefaultSource(self)
            if self._gps_source:
                self._gps_source.setPreferredPositioningMethods(
                    QGeoPositionInfoSource.SatellitePositioningMethods)
                self._gps_source.setUpdateInterval(1000)
                self._gps_source.positionUpdated.connect(self._on_position)
                self._gps_source.startUpdates()
        except Exception:
            self._gps_source = None

    def _close_gps(self):
        if self._gps_source:
            try:
                self._gps_source.stopUpdates()
            except Exception:
                pass
            self._gps_source = None
        self._has_fix = False
        self.gpsChanged.emit()

    @Slot()
    def skipGpsWait(self):
        """Skip the GPS wait and start timing right away."""
        if self._waiting_gps:
            self._waiting_gps = False
            self._start_ts = time.time() - self._elapsed
            self.gpsChanged.emit()
            self.statsChanged.emit()

    def _on_position(self, pos: QGeoPositionInfo):
        if self._state != RUNNING or not self._use_gps:
            return
        if not pos.isValid():
            return
        coord = pos.coordinate()
        lat, lon = coord.latitude(), coord.longitude()
        acc = 99.0
        if pos.hasAttribute(QGeoPositionInfo.Attribute.HorizontalAccuracy):
            acc = pos.attribute(QGeoPositionInfo.Attribute.HorizontalAccuracy)
        ts = pos.timestamp().toSecsSinceEpoch() or time.time()
        self._lat, self._lon = lat, lon
        self._accuracy = acc
        self._has_fix = True
        if self._waiting_gps:
            self._waiting_gps = False
            self._start_ts = time.time() - self._elapsed
        self.gpsChanged.emit()

        # filter imprecise points
        if acc > 40:
            return

        speed = 0.0
        if self._last_fix:
            d = haversine(self._last_fix[0], self._last_fix[1], lat, lon)
            dt = max(ts - self._last_fix[2], 1)
            # discard impossible jumps (>30 m/s ~ 108 km/h)
            if d / dt < 30:
                speed = d / dt
                self._distance += d
                self._max_speed = max(self._max_speed, speed)

        point = {
            "lat": lat, "lon": lon, "t": pos.timestamp().toString(),
            "ts": ts, "dist": self._distance,
            "hr": self._hr, "speed": speed,
        }
        self._points.append(point)
        self._last_fix = (lat, lon, ts)
        self.trackPointAdded.emit(lat, lon, self._distance)
        self.statsChanged.emit()

    # ---------- tick ----------
    def _on_tick(self):
        if self._state == RUNNING and not self._waiting_gps:
            self._elapsed = time.time() - self._start_ts
            self.statsChanged.emit()