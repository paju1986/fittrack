import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property string selectedType: "correr"

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 14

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
                text: "Nuevo entrenamiento"
                color: T.text
                font.pixelSize: 22
                font.bold: true
                Layout.fillWidth: true
            }
        }

        Label { text: "Nombre"; color: T.sub; font.pixelSize: 13; font.bold: true }

        TextField {
            id: nameField
            Layout.fillWidth: true
            placeholderText: "p. ej.series de intervalos, rodaje suave…"
            placeholderTextColor: T.sub
            color: T.text
            font.pixelSize: 16
            leftPadding: 14
            implicitHeight: 50
            background: Rectangle {
                radius: 14
                color: T.card
                border.color: nameField.activeFocus ? T.accent : T.cardHi
                border.width: nameField.activeFocus ? 2 : 1
            }
        }

        Label { text: "Tipo de actividad"; color: T.sub; font.pixelSize: 13; font.bold: true }

        GridLayout {
            Layout.fillWidth: true
            columns: parent.width > 380 ? 3 : 2
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: Object.keys(T.TYPES)

                delegate: Rectangle {
                    required property string modelData
                    readonly property bool sel: page.selectedType === modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 52
                    radius: 14
                    color: sel ? T.accent : T.card
                    border.color: sel ? T.accent : (chipMa.pressed ? T.cardHi : T.cardHi)
                    border.width: 1

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Label {
                            text: T.typeInfo(modelData).icon
                            font.pixelSize: 18
                        }
                        Label {
                            text: T.typeInfo(modelData).label
                            color: sel ? T.accentFg : T.text
                            font.pixelSize: 14
                            font.bold: sel
                        }
                    }

                    MouseArea {
                        id: chipMa
                        anchors.fill: parent
                        onClicked: {
                            page.selectedType = modelData
                            if (T.typeInfo(modelData).outdoor) gpsSwitch.checked = true
                        }
                    }
                }
            }
        }

        // GPS solo para actividades de exterior
        Rectangle {
            Layout.fillWidth: true
            visible: T.typeInfo(page.selectedType).outdoor
            radius: 14
            color: T.card
            implicitHeight: 56

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10

                Label { text: "📡"; font.pixelSize: 18 }
                Label {
                    text: "Registrar GPS (distancia, ritmo, ruta GPX)"
                    color: T.text
                    font.pixelSize: 13
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
                Switch {
                    id: gpsSwitch
                    checked: true
                    contentItem: Item {}
                    indicator: Rectangle {
                        implicitWidth: 46
                        implicitHeight: 26
                        radius: 13
                        color: gpsSwitch.checked ? T.accent : T.cardHi
                        Rectangle {
                            y: 3
                            width: 20; height: 20; radius: 10
                            color: "white"
                            x: gpsSwitch.checked ? parent.width - width - 3 : 3
                            Behavior on x { NumberAnimation { duration: 120 } }
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        AppButton {
            Layout.fillWidth: true
            text: "Guardar entrenamiento"
            enabled: nameField.text.trim().length > 0
            onClicked: {
                store.addWorkout(nameField.text, page.selectedType,
                                 T.typeInfo(page.selectedType).outdoor && gpsSwitch.checked)
                page.stack.pop()
            }
        }
    }
}