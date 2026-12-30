import QtQuick
import QtQuick.Controls.Basic

Button {
  id: action
  property string subtitle: ""
  property bool highlightedRow: false
  property bool compact: false
  implicitHeight: subtitle ? 48 : 30
  implicitWidth: titleLabel.implicitWidth + 20
  leftPadding: 10
  rightPadding: 10
  hoverEnabled: true

  background: Rectangle {
    radius: 8
    color: action.down ? "#cce9e3" : action.hovered && action.enabled ? "#e5f4f1"
           : action.highlightedRow ? "#edf8f5" : action.compact ? "#f1f2f4" : "transparent"
    border.color: action.visualFocus ? "#148575" : "transparent"
  }
  contentItem: Column {
    id: labels
    spacing: 2
    anchors.verticalCenter: parent.verticalCenter
    Text {
      id: titleLabel
      width: parent.width
      text: action.text
      font.pixelSize: 13
      font.bold: action.highlightedRow || action.compact
      textFormat: Text.PlainText
      elide: Text.ElideRight
      color: action.highlightedRow ? "#086c57" : action.enabled ? "#1d1d1f" : "#76767b"
    }
    Text {
      visible: !!action.subtitle
      width: parent.width
      text: action.subtitle
      textFormat: Text.PlainText
      font.pixelSize: 12
      elide: Text.ElideRight
      color: "#636366"
    }
  }
}
