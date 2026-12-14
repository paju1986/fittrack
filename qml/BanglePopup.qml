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
                text: i18n.t.bangleTitle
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
            text: i18n.t.bangleHint
            color: T.sub
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            AppButton {
                text: bangle.scanning ? i18n.t.scanning : i18n.t.scanBtn
                enabled: !bangle.scanning
                onClicked: {
                    devices = []
                    bangle.startScan()
                }
            }
            AppButton {
                text: i18n.t.disconnect
                baseColor: T.cardHi
                fgColor: T.text
                visible: bangle.connected
                onClicked: bangle.disconnectBangle()
            }
        }

        Label {
            text: bangle.statusText
            color: bangle.connected ? T.accent : T.sub
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        ListView {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(devices.length * 52, 220)
            visible: devices.length > 0
            clip: true
            model: devices
            delegate: Rectangle {
                width: ListView.view.width
                height: 48
                radius: 10
                color: T.cardHi
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 8
                    Label {
                        text: modelData.name + "  (" + modelData.rssi + " dBm)"
                        color: T.text
                        font.pixelSize: 13
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    AppButton {
                        text: i18n.t.connect
                        implicitHeight: 36
                        onClicked: {
                            bangle.connectTo(modelData.address)
                            popup.close()
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: bangle
        function onDeviceFound(name, address, rssi) {
            var list = popup.devices.slice()
            for (var i = 0; i < list.length; i++) {
                if (list[i].address === address) {
                    // already listed: refresh RSSI instead of duplicating
                    list[i] = { name: name, address: address, rssi: rssi }
                    popup.devices = list
                    return
                }
            }
            list.push({ name: name, address: address, rssi: rssi })
            popup.devices = list
        }
    }
}