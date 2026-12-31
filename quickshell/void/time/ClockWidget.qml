import QtQuick
import qs
import qs.time
import Quickshell

Text {
  id: clockWidget

  text: hover.hovered ? TimeProvider.utcDateTime : TimeProvider.localDateTime
  font.pixelSize: 15
  color: Colors.accent
  font.family: "JetBrains Mono"
  anchors.verticalCenter: parent.verticalCenter

  HoverHandler {
    id: hover
    margin: 4
  }
}
