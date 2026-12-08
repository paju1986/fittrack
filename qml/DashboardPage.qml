import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Page {
    id: page
    property var stack: stackView
    property var zone: T.zoneFor(tracker.hr, T.hrMaxFor(profile.age))
    readonly property bool wide: page.width > page.height
    background: Rectangle { color: T.bg }

    property var trackPts: []
    property string toastMsg: ""
    property string lastGpxPath: ""

    function clearTrack() { trackPts = []; map.requestPaint() }

    function finishWorkout(exportGpx) {
        var session = tracker.finish()
        page.clearTrack()
        if (session.points.length > 0 || session.duration > 0) {
            var sid = store.saveSession(session)
            if (exportGpx && session.points.length > 0) {
                page.lastGpxPath = store.exportGpx(sid)
                page.toastMsg = i18n.t.gpxSaved + page.lastGpxPath
                toastShow.restart()
            }
        } else {
            page.toastMsg = i18n.t.emptySession
            toastShow.restart()
        }
        page.stack.pop()
    }

    Component.onCompleted: {
        if (tracker.state === 0) page.stack.pop()
        var pts = tracker.getTrackPoints()
        var arr = []
        for (var i = 0; i < pts.length; i++)
            arr.push({ lat: pts[i].lat, lon: pts[i].lon })
        page.trackPts = arr
        map.requestPaint()
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ------- Header -------
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            Label {
                text: T.typeInfo(tracker.activityType).icon
                font.pixelSize: 24
            }
            Label {
                text: tracker.name
                color: T.text
                font.pixelSize: 20
                font.bold: true
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Rectangle {
                radius: 10
                color: tracker.state === 1 ? T.accent : T.warn
                implicitWidth: stateLabel.implicitWidth + 18
                implicitHeight: 26
                Label {
                    id: stateLabel
                    anchors.centerIn: parent
                    text: tracker.state === 1 ? i18n.t.running : i18n.t.paused
                    color: "#06281c"
                    font.pixelSize: 11
                    font.bold: true
                }
            }
        }

        // ------- Body: single column in portrait, two columns in landscape -------
        GridLayout {
            id: body
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 12
            rowSpacing: 12

        // ------- Timer -------
        Rectangle {
            Layout.column: 0
            Layout.row: 0
            Layout.fillWidth: true
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            Layout.fillHeight: page.wide
            Layout.preferredHeight: page.wide ? 96 : 92
            radius: 16
            color: T.card

            Label {
                anchors.centerIn: parent
                text: T.fmtDuration(tracker.elapsed)
                color: T.text
                font.pixelSize: page.wide ? 34 : 52
                font.family: "monospace"
                font.bold: true
            }
        }

        // ------- Heart rate -------
        Rectangle {
            Layout.column: 0
            Layout.row: page.wide ? 1 : 1
            Layout.fillWidth: true
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            Layout.fillHeight: page.wide
            Layout.preferredHeight: page.wide ? 84 : 122
            radius: 16
            color: T.card
            border.color: hrMonitor.connected ? Qt.alpha(T.heart, 0.5) : T.cardHi
            border.width: 1

            RowLayout {
                anchors.centerIn: parent
                spacing: 14

                Label {
                    text: "♥"
                    font.pixelSize: 34
                    color: T.hrColor(tracker.hr)
                    SequentialAnimation on scale {
                        loops: Animation.Infinite
                        running: tracker.hr > 0
                        ScaleAnimator { from: 1.0; to: 1.25; duration: 450; easing.type: Easing.OutQuad }
                        ScaleAnimator { from: 1.25; to: 1.0; duration: 450; easing.type: Easing.InQuad }
                    }
                }

                ColumnLayout {
                    spacing: 0
                    Label {
                        text: tracker.hr > 0 ? tracker.hr : "--"
                        color: T.hrColor(tracker.hr)
                        font.pixelSize: 44
                        font.bold: true
                        font.family: "monospace"
                    }
                    Label {
                        text: hrMonitor.connected ? i18n.t.hrUnit + " · " + hrMonitor.deviceName
                                                  : i18n.t.hrNotConnected
                        color: T.sub
                        font.pixelSize: 12
                    }
                    Rectangle {
                        visible: tracker.hr > 0
                        radius: 8
                        implicitHeight: 22
                        implicitWidth: zoneRow.implicitWidth + 16
                        Layout.topMargin: 4
                        color: page.zone ? Qt.alpha(page.zone.color, 0.16) : T.cardHi
                        border.color: page.zone ? page.zone.color : T.cardHi
                        border.width: 1

                        RowLayout {
                            id: zoneRow
                            anchors.centerIn: parent
                            spacing: 6
                            Label {
                                text: page.zone
                                      ? i18n.t[page.zone.key] + " · " + page.zone.pct + "% " + i18n.t.hrMaxWord + " (" + page.zone.range + ")"
                                      : i18n.t.zoneHint
                                color: page.zone ? page.zone.color : T.sub
                                font.pixelSize: 11
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                ColumnLayout {
                    spacing: 2
                    Label { text: i18n.t.hrMaxLabel + (tracker.hrMax || "--"); color: T.sub; font.pixelSize: 12; Layout.alignment: Qt.AlignRight }
                    Label { text: i18n.t.hrAvgLabel + (tracker.hrAvg || "--"); color: T.sub; font.pixelSize: 12; Layout.alignment: Qt.AlignRight }
                }
            }
        }

        // ------- Metrics -------
        GridLayout {
            Layout.column: page.wide ? 1 : 0
            Layout.row: page.wide ? 0 : 2
            Layout.fillWidth: true
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            Layout.fillHeight: page.wide
            columns: 3
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: [
                    { label: i18n.t.mDistance, value: T.fmtKm(tracker.distance), unit: "km" },
                    { label: i18n.t.mSpeed, value: T.fmtSpeed(tracker.speed), unit: "km/h" },
                    { label: i18n.t.mPace, value: T.fmtPace(tracker.speed), unit: "/km" },
                    { label: i18n.t.mAvgSpeed, value: T.fmtSpeed(tracker.avgSpeed), unit: "km/h" },
                    { label: i18n.t.mAvgPace, value: T.fmtAvgPace(tracker.avgSpeed), unit: "/km" },
                    { label: i18n.t.mMaxSpeed, value: T.fmtSpeed(tracker.maxSpeed), unit: "km/h" }
                ]

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 74
                    radius: 14
                    color: T.card

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 1
                        Label {
                            text: modelData.label
                            color: T.sub
                            font.pixelSize: 11
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Label {
                            text: modelData.value
                            color: T.text
                            font.pixelSize: 21
                            font.bold: true
                            font.family: "monospace"
                            Layout.alignment: Qt.AlignHCenter
                        }
                        Label {
                            text: modelData.unit
                            color: T.sub
                            font.pixelSize: 10
                            Layout.alignment: Qt.AlignHCenter
                        }
                    }
                }
            }
        }

        // ------- GPS + map -------
        Rectangle {
            Layout.column: page.wide ? 1 : 0
            Layout.row: page.wide ? 1 : 3
            Layout.fillWidth: true
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            Layout.fillHeight: true
            Layout.preferredHeight: visible ? (page.wide ? -1 : 150) : 0
            visible: tracker.useGps
            radius: 14
            color: T.card
            clip: true

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: tracker.hasGpsFix
                              ? i18n.t.gpsActive + tracker.accuracy.toFixed(0) + " m)"
                              : i18n.t.gpsWaiting
                        color: tracker.hasGpsFix ? T.accent : T.sub
                        font.pixelSize: 12
                        Layout.fillWidth: true
                    }
                    Label {
                        text: tracker.pointCount + " pts"
                        color: T.sub
                        font.pixelSize: 12
                    }
                }

                Canvas {
                    id: map
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    onPaint: {
                        var ctx = getContext("2d")
                        ctx.reset()
                        var pts = page.trackPts
                        if (pts.length === 0) return
                        var w = width, h = height, pad = 14
                        var minLat = 1e9, maxLat = -1e9, minLon = 1e9, maxLon = -1e9
                        for (var i = 0; i < pts.length; i++) {
                            minLat = Math.min(minLat, pts[i].lat); maxLat = Math.max(maxLat, pts[i].lat)
                            minLon = Math.min(minLon, pts[i].lon); maxLon = Math.max(maxLon, pts[i].lon)
                        }
                        var spanLat = Math.max(maxLat - minLat, 1e-5)
                        var spanLon = Math.max(maxLon - minLon, 1e-5)
                        function px(lon) { return pad + (lon - minLon) / spanLon * (w - 2 * pad) }
                        function py(lat) { return h - pad - (lat - minLat) / spanLat * (h - 2 * pad) }

                        ctx.strokeStyle = "#34d399"
                        ctx.lineWidth = 2.5
                        ctx.lineJoin = "round"
                        ctx.beginPath()
                        ctx.moveTo(px(pts[0].lon), py(pts[0].lat))
                        for (var j = 1; j < pts.length; j++)
                            ctx.lineTo(px(pts[j].lon), py(pts[j].lat))
                        ctx.stroke()

                        var last = pts[pts.length - 1]
                        ctx.fillStyle = "#f43f5e"
                        ctx.beginPath()
                        ctx.arc(px(last.lon), py(last.lat), 4.5, 0, 2 * Math.PI)
                        ctx.fill()
                    }
                }
            }

            Connections {
                target: tracker
                function onTrackPointAdded(lat, lon, dist) {
                    var pts = page.trackPts.slice()
                    pts.push({ lat: lat, lon: lon })
                    page.trackPts = pts
                    map.requestPaint()
                }
            }
        }

        // ------- Waiting for GPS -------
        Rectangle {
            visible: tracker.waitingGps
            Layout.column: 0
            Layout.row: page.wide ? 2 : 4
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            radius: 12
            color: T.card
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                Label { text: i18n.t.waitingGps; color: T.sub; font.pixelSize: 14 }
                Item { Layout.fillWidth: true }
                AppButton {
                    text: i18n.t.skipWait
                    baseColor: T.accent
                    fontPx: 14
                    onClicked: tracker.skipGpsWait()
                }
            }
        }

        // ------- Controls -------
        RowLayout {
            Layout.column: page.wide ? 1 : 0
            Layout.row: page.wide ? 2 : 5
            Layout.fillWidth: true
            Layout.preferredWidth: page.wide ? (body.width - 12) / 2 : -1
            spacing: 10

            AppButton {
                Layout.fillWidth: true
                text: tracker.state === 2 ? i18n.t.resume : i18n.t.pauseBtn
                baseColor: tracker.state === 2 ? T.accent : T.warn
                fgColor: tracker.state === 2 ? T.accentFg : "#3a2503"
                onClicked: tracker.state === 2 ? tracker.resume() : tracker.pause()
            }

            AppButton {
                Layout.fillWidth: true
                text: i18n.t.finishBtn
                baseColor: T.danger
                fgColor: "white"
                onClicked: finishDialog.open()
            }
        }
        }
    }

    // ------- Finish dialog -------
    Popup {
        id: finishDialog
        modal: true
        anchors.centerIn: Overlay.overlay
        width: Math.min((Overlay.overlay ? Overlay.overlay.width : 480) - 48, 360)
        padding: 18
        background: Rectangle { radius: 18; color: T.card; border.color: T.cardHi }

        ColumnLayout {
            anchors.fill: parent
            spacing: 12

            Label {
                text: i18n.t.finishQ
                color: T.text
                font.pixelSize: 18
                font.bold: true
            }
            Label {
                text: i18n.t.durLabel + T.fmtDuration(tracker.elapsed) +
                      i18n.t.distLabel + T.fmtKm(tracker.distance) + " km"
                color: T.sub
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
                visible: tracker.useGps
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                AppButton {
                    Layout.fillWidth: true
                    text: i18n.t.keepGoing
                    baseColor: T.cardHi
                    fgColor: T.text
                    onClicked: finishDialog.close()
                }
                AppButton {
                    Layout.fillWidth: true
                    text: i18n.t.saveBtn
                    onClicked: {
                        finishDialog.close()
                        page.finishWorkout(tracker.useGps)
                    }
                }
            }

            AppButton {
                Layout.fillWidth: true
                text: i18n.t.discard
                baseColor: T.cardHi
                fgColor: T.heart
                onClicked: {
                    finishDialog.close()
                    tracker.cancel()   // salir sin guardar
                    page.stack.pop()
                }
            }
        }
    }

    // ------- GPX toast -------
    Rectangle {
        id: toast
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottomMargin: 90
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