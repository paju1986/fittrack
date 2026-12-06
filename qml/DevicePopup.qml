import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Popup {
    id: popup
    modal: true
    anchors.centerIn: Overlay.overlay
    width: Math.min((Overlay.overlay ? Overlay.overlay.width : 480) - 32, 420)
    padding: 16
    closePolicy: Popup.CloseOnPressOutside

    property var devices: []

    background: Rectangle {
        radius: 18
        color: T.card
        border.color: T.cardHi
    }

    onAboutToShow: devices = []

    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            Label {
                text: i18n.t.hrMonitorTitle
                color: T.text
                font.pixelSize: 17
                font.bold: true
                Layout.fillWidth: true
            }
            Label {
                text: "✕"
                color: T.sub
                font.pixelSize: 18
                MouseArea { anchors.fill: parent; onClicked: popup.close() }
            }
        }

        Label {
            text: i18n.t.hrInstr
            color: T.sub
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            AppButton {
                text: hrMonitor.scanning ? i18n.t.scanning : i18n.t.scanBtn
                enabled: !hrMonitor.scanning
                onClicked: {
                    popup.devices = []
                    hrMonitor.startScan()
                }
            }

            BusyIndicator {
                visible: hrMonitor.scanning
                running: visible
                Layout.preferredWidth: 32
                Layout.preferredHeight: 32
            }

            Item { Layout.fillWidth: true }

            AppButton {
                text: i18n.t.disconnect
                baseColor: T.cardHi
                fgColor: T.text
                fontPx: 13
                visible: hrMonitor.connected
                onClicked: {
                    hrMonitor.disconnectHr()
                    popup.close()
                }
            }
        }

        Label {
            text: hrMonitor.statusText
            color: T.accent
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
            visible: text.length > 0
        }

        ListView {
            id: devList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 260)
            visible: count > 0
            clip: true
            spacing: 6
            model: popup.devices

            delegate: Rectangle {
                required property var modelData
                width: devList.width
                height: 52
                radius: 12
                color: T.cardHi

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    spacing: 8

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Label {
                            text: modelData.name +
                                  (modelData.name.toLowerCase().includes("polar") ||
                                   modelData.name.toLowerCase().includes("h9") ? "  ✓" : "")
                            color: T.text
                            font.pixelSize: 14
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Label {
                            text: modelData.address + "  ·  RSSI " + modelData.rssi
                            color: T.sub
                            font.pixelSize: 11
                        }
                    }

                    AppButton {
                        text: i18n.t.connect
                        fontPx: 13
                        implicitHeight: 38
                        onClicked: {
                            hrMonitor.connectTo(modelData.address)
                            popup.close()
                        }
                    }
                }
            }
        }

        Label {
            visible: !hrMonitor.scanning && popup.devices.length === 0
            text: i18n.t.hrEmpty
            color: T.sub
            font.pixelSize: 12
        }
    }

    Connections {
        target: hrMonitor
        function onDeviceFound(name, address, rssi) {
            var list = popup.devices.slice()
            for (var i = 0; i < list.length; i++) {
                if (list[i].address === address) return
            }
            list.push({ name: name, address: address, rssi: rssi })
            // Polar/H9 first
            list.sort(function (a, b) {
                var pa = (a.name.toLowerCase().includes("polar") || a.name.toLowerCase().includes("h9")) ? 0 : 1
                var pb = (b.name.toLowerCase().includes("polar") || b.name.toLowerCase().includes("h9")) ? 0 : 1
                return pa - pb
            })
            popup.devices = list
        }
    }
}