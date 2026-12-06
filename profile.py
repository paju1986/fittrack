"""Perfil del usuario: datos físicos y persistencia en ~/FitTrack/profile.json.

La FC máxima se calcula en QML (theme.js, fórmula de Tanaka) a partir de la
edad guardada aquí; este módulo sólo almacena y expone los datos.
"""
import json
import os

from PySide6.QtCore import QObject, Property, Signal, Slot

DATA_DIR = os.path.expanduser("~/FitTrack")
PROFILE_FILE = os.path.join(DATA_DIR, "profile.json")


class Profile(QObject):
    profileChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._weight = 0.0
        self._height = 0.0
        self._sex = "hombre"
        self._age = 0
        self._load()

    # ---------- propiedades ----------
    def getWeight(self): return self._weight
    def getHeight(self): return self._height
    def getSex(self): return self._sex
    def getAge(self): return self._age

    weight = Property(float, getWeight, notify=profileChanged)
    height = Property(float, getHeight, notify=profileChanged)
    sex = Property(str, getSex, notify=profileChanged)
    age = Property(int, getAge, notify=profileChanged)

    # ---------- API ----------
    @Slot(result='QVariantMap')
    def getProfile(self):
        return {"weight": self._weight, "height": self._height,
                "sex": self._sex, "age": self._age}

    @Slot(float, float, str, int)
    def saveProfile(self, weight, height, sex, age):
        self._weight = float(weight) if weight else 0.0
        self._height = float(height) if height else 0.0
        self._sex = sex if sex in ("hombre", "mujer") else "hombre"
        self._age = int(age) if age and int(age) > 0 else 0
        self._save()
        self.profileChanged.emit()

    # ---------- persistencia ----------
    def _load(self):
        try:
            with open(PROFILE_FILE, "r", encoding="utf-8") as f:
                d = json.load(f)
            self._weight = float(d.get("weight", 0) or 0)
            self._height = float(d.get("height", 0) or 0)
            self._sex = d.get("sex", "hombre")
            self._age = int(d.get("age", 0) or 0)
        except Exception:
            pass

    def _save(self):
        os.makedirs(DATA_DIR, exist_ok=True)
        d = {"weight": self._weight, "height": self._height,
             "sex": self._sex, "age": self._age}
        with open(PROFILE_FILE, "w", encoding="utf-8") as f:
            json.dump(d, f, indent=2, ensure_ascii=False)