"""Bluetooth LE heart rate monitor (Polar H9 and compatibles).

Uses QLowEnergyController to discover the Heart Rate service (0x180D),
subscribe to the Heart Rate Measurement characteristic (0x2A37) and
decompress the measurement into beats per minute.
"""
from PySide6.QtCore import QObject, Signal, Property, QByteArray, QUuid, Slot, QTimer
from PySide6.QtBluetooth import (
    QBluetoothAddress,
    QBluetoothDeviceInfo,
    QBluetoothDeviceDiscoveryAgent,
    QLowEnergyController,
    QLowEnergyService,
    QBluetoothUuid,
)

def _uuid(s):
    return QBluetoothUuid(QUuid(s))

HR_SERVICE = _uuid("0000180d-0000-1000-8000-00805f9b34fb")
HR_CHAR = _uuid("00002a37-0000-1000-8000-00805f9b34fb")
HR_CCC = _uuid("00002902-0000-1000-8000-00805f9b34fb")


class HeartRateMonitor(QObject):
    # Properties exposed to QML
    bpmChanged = Signal()
    connectedChanged = Signal()
    scanningChanged = Signal()
    statusChanged = Signal()
    deviceNameChanged = Signal()

    # Signals for the UI
    deviceFound = Signal(str, str, int)   # name, address, rssi
    deviceLost = Signal(str)              # address

    def __init__(self, parent=None):
        super().__init__(parent)
        self._bpm = 0
        self._connected = False
        self._scanning = False
        self._status = "Pulsera no conectada"
        self._device_name = ""
        self._agent = None
        self._ctrl = None
        self._service = None
        self._infos = {}   # address -> QBluetoothDeviceInfo (from scans)
        self._retries = 0

    # ------- properties -------
    def getBpm(self): return self._bpm
    def getConnected(self): return self._connected
    def getScanning(self): return self._scanning
    def getStatus(self): return self._status
    def getDeviceName(self): return self._device_name

    bpm = Property(int, getBpm, notify=bpmChanged)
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
            # deviceLost does not exist on the discovery agent in Qt6/PySide6 6.12
            if hasattr(self._agent, "deviceLost"):
                self._agent.deviceLost.connect(self.deviceLost)
            self._agent.finished.connect(self._on_scan_finished)
            self._agent.start()
            self._scanning = True
            self._status = "Buscando pulsaderas cercanas..."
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
    def connectTo(self, address: str):
        self.stopScan()
        self._teardown()
        self._retries = 0
        self._status = f"Conectando a {address}..."
        self.statusChanged.emit()
        try:
            # PySide6 6.12 does not expose createDiscovery(); createCentral()
            # with the scanned QBluetoothDeviceInfo is the equivalent path.
            if hasattr(QLowEnergyController, "createDiscovery"):
                self._ctrl = QLowEnergyController.createDiscovery(
                    QBluetoothAddress(address), self)
            else:
                info = self._infos.get(address)
                if info is None:
                    info = QBluetoothDeviceInfo(QBluetoothAddress(address), "", 0)
                self._ctrl = QLowEnergyController.createCentral(info, self)
            self._ctrl.connected.connect(self._on_controller_connected)
            self._ctrl.disconnected.connect(self._on_controller_disconnected)
            self._ctrl.serviceDiscovered.connect(self._on_service_discovered)
            self._ctrl.errorOccurred.connect(self._on_controller_error)
            self._ctrl.connectToDevice()
        except Exception as e:
            self._status = f"Error al conectar: {e}"
            self.statusChanged.emit()

    @Slot()
    def disconnectHr(self):
        if self._ctrl:
            try:
                self._ctrl.disconnectFromDevice()
            except Exception:
                pass
        self._teardown()
        self._status = "Pulsera no conectada"
        self._bpm = 0
        self._device_name = ""
        self.bpmChanged.emit()
        self.statusChanged.emit()

    # ------- internals -------
    def _teardown(self):
        if self._ctrl:
            try:
                self._ctrl.setParent(None)
                self._ctrl.deleteLater()
            except Exception:
                pass
            self._ctrl = None
        self._service = None
        if self._connected:
            self._connected = False
            self.connectedChanged.emit()

    def _set_status(self, text):
        self._status = text
        self.statusChanged.emit()

    def _on_device_discovered(self, info):
        name = info.name() or "Desconocida"
        # str(QBluetoothAddress) is not usable in PySide6 6.12; toString() is
        addr = info.address().toString()
        self._infos[addr] = info
        self.deviceFound.emit(name, addr, int(info.rssi()))

    def _on_scan_finished(self):
        self._scanning = False
        self.scanningChanged.emit()
        if not self._connected:
            self._set_status("Búsqueda terminada. Ninguna pulsadera conectada.")

    def _on_controller_connected(self):
        self._set_status("Descubriendo servicios...")
        self._ctrl.discoverServices()

    def _on_service_discovered(self, uuid, services):
        if uuid == HR_SERVICE and self._service is None:
            try:
                self._service = self._ctrl.createServiceObject(HR_SERVICE)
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
                if c.uuid() == HR_CHAR:
                    target = c
                    break
            if target is None:
                self._set_status("Servicio HR sin característica 0x2A37")
                return
            self._target_char = target
            target.valueChanged.connect(self._on_hr_value)
            # Enable notifications (CCC = 0x2902 -> 0x0100)
            descs = []
            try:
                descs = target.descriptors()
                if callable(descs):
                    descs = descs()
            except Exception:
                descs = []
            ccc = None
            for d in descs:
                if d.uuid() == HR_CCC:
                    ccc = d
                    break
            if ccc is not None:
                self._service.writeDescriptor(
                    ccc, QByteArray(b"\x01\x00"),
                    QLowEnergyService.WriteMode.WriteWithResponse)
            self._device_name = self._ctrl.remoteName() or "Polar H9"
            self._connected = True
            self.connectedChanged.emit()
            self.deviceNameChanged.emit()
            self._set_status(f"Conectado: {self._device_name}")
        except Exception as e:
            self._set_status(f"Error al preparar HR: {e}")

    def _on_hr_value(self, uuid, characteristic):
        if uuid != HR_CHAR:
            return
        data = bytes(characteristic.value())
        if len(data) < 2:
            return
        flags = data[0]
        if flags & 0x01:
            bpm = int.from_bytes(data[1:3], "little")
        else:
            bpm = data[1]
        if 20 <= bpm <= 250:
            self._bpm = bpm
            self.bpmChanged.emit()

    def _on_controller_disconnected(self):
        self._teardown()
        self._bpm = 0
        self.bpmChanged.emit()
        self._set_status("Conexión perdida")

    def _on_controller_error(self, err):
        # The H9 stops advertising while sleeping; retry a couple of times
        # before giving a human-readable hint.
        self._retries += 1
        if self._retries <= 2 and self._ctrl is not None:
            self._set_status(
                f"Conexión fallida ({self._ctrl.errorString() if self._ctrl else err}). "
                f"Reintentando ({self._retries}/2)...")
            def _retry():
                if self._ctrl is not None:
                    try:
                        self._ctrl.connectToDevice()
                    except Exception:
                        pass
            QTimer.singleShot(3000, _retry)
            return
        self._retries = 0
        self._set_status(
            "Error de Bluetooth: comprueba que el H9 esté transmitiendo "
            "(pulsar su botón o mojar los electrodos) y vuelve a conectar.")