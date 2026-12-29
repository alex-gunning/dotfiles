pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

Item {
  id: root
  implicitWidth: indicator.implicitWidth + 8
  implicitHeight: 10
  required property ShellScreen output
  required property color surfaceColor
  required property color edgeColor
  required property color inkColor
  required property color mutedColor

  BatteryProvider { id: power }
  Row {
    id: indicator
    anchors.centerIn: parent
    height: 18
    spacing: 3

      HoverHandler { id: hover; margin: 4 }

      Label {
        visible: power.charging
        text: "ϟ"
        font.bold: true
        font.pixelSize: 16
        color: "white"
      }
      BatteryMeter {
        anchors.verticalCenter: parent.verticalCenter
        percent: power.percent
      }
  }

  component Label: Text {
    font.family: "JetBrains Mono"
    font.pixelSize: 12
    color: root.inkColor
    anchors.verticalCenter: parent.verticalCenter
  }

  component Estimate: Item {
    id: estimate
    required property string title
    required property real seconds
    width: parent.width
    height: 16

    Label { text: estimate.title; color: root.mutedColor }
    Label {
      anchors.right: parent.right
      text: {
        if (estimate.seconds <= 0) return "—"
        const minutes = Math.ceil(estimate.seconds / 60)
        if (minutes < 60) return minutes + " min"
        return Math.floor(minutes / 60) + " h " + minutes % 60 + " min"
      }
    }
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
    visible: root.visible && hover.hovered
    WlrLayershell.namespace: "void-battery-details"
    margins.top: 25
    implicitWidth: 300
    implicitHeight: details.implicitHeight + 32
    mask: Region {}

    Rectangle {
      anchors.fill: parent
      radius: 14
      color: root.surfaceColor
      border.color: root.edgeColor

      Column {
        id: details
        anchors.centerIn: parent
        width: 230
        spacing: 12
        Item {
          width: parent.width
          height: 30
          Label { text: power.status; font.bold: true; font.pixelSize: 24 }
          Label {
            anchors.right: parent.right
            text: power.percent < 0 ? "-" : power.percent + "%"
            font.pixelSize: 24
            font.bold: true
          }
        }
        BatteryMeter {
          width: parent.width
          tint: root.inkColor
          percent: power.percent
        }
        Estimate {
          title: "Time to empty"
          seconds: power.timeToEmpty
        }
        Estimate {
          visible: power.charging
          title: "Time to full"
          seconds: power.timeToFull
        }
        Text {
          visible: power.available && power.capacity > 0
          text: power.stored.toFixed(1) + " / " + power.capacity.toFixed(1) + " Wh"
          font.family: "JetBrains Mono"
          font.pixelSize: 12
          color: root.mutedColor
        }
      }
    }
  }
}
