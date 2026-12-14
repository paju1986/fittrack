# -*- coding: utf-8 -*-
"""BLE link to a Bangle.js 2 watch acting as FitTrack display companion.

The watch runs ``bangle/fittrack/app.js`` as a GATT server
(service 0xFFF0, writable characteristic 0xFFF1).  This QObject connects
to it as a BLE central and pushes a small JSON payload once per second
while a workout is running:

    {"st":1,"hr":142,"el":372,"dist":1250.4,"spd":12.1,"hrm":138,"zone":"Z3"}
"""
import json

from PySide6.QtCore import (QObject, Signal, Property, Slot, QTimer, QByteArray)
from PySide6.QtBluetooth import (
    QBluetoothAddress,
    QBluetoothDeviceInfo,
    QBluetoothDeviceDiscoveryAgent,
    QBluetoothUuid,
    QLowEnergyController,
    QLowEnergyService,
)

BANGLE_SERVICE = QBluetoothUuid(0xFFF0)
BANGLE_CHAR = QBluetoothUuid(0xFFF1)

# zone thresholds (percent of max HR), mirrors qml/theme.js
ZONES = ((60, "Z1"), (70, "Z2"), (80, "Z3"), (90, "Z4"))


def zone_code(bpm: int, hr_max: int) -> str:
    """Training zone label for a heart-rate value."""
    if bpm <= 0 or hr_max <= 0:
        return ""
    pct = bpm * 100.0 / hr_max
    if pct < 50:
        return "Z0"
    for limit, code in ZONES:
        if pct < limit:
            return code
    return "Z5"


class BangleLink(QObject):
    """Maintains the BLE connection to the Bangle.js watch and streams stats."""

    connectedChanged = Signal()
    scanningChanged = Signal()
    statusChanged = Signal()
    deviceNameChanged = Signal()
    deviceFound = Signal(str, str, int)  # name, address, rssi

    def __init__(self, tracker, hr, profile, parent=None):
        super().__init__(parent)
        self._tracker = tracker
        self._hr = hr
        self._profile = profile
        self._agent = None
        self._ctrl = None
        self._service = None
        self._char = None
        self._infos = {}
        self._connected = False
        self._scanning = False
        self._status = "Reloj no conectado"
        self._device_name = ""
        self._retries = 0
        self._target_address = ""
        # push payload once per second while connected
        self._timer = QTimer(self)
        self._timer.setInterval(1000)
        self._timer.timeout.connect(self.pushStats)

    # ------- properties -------
    def getConnected(self): return self._connected
    def getScanning(self): return self._scanning
    def getStatus(self): return self._status
    def getDeviceName(self): return self._device_name

    connected = Property(bool, getConnected, notify=connectedChanged)
    scanning = Property(bool, getScanning, notify=scanningChanged)
    statusText = Property(str, getStatus, notify=statusChanged)
    deviceName = Property(str, getDeviceName, notify=deviceNameChanged)

    # ------- API for QML -------
    @Slot()
    def startScan(self):
        if self._scanning:
            return
        try:
            self._agent = QBluetoothDeviceDiscoveryAgent(self)
            self._agent.setLowEnergyDiscoveryTimeout(12000)
            self._agent.deviceDiscovered.connect(self._on_device_discovered)
            self._agent.finished.connect(self._on_scan_finished)
            self._agent.start()
            self._scanning = True
            self._status = "Buscando reloj..."
            self.scanningChanged.emit()
            self.statusChanged.emit()
        except Exception as e:
            self._status = f"Error de Bluetooth: {e}"
            self.statusChanged.emit()

    @Slot()
    def stopScan(self):
        if self._agent and self._scanning:
            try:
                self._agent.stop()
            except Exception:
                pass
        self._scanning = False
        self.scanningChanged.emit()

    @Slot(str)
    def connectTo(self, address: str, force: bool = False):
        self.stopScan()
        # Evitar controladores duplicados: si ya hay uno conectando/conectado
        # al mismo reloj, no crear otro (causa "pending active LE connections").
        if self._ctrl is not None and not force:
            if self._ctrl.state() != QLowEnergyController.ControllerState.UnconnectedState:
                if self._target_address == address:
                    print("bangle: conexión ya en curso a", address, flush=True)
                    return
                try:
                    self._ctrl.disconnectFromDevice()
                except Exception:
                    pass
        self._teardown()
        self._retries = 0
        self._target_address = address
        self._status = f"Conectando a {address}..."
        self.statusChanged.emit()
        try:
            info = self._infos.get(address)
            if info is None:
                info = QBluetoothDeviceInfo(QBluetoothAddress(address), "", 0)
            self._ctrl = QLowEnergyController.createCentral(info, self)
            # El Bangle.js usa dirección aleatoria (RPA) y en el sandbox de
            # flatpak Qt no puede detectarla (falta CAP_NET_ADMIN): sin esto
            # la conexión falla con Error.UnknownError.
            try:
                self._ctrl.setRemoteAddressType(
                    QLowEnergyController.RemoteAddressType.RandomAddress
                )
            except Exception:
                pass
            self._ctrl.connected.connect(self._on_controller_connected)
            self._ctrl.disconnected.connect(self._on_controller_disconnected)
            self._ctrl.serviceDiscovered.connect(self._on_service_discovered)
            self._ctrl.errorOccurred.connect(self._on_controller_error)
            print("bangle: conectando a", address, flush=True)
            self._ctrl.connectToDevice()
        except Exception as e:
            print("bangle: error al crear controlador:", e, flush=True)
            self._status = f"Error al conectar: {e}"
            self.statusChanged.emit()

    @Slot()
    def disconnectBangle(self):
        if self._ctrl:
            try:
                self._ctrl.disconnectFromDevice()
            except Exception:
                pass
        self._teardown()
        self._status = "Reloj no conectado"
        self._device_name = ""
        self.connectedChanged.emit()
        self.deviceNameChanged.emit()
        self.statusChanged.emit()

    # ------- payload -------
    def pushStats(self):
        """Send the current workout stats to the watch."""
        if not self._connected or self._char is None:
            return
        tr = self._tracker
        age = self._profile.getAge()
        hr_max = max(0, 208 - 0.7 * age) if age > 0 else 0
        state = 1 if tr.getState() == 1 else (2 if tr.getState() == 2 else 0)
        payload = {
            "st": state,
            "hr": tr.getHr(),
            "el": tr.getElapsed(),
            "dist": round(tr.getDistance(), 1),
            "spd": round(tr.getSpeed(), 1),
            "hrm": tr.getHrAvg(),
            "zone": zone_code(tr.getHr(), int(hr_max)),
        }
        try:
            self._char.value()  # touch to ensure the object is alive
            self._service.writeCharacteristic(
                self._char, QByteArray(json.dumps(payload).encode("utf-8")),
                QLowEnergyService.WriteMode.WriteWithoutResponse)
        except Exception:
            pass

    # ------- internals -------
    def _teardown(self):
        self._timer.stop()
        if self._ctrl:
            try:
                if self._ctrl.state() != \
                        QLowEnergyController.ControllerState.UnconnectedState:
                    self._ctrl.disconnectFromDevice()
            except Exception:
                pass
            try:
                self._ctrl.setParent(None)
                self._ctrl.deleteLater()
            except Exception:
                pass
            self._ctrl = None
        self._service = None
        self._char = None
        if self._connected:
            self._connected = False
            self.connectedChanged.emit()

    def _set_status(self, text):
        self._status = text
        self.statusChanged.emit()

    def _on_device_discovered(self, info):
        name = info.name() or "Desconocida"
        addr = info.address().toString()
        self._infos[addr] = info
        self.deviceFound.emit(name, addr, int(info.rssi()))
        low = name.lower()
        if ("fittrackwatch" in low or "bangle" in low) and not self._connected:
            # No relanzar la conexión si ya hay un controlador vivo
            # (evita controladores duplicados durante un mismo escaneo).
            if self._ctrl is not None and self._ctrl.state() != \
                    QLowEnergyController.ControllerState.UnconnectedState:
                return
            self.connectTo(addr)

    def _on_scan_finished(self):
        self._scanning = False
        self.scanningChanged.emit()
        if not self._connected:
            self._set_status("Búsqueda terminada. Reloj no encontrado.")

    def _on_controller_connected(self):
        print("bangle: controlador conectado, descubriendo servicios", flush=True)
        self._set_status("Descubriendo servicios...")
        self._ctrl.discoverServices()

    def _on_service_discovered(self, uuid):
        print("bangle: servicio descubierto", uuid.toString(), flush=True)
        if uuid == BANGLE_SERVICE and self._service is None:
            try:
                self._service = self._ctrl.createServiceObject(BANGLE_SERVICE)
                self._service.stateChanged.connect(self._on_service_state)
                if self._service.state() != \
                        QLowEnergyService.ServiceState.RemoteServiceDiscovered:
                    self._service.discoverDetails()
                else:
                    self._on_service_ready()
            except Exception as e:
                self._set_status(f"Error de servicio: {e}")

    def _on_service_state(self, state):
        if state == QLowEnergyService.ServiceState.RemoteServiceDiscovered:
            self._on_service_ready()

    def _on_service_ready(self):
        try:
            chrs = self._service.characteristics()
            if callable(chrs):
                chrs = chrs()
            target = None
            for c in chrs:
                if c.uuid() == BANGLE_CHAR:
                    target = c
                    break
            if target is None:
                self._set_status("Servicio del reloj sin característica 0xFFF1")
                return
            self._char = target
            self._device_name = self._ctrl.remoteName() or "Bangle.js"
            print("bangle: listo, característica 0xFFF1 encontrada", flush=True)
            self._connected = True
            self.connectedChanged.emit()
            self.deviceNameChanged.emit()
            self._set_status(f"Conectado: {self._device_name}")
            self._timer.start()
            self.pushStats()
        except Exception as e:
            self._set_status(f"Error al preparar el reloj: {e}")

    def _on_controller_disconnected(self):
        print("bangle: desconectado", flush=True)
        self._teardown()
        self._set_status("Reloj desconectado")
        self.deviceNameChanged.emit()

    def _on_controller_error(self, error):
        print("bangle: error controlador:", error, flush=True)
        if self._retries < 2 and not self._connected:
            self._retries += 1
            self._set_status(f"Reintentando ({self._retries}/2)...")
            QTimer.singleShot(3000, self._retry_connect)
        else:
            self._set_status(
                "Error de conexión con el reloj. Enciéndelo y vuelve a intentar.")

    def _retry_connect(self):
        if self._connected or not self._target_address:
            return
        if self._ctrl is not None and self._ctrl.state() == \
                QLowEnergyController.ControllerState.ConnectingState:
            return  # sigue intentando, no molestar
        if self._ctrl is not None and self._ctrl.state() != \
                QLowEnergyController.ControllerState.UnconnectedState:
            # controlador en un estado raro: recrear
            self.connectTo(self._target_address, force=True)
            return
        if self._ctrl is None:
            self.connectTo(self._target_address, force=True)
            return
        print("bangle: reintento de conexión a", self._target_address, flush=True)
        try:
            self._ctrl.connectToDevice()
        except Exception:
            pass