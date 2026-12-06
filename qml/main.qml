import QtQuick
import QtQuick.Controls 2.15
import QtQuick.Window

ApplicationWindow {
    id: root
    visible: true
    title: "FitTrack"
    width: Math.min(Screen.width, 480)
    height: Math.min(Screen.height, 860)
    color: "#0f1526"

    property var stack: stackView

    StackView {
        id: stackView
        anchors.fill: parent
        initialItem: homeComponent
        pushEnter: Transition {
            PropertyAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
        }
        pushExit: Transition {
            PropertyAnimation { property: "opacity"; from: 1; to: 0; duration: 160 }
        }
        popEnter: Transition {
            PropertyAnimation { property: "opacity"; from: 0; to: 1; duration: 160 }
        }
        popExit: Transition {
            PropertyAnimation { property: "opacity"; from: 1; to: 0; duration: 160 }
        }
    }

    Component { id: homeComponent; HomePage {} }
    Component { id: dashboardComponent; DashboardPage {} }
    Component { id: newWorkoutComponent; NewWorkoutPage {} }
    Component { id: historyComponent; HistoryPage {} }

    property Component dashboardComp: dashboardComponent
    property Component newWorkoutComp: newWorkoutComponent
    property Component historyComp: historyComponent

    signal navPush(string which)
    onNavPush: function (which) {
        if (which === "dashboard") stackView.push(dashboardComponent)
        else if (which === "new") stackView.push(newWorkoutComponent)
        else if (which === "history") stackView.push(historyComponent)
    }

    Component.onCompleted: {
        var args = Qt.application.arguments
        for (var i = 0; i < args.length; i++) {
            if (args[i] === "--dashboard") navPush("dashboard")
            else if (args[i] === "--new") navPush("new")
            else if (args[i] === "--history") navPush("history")
        }
    }
}