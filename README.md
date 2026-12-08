# FitTrack

Mobile-friendly workout app (Qt Quick / QML + PySide6) that connects to your
**Polar H9** heart rate strap over Bluetooth LE, tracks outdoor activities
with GPS and presents everything in a live dashboard: timer, heart rate,
distance, speed, pace and a real-time track map. Everything is exportable to
**GPX** with your heart rate embedded.

| Home | Dashboard | History | Options |
|---|---|---|---|
| ![home](docs/01_home.png) | ![dashboard](docs/02_dashboard.png) | ![history](docs/03_history.png) | ![options](docs/04_options.png) |

## Features

- **Polar H9 over BLE**: scanning, GATT connection (Heart Rate service
  0x180D, Measurement characteristic 0x2A37 with notifications) and 8/16-bit
  heart rate decoding.
- **Workouts**: create trainings with a name and activity type (running,
  cycling, walking, hiking, trail, MTB, gym, swimming, other); outdoor
  activities record GPS.
- **Live tracker**: timer with pause/resume, distance (haversine),
  instant/average/max speed, pace in min/km, accuracy filtering and
  imprecise-point filtering.
- **Cockpit-style dashboard**: big timer, heart rate with color-coded
  training zone, metrics and a mini-map with the live track.
- **Profile & HR zones**: in ☰ → Options enter sex, age, height and weight;
  the app estimates your **max HR** (Tanaka formula `208 − 0.7 × age`) and
  generates your six training zones (Z1 recovery → Z5 VO2max). The dashboard
  tells you which zone you are in while you train.
- **History & GPX**: sessions stored as JSON with statistics, exportable to
  valid **GPX 1.1** (every track point with time and heart rate via
  `gpxtpx:TrackPointExtension`), compatible with Garmin/Strava.
- **Mobile-adaptable UI**: anchored layouts and large touch controls; dark
  theme. **Multilingual**: 10 languages (ES, EN, FR, IT, DE, RU, ZH, PT, RO,
  JA), switchable live from Options → Language combo.
- **Bangle.js 2 companion**: FitTrack connects over BLE to a Bangle.js 2
  running the bundled watch app and pushes live HR, timer, distance, speed,
  average HR and training zone (see below).

## Flatpak

The app ships as a Flatpak (`io.github.paju1986.FitTrack`). The manifest lives
in `packaging/flatpak/` and vendors the PySide6 wheels plus the krb5 source
(the bundled QtNetwork needs `libgssapi_krb5`, which the freedesktop runtime
does not provide, so krb5 is compiled inside the build).

```bash
# build and install (user)
flatpak run org.flatpak.Builder --user --install --force-clean \
    build-dir packaging/flatpak/io.github.paju1986.FitTrack.yml

# run
flatpak run io.github.paju1986.FitTrack
```

Permissions: Wayland/X11, BlueZ (Polar H9 over BLE), geoclue2 (GPS) and
`~/FitTrack` (shared with the desktop install).

## Prebuilt aarch64 bundle

`dist/fittrack-aarch64.flatpak` is a ready-to-install bundle built natively on
arm64 (PostmarketOS/Nura). Install it with:

```bash
flatpak install --user dist/fittrack-aarch64.flatpak   # needs org.freedesktop.Platform//26.08
flatpak run io.github.paju1986.FitTrack
```

Rebuilding the aarch64 bundle from source is described in the Flatpak section
above; it was produced on an arm64 machine with `flatpak-builder` plus
`flatpak build-bundle --arch=aarch64`.

## Bangle.js 2 watch companion

The `bangle/fittrack/` folder contains an Espruino app for the **Bangle.js 2**
that turns the watch into a live display of your workout:

- big heart rate + colored training zone bar
- timer (mm:ss), distance (km), speed (km/h) and average HR

Install it on the watch with the [Bangle.js Web IDE /
Bangle Tools](https://banglejs.com/apps/) (copy `bangle/fittrack/app.js` and
`metadata.json` to the device, e.g. via the IDE's "Upload" or
`nrfutil`/`esptool`-free loader). The watch advertises as **FitTrackWatch**
and runs a tiny GATT server (service `0xFFF0`, writable characteristic
`0xFFF1`).

Then in the FitTrack phone app open **☰ → Options → Bangle.js watch (BLE)**
and press discover: any device advertising `FitTrackWatch` is listed and
auto-reconnects afterwards. While a workout runs, the phone writes a small
JSON payload (`{"st","hr","el","dist","spd","hrm","zone"}`) once per second
to the watch.

## Requirements

- Python ≥ 3.10 and **PySide6 ≥ 6.5** (`pip install -r requirements.txt`).
  The official PySide6 wheel includes `QtBluetooth` and `QtPositioning`.
- Bluetooth LE adapter (for the H9) and GPS (on mobile; on desktop the
  system GPS or none).
- Pair the **Polar H9** beforehand from your system Bluetooth settings; the
  app handles scanning and the GATT connection.

## Usage

```bash
git clone https://github.com/paju1986/fittrack.git
cd fittrack
pip install -r requirements.txt
./run.sh            # or: python3 main.py
```

1. Open ☰ → **Options** → *Heart rate monitor (Polar H9)* → **Discover and
   connect**.
2. Set up your profile in ☰ → **Options** (sex, age, height, weight) to see
   your HR zones.
3. Start a workout with ▶ and train watching the dashboard.
4. When you finish, the session is saved to history; from there you can
   export each session to GPX.

## Structure

```
main.py            bootstrap (QGuiApplication + QML engine)
hr_monitor.py      HeartRateMonitor: Polar H9 BLE (QBluetooth)
tracker.py         ActivityTracker: timer, GPS, metrics, HR
store.py           WorkoutStore: workouts, session JSON, GPX export
profile.py         Profile: user data and persistence
bangle_link.py     BangleLink: BLE central pushing stats to the watch
bangle/fittrack/   Espruino watch app for Bangle.js 2
qml/               UI (HomePage, DashboardPage, OptionsPage, HistoryPage…)
tools/screenshot.py  screen captures (dev)
docs/              README screenshots
```

Data lives in `~/FitTrack/` (`workouts.json`, `sesiones/*.json`,
`gpx/*.gpx`, `profile.json`).

## License

GPL-3.0 — see [LICENSE](LICENSE).