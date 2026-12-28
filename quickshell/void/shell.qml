import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

ShellRoot {
  id: root
  readonly property var output: Quickshell.screens.find(s => s.name === "eDP-1") ?? Quickshell.screens[0]
  readonly property var monitor: output ? Hyprland.monitorFor(output) : null
  readonly property bool showPanel: !!output && !monitor?.activeWorkspace?.hasFullscreen
  readonly property color surface: "#101913"
  readonly property color edge: "#354d39"
  readonly property color ink: "#edf5e9"
  readonly property color muted: "#a7bba9"
  readonly property color accent: power.percent < 0 ? muted : power.charging ? "#a5dd69"
    : power.percent <= 10 ? "#ff806e" : power.percent <= 20 ? "#f5c969" : "#8bc34a"

  Battery { id: power }

  component Label: Text {
    font.family: "JetBrains Mono"
    font.pixelSize: 12
    color: root.ink
    anchors.verticalCenter: parent.verticalCenter
  }

  component Surface: PanelWindow {
    screen: root.output
    anchors { top: true; right: true }
    margins.right: 22
    color: "transparent"
    focusable: false
    exclusionMode: ExclusionMode.Ignore
  }

  Surface {
    id: strip
    visible: root.showPanel
    aboveWindows: false
    WlrLayershell.namespace: "void-status"
    margins.top: 1
    implicitHeight: 18
    implicitWidth: modules.implicitWidth + 20

    Rectangle {
      anchors.fill: parent
      radius: 9
      color: root.surface
      border.color: hover.hovered ? root.accent : root.edge
      HoverHandler { id: hover }

      // Add future status widgets alongside the battery here.
      Row {
        id: modules
        anchors.centerIn: parent
        spacing: 8
        height: 18

        Label {
          text: power.charging ? "ϟ" : "BAT"
          color: root.accent
          font.bold: true
          font.pixelSize: power.charging ? 15 : 10
        }
        BatteryMeter {
          anchors.verticalCenter: parent.verticalCenter
          percent: power.percent
          accent: root.accent
        }
        Label {
          text: power.percent < 0 ? "—" : power.percent + "%"
          font.weight: Font.DemiBold
        }
      }
    }
  }

  Surface {
    visible: root.showPanel && hover.hovered
    WlrLayershell.namespace: "void-battery-details"
    margins.top: 25
    implicitWidth: 266
    implicitHeight: 114
    mask: Region {}

    Rectangle {
      anchors.fill: parent
      radius: 14
      color: root.surface
      border.color: root.edge

      Column {
        anchors.centerIn: parent
        width: 230
        spacing: 12
        Item {
          width: parent.width
          height: 30
          Label { text: power.status; color: root.accent; font.bold: true; font.pixelSize: 14 }
          Label {
            anchors.right: parent.right
            text: power.percent < 0 ? "—" : power.percent + "%"
            font.pixelSize: 24
            font.bold: true
          }
        }
        BatteryMeter {
          width: parent.width
          segments: 29
          height: 10
          accent: root.accent
          percent: power.percent
        }
        Item {
          width: parent.width
          height: 16
          Label {
            text: power.capacity > 0 ? power.stored.toFixed(1) + " / " + power.capacity.toFixed(1) + " Wh" : power.device
            color: root.muted
          }
          Label {
            anchors.right: parent.right
            text: power.watts.toFixed(1) + " W"
          }
        }
      }
    }
  }
}
