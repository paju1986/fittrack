import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    readonly property bool wide: page.width > page.height
    readonly property int rowsFit: page.wide ? 2 : 1
    readonly property int cols: Math.max(1, Math.ceil(workouts.length / rowsFit))
    readonly property real cardW: page.wide ? (listScroll.width - 8) / 2 : listScroll.width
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

        // ------- Header -------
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

            // Heart rate chip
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
                              ? hrMonitor.bpm + " " + i18n.t.hrUnit : "H9"
                        color: T.text
                        font.pixelSize: 14
                        font.bold: true
                    }
                }

            }

            AppButton {
                text: i18n.t.history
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

        // ------- Workout list -------
        Label {
            text: i18n.t.myWorkouts
            color: T.sub
            font.pixelSize: 13
            font.bold: true
            font.capitalization: Font.AllUppercase
            topPadding: 6
        }

        ScrollView {
            id: listScroll
            contentWidth: page.wide ? listColumn.width : width
            contentHeight: page.wide ? height : listColumn.height
            Component.onCompleted: Qt.callLater(function () {
                console.log("FT INIT2 w", width, "cw", contentWidth, "ch", contentHeight)
            })
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            ScrollBar.vertical: ScrollBar {}

            Item {
                width: Math.max(listScroll.width, listColumn.width)
                height: listColumn.height

            GridLayout {
                id: listColumn
                width: page.wide ? (page.cols * page.cardW + (page.cols - 1) * 8)
                                : listScroll.width
                columnSpacing: 8
                rowSpacing: 8
                columns: page.wide ? page.cols : 1

                Repeater {
                    model: page.workouts

                    delegate: Rectangle {
                        required property var modelData
                        width: page.cardW
                        height: 64
                        radius: 14
                        color: rowTap.pressed ? T.cardHi : T.card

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
                                    text: i18n.t[T.typeInfo(modelData.type).key] +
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

                        TapHandler {
                            id: rowTap
                            onTapped: {
                                tracker.start(modelData.name, modelData.type, modelData.gps)
                                page.stack.push(dashboardComponent)
                            }
                        }
                    }
                }

                Label {
                    visible: page.workouts.length === 0
                    Layout.columnSpan: page.cols
                    text: i18n.t.emptyHome
                    color: T.sub
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                    topPadding: 30
                }
            }
            }
        }

        // ------- New button -------
        AppButton {
            Layout.fillWidth: true
            text: i18n.t.newWorkoutBtn
            onClicked: page.stack.push(newWorkoutComponent)
        }
    }

    Component { id: newWorkoutComponent; NewWorkoutPage {} }
    Component { id: historyComponent; HistoryPage {} }
    Component { id: optionsComponent; OptionsPage {} }

    // ------- Hamburger menu -------
    Popup {
        id: menuPopup
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min((Overlay.overlay ? Overlay.overlay.width : 480) - 64, 300)
        padding: 14
        background: Rectangle { radius: 18; color: T.card; border.color: T.cardHi }

        ColumnLayout {
            anchors.fill: parent
            spacing: 8

            Label {
                text: i18n.t.menu
                color: T.sub
                font.pixelSize: 12
                font.bold: true
            }
            AppButton {
                Layout.fillWidth: true
                text: i18n.t.optionsBtn
                baseColor: T.cardHi
                fgColor: T.text
                onClicked: {
                    menuPopup.close()
                    page.stack.push(optionsComponent)
                }
            }
            AppButton {
                Layout.fillWidth: true
                text: i18n.t.close
                baseColor: T.cardHi
                fgColor: T.sub
                onClicked: menuPopup.close()
            }
        }
    }
}