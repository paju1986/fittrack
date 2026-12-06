import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    background: Rectangle { color: T.bg }

    property var sessions: []
    property string toastMsg: ""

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
                text: "Historial"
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
                            onClicked: detailDialog.show(modelData)
                        }
                    }
                }

                Label {
                    visible: page.sessions.length === 0
                    text: "Sin sesiones guardadas todavía.\nCompleta un entrenamiento para verlo aquí."
                    color: T.sub
                    font.pixelSize: 14
                    horizontalAlignment: Text.AlignHCenter
                    width: parent.width
                    topPadding: 30
                }
            }
        }
    }

    // ------- Detalle -------
    Popup {
        id: detailDialog
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min(Overlay.overlay.width - 32, 420)
        padding: 18
        property var session: ({})
        background: Rectangle { radius: 18; color: T.card; border.color: T.cardHi }

        function show(s) { detailDialog.session = s; detailDialog.open() }

        ColumnLayout {
            anchors.fill: parent
            spacing: 10

            Label {
                text: T.typeInfo(detailDialog.session.type || "otro").icon + "  " +
                      (detailDialog.session.name || "")
                color: T.text
                font.pixelSize: 18
                font.bold: true
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
            Label {
                text: T.fmtDate(detailDialog.session.created || "")
                color: T.sub
                font.pixelSize: 12
            }

            GridLayout {
                columns: 2
                columnSpacing: 24
                rowSpacing: 6
                Layout.fillWidth: true

                Repeater {
                    model: [
                        { l: "Duración", v: T.fmtDuration(detailDialog.session.duration || 0) },
                        { l: "Distancia", v: T.fmtKm(detailDialog.session.distance || 0) + " km" },
                        { l: "Vel. media", v: T.fmtSpeed(detailDialog.session.avg_speed || 0) + " km/h" },
                        { l: "Vel. máx", v: T.fmtSpeed(detailDialog.session.max_speed || 0) + " km/h" },
                        { l: "FC media", v: String(detailDialog.session.hr_avg || "--") },
                        { l: "FC máx", v: String(detailDialog.session.hr_max || "--") }
                    ]

                    delegate: RowLayout {
                        required property var modelData
                        Label { text: modelData.l; color: T.sub; font.pixelSize: 13 }
                        Label { text: modelData.v; color: T.text; font.pixelSize: 13; font.bold: true }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                AppButton {
                    Layout.fillWidth: true
                    text: "⬇ Exportar GPX"
                    visible: (detailDialog.session.points || []).length > 0
                    onClicked: {
                        var path = store.exportGpx(detailDialog.session.id)
                        detailDialog.close()
                        page.toastMsg = path ? "GPX guardado:\n" + path : "Sin puntos GPS"
                        toastShow.restart()
                    }
                }

                AppButton {
                    text: "✕"
                    baseColor: T.cardHi
                    fgColor: T.danger
                    implicitWidth: 48
                    onClicked: {
                        store.deleteSession(detailDialog.session.id)
                        detailDialog.close()
                    }
                }

                AppButton {
                    Layout.fillWidth: true
                    text: "Cerrar"
                    baseColor: T.cardHi
                    fgColor: T.text
                    onClicked: detailDialog.close()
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