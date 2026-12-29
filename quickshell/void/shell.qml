import QtQuick
import Quickshell
import Quickshell.Hyprland

// Components
import qs.bar
import qs.battery
import qs.time
import qs.workspace

ShellRoot {
  id: root
  readonly property var output: Quickshell.screens.find(s => s.name === "eDP-1") ?? Quickshell.screens[0]
  readonly property var monitor: output ? Hyprland.monitorFor(output) : null
  readonly property bool emacsSpanning: Hyprland.toplevels.values.some(win => win.workspace?.active && win.lastIpcObject.tags?.includes("emacs-span"))
  readonly property bool showPanel: !!output && !monitor?.activeWorkspace?.hasFullscreen && !emacsSpanning

  // The dual-screen Emacs shortcut uses a window tag instead of fullscreen.
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "tagwindow" || event.name === "changefloatingmode")
        Hyprland.refreshToplevels();
    }
  }
  readonly property color surfaceColor: "white"
  readonly property color edgeColor: "#d9d9de"
  readonly property color inkColor: "#1d1d1f"
  readonly property color mutedColor: "#636366"

  SystemBar {
    screen: root.output
    showPanel: root.showPanel

    Workspaces {
      anchors.left: parent.left
      anchors.leftMargin: 12
      anchors.verticalCenter: parent.verticalCenter
    }


    // Rectangle { // Debugging rightCluster with rectangle
    //   anchors.fill: rightCluster
    //   // color: "#40ff0000"
    //   // border.color: "red"
    // }
    Row {
      id: rightCluster

      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      anchors.rightMargin: 12

      layoutDirection: Qt.RightToLeft
      spacing: 12
      height: parent.height

      ClockWidget {
        anchors.verticalCenter: parent.verticalCenter
      }
      BatteryWidget {
        anchors.verticalCenter: parent.verticalCenter

        output: root.output
        surfaceColor: root.surfaceColor
        edgeColor: root.edgeColor
        inkColor: root.inkColor
        mutedColor: root.mutedColor
      }

    }
  }
}
