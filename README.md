# FitTrack

App de entrenamiento para móvil (Qt Quick / QML + PySide6) que se conecta a
tu pulsómetro **Polar H9** por Bluetooth LE, trackea tus actividades con GPS y
te las presenta en un dashboard en vivo: cronómetro, pulsaciones, distancia,
velocidad, ritmo y trazado en el mapa. Todo exportable a **GPX** con tus
pulsaciones incrustadas.

| Home | Dashboard | Historial | Opciones |
|---|---|---|---|
| ![home](docs/01_home.png) | ![dashboard](docs/02_dashboard.png) | ![history](docs/03_history.png) | ![options](docs/04_options.png) |

## Características

- **Polar H9 por BLE**: escaneo, conexión GATT (servicio 0x180D, medición
  0x2A37 con notificaciones) y decodificación de pulsaciones 8/16 bits.
- **Workouts**: crea entrenamientos con nombre y tipo de actividad (correr,
  bici, caminar, senderismo, trail, BTT, gimnasio, natación, otro); las
  actividades de exterior registran GPS.
- **Tracker en vivo**: cronómetro con pausa/reanudación, distancia (haversine),
  velocidad instantánea/media/máxima, ritmo min/km, precisión y filtrado de
  puntos imprecisos.
- **Dashboard tipo cockpit**: cronómetro grande, FC con zona de entrenamiento
  en color, métricas y mini-mapa con el trazado en tiempo real.
- **Perfil y zonas de FC**: en ☰ → Opciones introduces sexo, edad, altura y
  peso; la app estima tu **FC máxima** (fórmula de Tanaka `208 − 0,7 × edad`)
  y genera tus 6 zonas de entrenamiento (Z1 recuperación → Z5 VO2máx). El
  dashboard te indica en qué zona estás mientras entrenas.
- **Historial y GPX**: sesiones guardadas en JSON con estadísticas y
  exportación a **GPX 1.1** válida (cada punto con hora y pulsación vía
  `gpxtpx:TrackPointExtension`), compatible con Garmin/Strava.
- **Interfaz adaptable a móvil**: layouts anclados y controles táctiles
  grandes; tema oscuro.

## Requisitos

- Python ≥ 3.10 y **PySide6 ≥ 6.5** (`pip install -r requirements.txt`).
  La wheel oficial de PySide6 incluye `QtBluetooth` y `QtPositioning`.
- Adaptador Bluetooth LE (para el H9) y GPS (en móvil; en escritorio el GPS
  del sistema o none).
- Empareja el **Polar H9** antes desde los ajustes Bluetooth del sistema; la
  app hace el escaneo y la conexión GATT.

## Uso

```bash
git clone https://github.com/paju1986/fittrack.git
cd fittrack
pip install -r requirements.txt
./run.sh            # o: python3 main.py
```

1. Pulsa el chip **H9**… ahora vive en ☰ → **Opciones** → *Pulsómetro (Polar
   H9)* → **Descubrir y conectar**.
2. Configura tu perfil en ☰ → **Opciones** (sexo, edad, altura, peso) para
   ver tus zonas de FC.
3. Inicia un workout con ▶ y entrena mirando el dashboard.
4. Al finalizar se guarda en el historial; desde el historial puedes exportar
   cada sesión a GPX.

## Estructura

```
main.py            arranque (QGuiApplication + engine QML)
hr_monitor.py      HeartRateMonitor: BLE Polar H9 (QBluetooth)
tracker.py         ActivityTracker: cronómetro, GPS, métricas, FC
store.py           WorkoutStore: workouts, sesiones JSON, exportación GPX
profile.py         Profile: datos de usuario y persistencia
qml/               interfaz (HomePage, DashboardPage, OptionsPage, HistoryPage…)
tools/screenshot.py  capturas de las pantallas (dev)
docs/              capturas de este README
```

Los datos quedan en `~/FitTrack/` (`workouts.json`, `sesiones/*.json`,
`gpx/*.gpx`, `profile.json`).

## Licencia

GPL-3.0 — ver [LICENSE](LICENSE).