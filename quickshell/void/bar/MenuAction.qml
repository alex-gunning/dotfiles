import QtQuick
import qs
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
    color: action.down ? Colors.pressed : action.hovered && action.enabled ? Colors.hover
           : action.highlightedRow ? Colors.selected : action.compact ? Colors.control : "transparent"
    border.color: action.visualFocus ? Colors.accent : "transparent"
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
      color: action.highlightedRow ? Colors.accent : action.enabled ? Colors.foreground : Colors.muted
    }
    Text {
      visible: !!action.subtitle
      width: parent.width
      text: action.subtitle
      textFormat: Text.PlainText
      font.pixelSize: 12
      elide: Text.ElideRight
      color: Colors.secondary
    }
  }
}
