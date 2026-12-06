import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property int selSex: 0
    property int hrMax: T.hrMaxFor(ageF.text)

    Component.onCompleted: {
        selSex = profile.sex === "mujer" ? 1 : 0
        if (profile.age > 0) ageF.text = String(profile.age)
        if (profile.height > 0) heightF.text = String(profile.height)
        if (profile.weight > 0) weightF.text = String(profile.weight)
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        RowLayout {
            Layout.fillWidth: true
            AppButton {
                text: "←"
                baseColor: T.cardHi
                fgColor: T.text
                implicitWidth: 44
                onClicked: page.stack.pop()
            }
            Label {
                text: "Opciones"
                color: T.text
                font.pixelSize: 22
                font.bold: true
                Layout.fillWidth: true
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical: ScrollBar {}

            Column {
                id: content
                width: parent.width
                spacing: 12

                // ------- Your data -------
                Rectangle {
                    width: parent.width
                    height: datosCol.implicitHeight + 28
                    radius: 16
                    color: T.card

                    ColumnLayout {
                        id: datosCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 10

                        Label {
                            text: "TUS DATOS"
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: "Sexo"; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            AppButton {
                                text: "Hombre"
                                baseColor: selSex === 0 ? T.accent : T.cardHi
                                fgColor: selSex === 0 ? T.accentFg : T.text
                                fontPx: 13
                                Layout.fillWidth: true
                                onClicked: selSex = 0
                            }
                            AppButton {
                                text: "Mujer"
                                baseColor: selSex === 1 ? T.accent : T.cardHi
                                fgColor: selSex === 1 ? T.accentFg : T.text
                                fontPx: 13
                                Layout.fillWidth: true
                                onClicked: selSex = 1
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: "Edad"; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            TextField {
                                id: ageF
                                Layout.fillWidth: true
                                color: T.text
                                placeholderText: "años"
                                font.pixelSize: 15
                                validator: IntValidator { bottom: 10; top: 110 }
                                inputMethodHints: Qt.ImhDigitsOnly
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: "Altura"; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            TextField {
                                id: heightF
                                Layout.fillWidth: true
                                color: T.text
                                placeholderText: "cm"
                                font.pixelSize: 15
                                validator: DoubleValidator { bottom: 1; decimals: 1 }
                                inputMethodHints: Qt.ImhDigitsOnly
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: "Peso"; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            TextField {
                                id: weightF
                                Layout.fillWidth: true
                                color: T.text
                                placeholderText: "kg"
                                font.pixelSize: 15
                                validator: DoubleValidator { bottom: 1; decimals: 1 }
                                inputMethodHints: Qt.ImhDigitsOnly
                            }
                        }
                    }
                }

                // ------- Heart rate monitor -------
                Rectangle {
                    width: parent.width
                    height: hrDevCol.implicitHeight + 28
                    radius: 16
                    color: T.card
                    border.color: hrMonitor.connected ? Qt.alpha(T.heart, 0.45) : T.cardHi
                    border.width: 1

                    ColumnLayout {
                        id: hrDevCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 8

                        Label {
                            text: "PULSÓMETRO (POLAR H9)"
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Label {
                            text: hrMonitor.connected
                                  ? "● Conectado — " + hrMonitor.deviceName
                                  : "○ Sin conectar"
                            color: hrMonitor.connected ? T.accent : T.sub
                            font.pixelSize: 13
                        }
                        AppButton {
                            Layout.fillWidth: true
                            text: "🔍  Descubrir y conectar"
                            baseColor: T.cardHi
                            fgColor: T.text
                            onClicked: devicePopup.open()
                        }
                    }
                }

                // ------- Estimated max HR -------
                Rectangle {
                    width: parent.width
                    height: hrCol.implicitHeight + 24
                    radius: 16
                    color: T.card
                    border.color: page.hrMax > 0 ? Qt.alpha(T.heart, 0.45) : T.cardHi
                    border.width: 1

                    ColumnLayout {
                        id: hrCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 4

                        Label {
                            text: "FRECUENCIA CARDÍACA MÁXIMA ESTIMADA"
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        RowLayout {
                            spacing: 10
                            Label {
                                text: page.hrMax > 0 ? String(page.hrMax) : "--"
                                color: T.heart
                                font.pixelSize: 40
                                font.bold: true
                                font.family: "monospace"
                            }
                            Label { text: "ppm"; color: T.sub; font.pixelSize: 14; Layout.alignment: Qt.AlignBottom }
                        }
                        Label {
                            text: page.hrMax > 0
                                  ? "Fórmula de Tanaka (208 − 0,7 × edad). Se usa para las zonas del dashboard."
                                  : "Introduce tu edad para calcular tu FC máxima."
                            color: T.sub
                            font.pixelSize: 11
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                // ------- Zones table -------
                Rectangle {
                    width: parent.width
                    visible: page.hrMax > 0
                    height: zoneCol.implicitHeight + 24
                    radius: 16
                    color: T.card

                    ColumnLayout {
                        id: zoneCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 6

                        Label {
                            text: "ZONAS DE ENTRENAMIENTO"
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Repeater {
                            model: T.ZONES
                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 8
                                Rectangle {
                                    width: 10; height: 10; radius: 5
                                    color: modelData.color
                                }
                                Label {
                                    text: modelData.name
                                    color: T.text
                                    font.pixelSize: 13
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: modelData.lo + "–" + Math.min(modelData.hi, 100) + "%"
                                    color: T.sub
                                    font.pixelSize: 12
                                }
                                Label {
                                    text: Math.round(page.hrMax * modelData.lo / 100) + "–" +
                                          Math.round(page.hrMax * Math.min(modelData.hi, 100) / 100) + " ppm"
                                    color: T.sub
                                    font.pixelSize: 12
                                }
                            }
                        }
                    }
                }

                AppButton {
                    width: parent.width
                    text: "💾  Guardar perfil"
                    onClicked: {
                        profile.saveProfile(
                            parseFloat(weightF.text) || 0,
                            parseFloat(heightF.text) || 0,
                            selSex === 1 ? "mujer" : "hombre",
                            parseInt(ageF.text) || 0)
                        page.stack.pop()
                    }
                }

                Item { width: parent.width; height: 8 }
            }
        }
    }

    DevicePopup { id: devicePopup }
}