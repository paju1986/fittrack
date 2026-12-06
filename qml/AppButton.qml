import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Layouts
import "theme.js" as T

Button {
    id: control
    property color baseColor: T.accent
    property color fgColor: T.accentFg
    property int fontPx: 16

    implicitHeight: 48
    leftPadding: 16
    rightPadding: 16

    background: Rectangle {
        radius: 14
        color: control.enabled
               ? (control.down ? Qt.darker(control.baseColor, 1.2) : control.baseColor)
               : T.cardHi
        border.color: control.hovered && control.enabled ? Qt.lighter(control.baseColor, 1.2) : "transparent"
        border.width: 1
        Behavior on color { ColorAnimation { duration: 120 } }
    }

    contentItem: Label {
        text: control.text
        color: control.enabled ? control.fgColor : T.sub
        font.pixelSize: control.fontPx
        font.bold: true
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}