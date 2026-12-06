import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    property var session: ({})
    property string toastMsg: ""
    background: Rectangle { color: T.bg }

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
                text: T.typeInfo(page.session.type || "otro").icon + "  " +
                      (page.session.name || "")
                color: T.text
                font.pixelSize: 18
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        Label {
            text: T.fmtDate(page.session.created || "")
            color: T.sub
            font.pixelSize: 12
        }

        Item {
            Layout.fillWidth: true
            height: grid.implicitHeight + 28

            Rectangle {
                anchors.fill: parent
                radius: 14
                color: T.card
            }

            GridLayout {
                id: grid
                anchors.centerIn: parent
                width: parent.width - 28
                columns: 2
                columnSpacing: 24
                rowSpacing: 8

                Repeater {
                    model: [
                        { l: i18n.t.durL, v: T.fmtDuration(page.session.duration || 0) },
                        { l: i18n.t.distL, v: T.fmtKm(page.session.distance || 0) + " km" },
                        { l: i18n.t.mAvgSpeed, v: T.fmtSpeed(page.session.avg_speed || 0) + " km/h" },
                        { l: i18n.t.mMaxSpeed, v: T.fmtSpeed(page.session.max_speed || 0) + " km/h" },
                        { l: i18n.t.hrAvgL, v: String(page.session.hr_avg || "--") },
                        { l: i18n.t.hrMaxL, v: String(page.session.hr_max || "--") }
                    ]

                    delegate: RowLayout {
                        required property var modelData
                        Label { text: modelData.l; color: T.sub; font.pixelSize: 13 }
                        Label { text: modelData.v; color: T.text; font.pixelSize: 13; font.bold: true }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            AppButton {
                Layout.fillWidth: true
                text: i18n.t.exportGpx
                visible: (page.session.points || []).length > 0
                onClicked: {
                    var path = store.exportGpx(page.session.id)
                    page.toastMsg = path ? i18n.t.gpxSaved + path : i18n.t.noGpxPoints
                    toastShow.restart()
                }
            }

            AppButton {
                text: "✕"
                baseColor: T.cardHi
                fgColor: T.danger
                implicitWidth: 48
                onClicked: {
                    store.deleteSession(page.session.id)
                    page.stack.pop()
                }
            }
        }
    }

    // ------- Toast -------
    Rectangle {
        id: toast
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 24
        width: Math.min(parent.width - 32, 400)
        radius: 12
        color: T.cardHi
        border.color: T.accent
        visible: opacity > 0
        opacity: 0
        z: 50

        Label {
            anchors.centerIn: parent
            width: parent.width - 24
            text: page.toastMsg
            color: T.text
            font.pixelSize: 12
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }

        SequentialAnimation {
            id: toastShow
            running: false
            NumberAnimation { target: toast; property: "opacity"; from: 0; to: 1; duration: 200 }
            PauseAnimation { duration: 3500 }
            NumberAnimation { target: toast; property: "opacity"; to: 0; duration: 400 }
        }
    }
}