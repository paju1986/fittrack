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
                text: i18n.t.options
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
                            text: i18n.t.yourData
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: i18n.t.sex; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            AppButton {
                                text: i18n.t.man
                                baseColor: selSex === 0 ? T.accent : T.cardHi
                                fgColor: selSex === 0 ? T.accentFg : T.text
                                fontPx: 13
                                Layout.fillWidth: true
                                onClicked: selSex = 0
                            }
                            AppButton {
                                text: i18n.t.woman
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
                            Label { text: i18n.t.age; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
                            TextField {
                                id: ageF
                                Layout.fillWidth: true
                                color: T.text
                                placeholderText: i18n.t.yearsPlaceholder
                                font.pixelSize: 15
                                validator: IntValidator { bottom: 10; top: 110 }
                                inputMethodHints: Qt.ImhDigitsOnly
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Label { text: i18n.t.height; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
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
                            Label { text: i18n.t.weight; color: T.text; font.pixelSize: 14; Layout.preferredWidth: 70 }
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

                // ------- Language -------
                Rectangle {
                    width: parent.width
                    height: langCol.implicitHeight + 28
                    radius: 16
                    color: T.card
                    border.color: T.cardHi
                    border.width: 1

                    ColumnLayout {
                        id: langCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 8

                        Label {
                            text: i18n.t.language
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        ComboBox {
                            id: langCombo
                            Layout.fillWidth: true
                            implicitHeight: 44
                            model: i18n.langs
                            textRole: "name"
                            currentIndex: {
                                for (var i = 0; i < i18n.langs.length; i++)
                                    if (i18n.langs[i].code === i18n.lang) return i
                                return 0
                            }
                            onActivated: function (index) {
                                i18n.setLang(i18n.langs[index].code)
                            }
                            contentItem: Text {
                                text: langCombo.displayText
                                color: T.text
                                font.pixelSize: 14
                                verticalAlignment: Text.AlignVCenter
                                leftPadding: 12
                            }
                            background: Rectangle {
                                radius: 10
                                color: T.cardHi
                                border.color: langCombo.activeFocus ? T.accent : T.cardHi
                                border.width: 1
                            }
                            delegate: ItemDelegate {
                                width: langCombo.width
                                height: 40
                                contentItem: Text {
                                    text: i18n.langs[index].name
                                    color: highlighted ? T.bg : T.text
                                    font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter
                                    leftPadding: 12
                                }
                                highlighted: langCombo.highlightedIndex === index
                                background: Rectangle {
                                    color: highlighted ? T.accent : T.card
                                }
                            }
                            popup: Popup {
                                y: langCombo.height + 2
                                width: langCombo.width
                                implicitHeight: contentItem.implicitHeight + 2
                                padding: 1
                                contentItem: ListView {
                                    clip: true
                                    implicitHeight: contentHeight
                                    model: langCombo.popup.visible ? langCombo.delegateModel : null
                                    currentIndex: langCombo.highlightedIndex
                                }
                                background: Rectangle {
                                    radius: 10
                                    color: T.card
                                    border.color: T.cardHi
                                    border.width: 1
                                }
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
                            text: i18n.t.hrMonitorTitle
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Label {
                            text: hrMonitor.connected
                                  ? i18n.t.connectedPrefix + hrMonitor.deviceName
                                  : i18n.t.notConnected
                            color: hrMonitor.connected ? T.accent : T.sub
                            font.pixelSize: 13
                        }
                        AppButton {
                            Layout.fillWidth: true
                            text: i18n.t.discoverBtn
                            baseColor: T.cardHi
                            fgColor: T.text
                            onClicked: devicePopup.open()
                        }
                    }
                }

                // ------- Bangle.js watch -------
                Rectangle {
                    width: parent.width
                    height: bgCol.implicitHeight + 24
                    radius: 16
                    color: T.card
                    border.color: bangle.connected ? Qt.alpha(T.accent, 0.45) : T.cardHi
                    border.width: 1

                    ColumnLayout {
                        id: bgCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.margins: 14
                        spacing: 8

                        Label {
                            text: i18n.t.bangleTitle
                            color: T.sub
                            font.pixelSize: 11
                            font.bold: true
                        }
                        Label {
                            text: bangle.connected
                                  ? i18n.t.connectedPrefix + bangle.deviceName
                                  : i18n.t.bangleHint
                            color: bangle.connected ? T.accent : T.sub
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                        AppButton {
                            text: i18n.t.discoverBtn
                            baseColor: T.cardHi
                            fgColor: T.text
                            onClicked: banglePopup.open()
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
                            text: i18n.t.hrMaxTitle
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
                            Label { text: i18n.t.hrUnit; color: T.sub; font.pixelSize: 14; Layout.alignment: Qt.AlignBottom }
                        }
                        Label {
                            text: page.hrMax > 0
                                  ? i18n.t.tanakaHint
                                  : i18n.t.ageHint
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
                            text: i18n.t.zonesTitle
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
                                    text: i18n.t[modelData.key]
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
                    text: i18n.t.saveProfile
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
    BanglePopup { id: banglePopup }
}