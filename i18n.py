"""Internacionalización: diccionarios ES/EN y conmutación en caliente.

Expone la traducción del idioma activo como propiedad QML `t` (mapa
llave->cadena). Al cambiar `lang`, `t` se reasigna y todos los bindings QML
que leen `i18n.t` se reevalúan. La preferencia se persiste en
~/FitTrack/settings.json.
"""
import json
import os

ES = {
    # home / navegación
    "history": "Historial",
    "close": "Cerrar",
    "options": "Opciones",
    "optionsBtn": "⚙  Opciones",
    "menu": "Menú",
    "myWorkouts": "Mis entrenamientos",
    "emptyHome": "Aún no hay entrenamientos.\nCrea uno con el botón de abajo.",
    "newWorkoutBtn": "＋  Nuevo entrenamiento",
    "newWorkout": "Nuevo entrenamiento",
    "saveWorkout": "Guardar entrenamiento",
    "nameLabel": "Nombre",
    "namePlaceholder": "p. ej. series de intervalos, rodaje suave…",
    "typeLabel": "Tipo de actividad",
    "gpsToggle": "Registrar GPS (distancia, ritmo, ruta GPX)",
    # historial
    "emptyHistory": "Sin sesiones guardadas todavía.\nCompleta un entrenamiento para verlo aquí.",
    "exportGpx": "⬇  Exportar GPX",
    "gpxSaved": "GPX guardado:\n",
    "noGpxPoints": "Sin puntos GPS",
    # dashboard
    "running": "EN CURSO",
    "paused": "EN PAUSA",
    "resume": "▶  Reanudar",
    "pauseBtn": "⏸  Pausar",
    "finishBtn": "■  Finalizar",
    "finishQ": "¿Finalizar entrenamiento?",
    "durLabel": "Duración: ",
    "distLabel": "   ·   Distancia: ",
    "keepGoing": "Seguir",
    "saveBtn": "Guardar",
    "emptySession": "Sesión vacía, no se guardó.",
    "hrUnit": "ppm",
    "hrNotConnected": "H9 no conectada",
    "hrMaxLabel": "FC máx ",
    "hrAvgLabel": "FC media ",
    "hrMaxWord": "FCmáx",
    "zoneHint": "Pon tu edad en ☰ → Opciones para ver la zona",
    "mDistance": "Distancia",
    "mSpeed": "Velocidad",
    "mPace": "Ritmo",
    "mAvgSpeed": "Vel. media",
    "mAvgPace": "Ritmo medio",
    "mMaxSpeed": "Vel. máx",
    "durL": "Duración",
    "distL": "Distancia",
    "hrAvgL": "FC media",
    "hrMaxL": "FC máx",
    "gpsActive": "● GPS activo (±",
    "gpsWaiting": "○ Esperando señal GPS…",
    # pulsómetro
    "hrMonitorTitle": "Pulsómetro (Polar H9)",
    "hrInstr": "Pon la pulsación en el pecho y pulsa escanear. "
               "Si no aparece, empareja antes el H9 en los ajustes Bluetooth del sistema.",
    "scanning": "Escaneando…",
    "scanBtn": "🔍  Escanear",
    "disconnect": "Desconectar",
    "connect": "Conectar",
    "hrEmpty": "Pulsa «Escanear» para buscar dispositivos BLE.",
    "connectedPrefix": "● Conectado — ",
    "notConnected": "○ Sin conectar",
    "discoverBtn": "🔍  Descubrir y conectar",
    # opciones / perfil
    "yourData": "TUS DATOS",
    "sex": "Sexo",
    "man": "Hombre",
    "woman": "Mujer",
    "age": "Edad",
    "yearsPlaceholder": "años",
    "height": "Altura",
    "weight": "Peso",
    "language": "IDIOMA",
    "hrMaxTitle": "FRECUENCIA CARDÍACA MÁXIMA ESTIMADA",
    "tanakaHint": "Fórmula de Tanaka (208 − 0,7 × edad). Se usa para las zonas del dashboard.",
    "ageHint": "Introduce tu edad para calcular tu FC máxima.",
    "zonesTitle": "ZONAS DE ENTRENAMIENTO",
    "saveProfile": "💾  Guardar perfil",
    # tipos de actividad
    "type.correr": "Correr",
    "type.bici": "Bici",
    "type.caminar": "Caminar",
    "type.senderismo": "Senderismo",
    "type.trail": "Trail",
    "type.mtb": "BTT",
    "type.gimnasio": "Gimnasio",
    "type.natacion": "Natación",
    "type.otro": "Otro",
    # zonas de entrenamiento
    "zone.z0": "Muy suave",
    "zone.z1": "Z1 · Recup.",
    "zone.z2": "Z2 · Aeróbico",
    "zone.z3": "Z3 · Tempo",
    "zone.z4": "Z4 · Umbral",
    "zone.z5": "Z5 · VO2máx",
}

EN = {
    "history": "History",
    "close": "Close",
    "options": "Options",
    "optionsBtn": "⚙  Options",
    "menu": "Menu",
    "myWorkouts": "My workouts",
    "emptyHome": "No workouts yet.\nCreate one with the button below.",
    "newWorkoutBtn": "+  New workout",
    "newWorkout": "New workout",
    "saveWorkout": "Save workout",
    "nameLabel": "Name",
    "namePlaceholder": "e.g. interval training, easy run…",
    "typeLabel": "Activity type",
    "gpsToggle": "Record GPS (distance, pace, GPX route)",
    "emptyHistory": "No sessions saved yet.\nFinish a workout to see it here.",
    "exportGpx": "⬇  Export GPX",
    "gpxSaved": "GPX saved:\n",
    "noGpxPoints": "No GPS points",
    "running": "LIVE",
    "paused": "PAUSED",
    "resume": "▶  Resume",
    "pauseBtn": "⏸  Pause",
    "finishBtn": "■  Finish",
    "finishQ": "Finish workout?",
    "durLabel": "Duration: ",
    "distLabel": "   ·   Distance: ",
    "keepGoing": "Keep going",
    "saveBtn": "Save",
    "emptySession": "Empty session, not saved.",
    "hrUnit": "bpm",
    "hrNotConnected": "H9 not connected",
    "hrMaxLabel": "Max HR ",
    "hrAvgLabel": "Avg HR ",
    "hrMaxWord": "max HR",
    "zoneHint": "Set your age in ☰ → Options to see your zone",
    "mDistance": "Distance",
    "mSpeed": "Speed",
    "mPace": "Pace",
    "mAvgSpeed": "Avg speed",
    "mAvgPace": "Avg pace",
    "mMaxSpeed": "Max speed",
    "durL": "Duration",
    "distL": "Distance",
    "hrAvgL": "Avg HR",
    "hrMaxL": "Max HR",
    "gpsActive": "● GPS active (±",
    "gpsWaiting": "○ Waiting for GPS signal…",
    "hrMonitorTitle": "Heart rate monitor (Polar H9)",
    "hrInstr": "Place the strap on your chest and press scan. "
               "If it doesn't appear, pair the H9 first in your system Bluetooth settings.",
    "scanning": "Scanning…",
    "scanBtn": "🔍  Scan",
    "disconnect": "Disconnect",
    "connect": "Connect",
    "hrEmpty": "Press \"Scan\" to look for BLE devices.",
    "connectedPrefix": "● Connected — ",
    "notConnected": "○ Not connected",
    "discoverBtn": "🔍  Discover and connect",
    "yourData": "YOUR DATA",
    "sex": "Sex",
    "man": "Male",
    "woman": "Female",
    "age": "Age",
    "yearsPlaceholder": "years",
    "height": "Height",
    "weight": "Weight",
    "language": "LANGUAGE",
    "hrMaxTitle": "ESTIMATED MAX HEART RATE",
    "tanakaHint": "Tanaka formula (208 − 0.7 × age). Used for the dashboard zones.",
    "ageHint": "Enter your age to compute your max HR.",
    "zonesTitle": "TRAINING ZONES",
    "saveProfile": "💾  Save profile",
    "type.correr": "Running",
    "type.bici": "Cycling",
    "type.caminar": "Walking",
    "type.senderismo": "Hiking",
    "type.trail": "Trail",
    "type.mtb": "MTB",
    "type.gimnasio": "Gym",
    "type.natacion": "Swimming",
    "type.otro": "Other",
    "zone.z0": "Very light",
    "zone.z1": "Z1 · Recovery",
    "zone.z2": "Z2 · Aerobic",
    "zone.z3": "Z3 · Tempo",
    "zone.z4": "Z4 · Threshold",
    "zone.z5": "Z5 · VO2max",
}

DICTS = {"es": ES, "en": EN}
SETTINGS = os.path.expanduser("~/FitTrack/settings.json")


from PySide6.QtCore import QObject, Property, Signal, Slot


class I18n(QObject):
    """Traducciones del idioma activo; `t` cambia con `lang` y re-evalúa los bindings."""

    tChanged = Signal()
    langChanged = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._lang = "es"
        try:
            with open(SETTINGS, encoding="utf-8") as f:
                code = json.load(f).get("lang", "es")
                if code in DICTS:
                    self._lang = code
        except Exception:
            pass

    def _get_t(self):
        return DICTS[self._lang]

    def _get_lang(self):
        return self._lang

    t = Property("QVariantMap", _get_t, notify=tChanged)
    lang = Property("QString", _get_lang, notify=langChanged)

    @Slot(str)
    def setLang(self, code):
        if code in DICTS and code != self._lang:
            self._lang = code
            self.tChanged.emit()
            self.langChanged.emit()
            try:
                os.makedirs(os.path.dirname(SETTINGS), exist_ok=True)
                with open(SETTINGS, "w", encoding="utf-8") as f:
                    json.dump({"lang": code}, f)
            except Exception:
                pass