import QtQuick

Item {
  id: meter
  required property int percent
  required property color accent
  property int segments: 16
  property int gap: 2
  implicitWidth: 94
  implicitHeight: 8

  Row {
    spacing: meter.gap
    Repeater {
      model: meter.segments
      Rectangle {
        required property int index
        width: (meter.width + meter.gap) / meter.segments - meter.gap
        height: meter.height
        radius: 1
        color: "#354538"
        Rectangle {
          height: parent.height
          radius: 1
          color: meter.accent
          width: parent.width * Math.max(0, Math.min(1, meter.percent * meter.segments / 100 - index))
          Behavior on width { NumberAnimation { duration: 200 } }
        }
      }
    }
  }
}
