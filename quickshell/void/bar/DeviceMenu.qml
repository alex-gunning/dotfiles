import QtQuick
import QtQuick.Controls.Basic

Column {
  id: root
  required property string title
  required property string message
  property string actionText: "Scan"
  property bool actionEnabled: true
  property string prompt: ""
  property string submitText: "Connect"
  property bool secret: false
  property bool numeric: false
  property alias list: results
  property bool selecting: false
  signal action()
  signal submit(string value)
  spacing: 8

  Item {
    width: parent.width
    height: 30
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: root.title
      color: "#1d1d1f"
      font.pixelSize: 15
      font.bold: true
    }
    MenuAction {
      compact: true
      anchors.right: parent.right
      text: root.actionText
      enabled: root.actionEnabled
      onClicked: root.action()
    }
  }
  Text {
    width: parent.width
    text: root.message
    textFormat: Text.PlainText
    color: "#636366"
    font.pixelSize: 13
    wrapMode: Text.Wrap
  }
  ListView {
    id: results
    visible: !root.selecting
    width: parent.width
    height: Math.min(contentHeight, 336)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ScrollBar.vertical: ScrollBar {}
  }

  TextField {
    id: field
    visible: root.selecting && !!root.prompt
    width: parent.width
    height: 36
    placeholderText: root.prompt
    echoMode: root.secret ? TextInput.Password : TextInput.Normal
    inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhSensitiveData
    color: "#1d1d1f"
    font.pixelSize: 13
    leftPadding: 10
    background: Rectangle {
      color: "#f6f7f8"
      border.color: field.activeFocus ? "#148575" : "#d9d9de"
      radius: 7
    }
    onVisibleChanged: {
      clear()
      if (visible) forceActiveFocus()
    }
    onAccepted: if (submitButton.enabled) submitButton.clicked()
  }
  MenuAction {
    id: submitButton
    visible: root.selecting && !!root.submitText
    width: parent.width
    highlightedRow: true
    text: root.submitText
    enabled: !field.visible || (root.numeric ? /^[0-9]{1,6}$/.test(field.text) : field.text.length > 0)
    onClicked: {
      root.submit(field.text)
      field.clear()
    }
  }
}
