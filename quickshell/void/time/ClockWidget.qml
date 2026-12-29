import QtQuick
import qs.time
import Quickshell

Text {
  id: clockWidget

  text: hover.hovered ? TimeProvider.utcDateTime : TimeProvider.localDateTime
  font.pixelSize: 15
  color: "white"
  font.family: "JetBrains Mono"
  anchors.verticalCenter: parent.verticalCenter

  HoverHandler {
    id: hover
    margin: 4
  }
}
