import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property var workouts: []

    function refresh() {
        workouts = store.getWorkouts()
    }

    Component.onCompleted: refresh()

    Connections {
        target: store
        function onWorkoutsChanged() { page.refresh() }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ------- Cabecera -------
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            AppButton {
                text: "☰"
                baseColor: T.cardHi
                fgColor: T.text
                implicitWidth: 44
                onClicked: menuPopup.open()
            }

            Label {
                text: "FitTrack"
                color: T.text
                font.pixelSize: 28
                font.bold: true
                Layout.fillWidth: true
            }

            // Chip de pulsaciones
            Rectangle {
                id: hrChip
                Layout.alignment: Qt.AlignVCenter
                radius: 20
                color: T.card
                border.color: hrMonitor.connected ? T.heart : T.cardHi
                border.width: 1
                implicitWidth: hrRow.implicitWidth + 24
                implicitHeight: 40

                RowLayout {
                    id: hrRow
                    anchors.centerIn: parent
                    spacing: 6
                    Label {
                        text: "♥"
                        color: hrMonitor.connected ? T.hrColor(hrMonitor.bpm) : T.sub
                        font.pixelSize: 18
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: hrMonitor.connected && hrMonitor.bpm > 0
                            NumberAnimation { from: 1; to: 0.35; duration: 420 }
                            NumberAnimation { from: 0.35; to: 1; duration: 420 }
                        }
                    }
                    Label {
                        text: hrMonitor.connected && hrMonitor.bpm > 0
                              ? hrMonitor.bpm + " ppm" : "H9"
                        color: T.text
                        font.pixelSize: 14
                        font.bold: true
                    }
                }

            }

            AppButton {
                text: "Historial"
                baseColor: T.cardHi
                fgColor: T.text
                fontPx: 13
                onClicked: page.stack.push(historyComponent)
            }
        }

        Label {
            text: hrMonitor.statusText
            color: T.sub
            font.pixelSize: 12
            elide: Text.ElideRight
            Layout.fillWidth: true
            visible: text.length > 0
        }

        // ------- Lista de entrenamientos -------
        Label {
            text: "Mis entrenamientos"
            color: T.sub
            font.pixelSize: 13
            font.bold: true
            font.capitalization: Font.AllUppercase
            topPadding: 6
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical: ScrollBar {}

            Column {
                id: listColumn
                width: parent.width
                spacing: 8

                Repeater {
                    model: page.workouts

                    delegate: Rectangle {
                        required property var modelData
                        width: listColumn.width
                        height: 64
                        radius: 14
                        color: rowMa.pressed ? T.cardHi : T.card

                        RowLayout {
                            id: rowContent
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 10
                            spacing: 10

                            Label {
                                text: T.typeInfo(modelData.type).icon
                                font.pixelSize: 26
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2
                                Label {
                                    text: modelData.name
                                    color: T.text
                                    font.pixelSize: 16
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: T.typeInfo(modelData.type).label +
                                          (modelData.gps ? " · GPS" : "")
                                    color: T.sub
                                    font.pixelSize: 12
                                }
                            }

                            AppButton {
                                text: "▶"
                                implicitWidth: 52
                                fontPx: 18
                                onClicked: {
                                    tracker.start(modelData.name, modelData.type, modelData.gps)
                                    page.stack.push(dashboardComponent)
                                }
                            }

                            AppButton {
                                text: "✕"
                                baseColor: "transparent"
                                fgColor: T.sub
                                implicitWidth: 44
                                background: Rectangle { radius: 12; color: "transparent" }
                                onClicked: store.deleteWorkout(modelData.id)
                            }
                        }

                        MouseArea {
                            id: rowMa
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            onClicked: {
                                tracker.start(modelData.name, modelData.type, modelData.gps)
                                page.stack.push(dashboardComponent)
                            }
                        }
                    }
                }

                Label {
                    visible: page.workouts.length === 0
                    text: "Aún no hay entrenamientos.\nCrea uno con el botón de abajo."
                    color: T.sub
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                    topPadding: 30
                }
            }
        }

        // ------- Botón nuevo -------
        AppButton {
            Layout.fillWidth: true
            text: "＋  Nuevo entrenamiento"
            onClicked: page.stack.push(newWorkoutComponent)
        }
    }

    Component { id: newWorkoutComponent; NewWorkoutPage {} }
    Component { id: historyComponent; HistoryPage {} }
    Component { id: optionsComponent; OptionsPage {} }

    // ------- Menú hamburguesa -------
    Popup {
        id: menuPopup
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(Overlay.overlay.width - 64, 300)
        padding: 14
        background: Rectangle { radius: 18; color: T.card; border.color: T.cardHi }

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            Label {
                text: "Menú"
                color: T.sub
                font.pixelSize: 12
                font.bold: true
            }
            AppButton {
                Layout.fillWidth: true
                text: "⚙  Opciones"
                baseColor: T.cardHi
                fgColor: T.text
                onClicked: {
                    menuPopup.close()
                    page.stack.push(optionsComponent)
                }
            }
            AppButton {
                Layout.fillWidth: true
                text: "Cerrar"
                baseColor: T.cardHi
                fgColor: T.sub
                onClicked: menuPopup.close()
            }
        }
    }
}