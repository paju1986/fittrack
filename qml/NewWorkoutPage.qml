import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property string selectedType: "correr"
    readonly property bool wide: page.width > page.height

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
                text: i18n.t.newWorkout
                color: T.text
                font.pixelSize: 22
                font.bold: true
                Layout.fillWidth: true
            }
        }

        // ------- Body: single column in portrait, two columns in landscape -------
        GridLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 12
            rowSpacing: page.wide ? 8 : 12

        Label {
            text: i18n.t.nameLabel
            color: T.sub
            font.pixelSize: 13
            font.bold: true
            Layout.column: 0
            Layout.row: page.wide ? 0 : 0
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
        }

        TextField {
            id: nameField
            Layout.fillWidth: true
            Layout.column: 0
            Layout.row: page.wide ? 1 : 1
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1

            placeholderText: i18n.t.namePlaceholder
            placeholderTextColor: T.sub
            color: T.text
            font.pixelSize: 16
            leftPadding: 14
            implicitHeight: page.wide ? 44 : 50
            background: Rectangle {
                radius: 14
                color: T.card
                border.color: nameField.activeFocus ? T.accent : T.cardHi
                border.width: nameField.activeFocus ? 2 : 1
            }
        }

        Label {
            text: i18n.t.typeLabel
            color: T.sub
            font.pixelSize: 13
            font.bold: true
            Layout.column: 0
            Layout.row: page.wide ? 2 : 2
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.column: 0
            Layout.row: page.wide ? 3 : 3
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            columns: parent.width > 380 ? 3 : 2
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: Object.keys(T.TYPES)

                delegate: Rectangle {
                    required property string modelData
                    readonly property bool sel: page.selectedType === modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: page.wide ? 44 : 52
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
                            text: i18n.t[T.typeInfo(modelData).key]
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

        // GPS only for outdoor activities
        Rectangle {
            Layout.fillWidth: true
            Layout.column: page.wide ? 1 : 0
            Layout.row: page.wide ? 0 : 4
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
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
                    text: i18n.t.gpsToggle
                    color: T.text
                    font.pixelSize: 13
                    Layout.fillWidth: true
                    Layout.minimumWidth: 60
                    wrapMode: Text.WordWrap
                }
                Switch {
                    id: gpsSwitch
                    checked: true
                    Layout.preferredWidth: 46
                    Layout.minimumWidth: 46
                    Layout.maximumWidth: 46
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

        Item {
            Layout.column: 0
            Layout.row: page.wide ? 0 : 5
            visible: !page.wide
            Layout.fillHeight: !page.wide
        }

        AppButton {
            Layout.fillWidth: true
            Layout.column: page.wide ? 1 : 0
            Layout.row: page.wide ? 1 : 6
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            text: i18n.t.saveWorkout
            enabled: nameField.text.trim().length > 0
            onClicked: {
                store.addWorkout(nameField.text, page.selectedType,
                                 T.typeInfo(page.selectedType).outdoor && gpsSwitch.checked)
                page.stack.pop()
            }
        }
        }
    }
}