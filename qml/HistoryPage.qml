import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property var sessions: []

    function refresh() { sessions = store.getSessions() }

    Component.onCompleted: refresh()

    Connections {
        target: store
        function onSessionsChanged() { page.refresh() }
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
                text: i18n.t.history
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
                id: col
                width: parent.width
                spacing: 8

                Repeater {
                    model: page.sessions

                    delegate: Rectangle {
                        required property var modelData
                        width: col.width
                        height: 78
                        radius: 14
                        color: itemMa.pressed ? T.cardHi : T.card

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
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
                                    font.pixelSize: 15
                                    font.bold: true
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: T.fmtDate(modelData.created) + " · " +
                                          T.fmtDuration(modelData.duration) +
                                          (modelData.gps && modelData.distance > 0
                                           ? " · " + T.fmtKm(modelData.distance) + " km" : "")
                                    color: T.sub
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            Label { text: "›"; color: T.sub; font.pixelSize: 22 }
                        }

                        MouseArea {
                            id: itemMa
                            anchors.fill: parent
                            onClicked: page.stack.push(sessionDetailComponent,
                                                        { session: modelData })
                        }
                    }
                }

                Label {
                    visible: page.sessions.length === 0
                    text: i18n.t.emptyHistory
                    color: T.sub
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                    topPadding: 30
                }
            }
        }
    }

    // ------- Session detail page (pushed on card click) -------
    Component {
        id: sessionDetailComponent
        SessionDetailPage {}
    }
}