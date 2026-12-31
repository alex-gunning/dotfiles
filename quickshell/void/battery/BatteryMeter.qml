import QtQuick
import qs

Item {
  id: meter
  required property int percent
  property color tint: Colors.icon
  implicitWidth: 35
  implicitHeight: 12

  Rectangle {
    anchors.left: parent.left
    anchors.right: terminal.left
    anchors.rightMargin: 1
    height: parent.height
    radius: 3
    color: "transparent"
    border.color: meter.tint

    Rectangle {
      x: 2
      y: 2
      width: (parent.width - 4) * Math.max(0, Math.min(1, meter.percent / 100))
      height: parent.height - 4
      radius: 1
      color: meter.tint
      Behavior on width { NumberAnimation { duration: 200 } }
    }
  }

  Rectangle {
    id: terminal
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: 2
    height: 4
    radius: 1
    color: meter.tint
  }
}
