import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import QtQuick
import qs
import QtQuick.Layouts

RowLayout {
  spacing: 6

  Repeater {
    model: 9

    Rectangle {
      id: wsButton
      required property int index

      property var ws: Hyprland.workspaces.values.find(w => w.id === index + 1)
      property bool isActive: Hyprland.focusedWorkspace?.id === (index + 1)

      implicitWidth: label.implicitWidth + 14

      implicitHeight: 22
      radius: 6

      color: isActive ? Colors.selected : (ws ? Colors.surface : "transparent")

      Behavior on color {
        ColorAnimation {
          duration: 150
        }
      }

      Text {
        id: label
        anchors.centerIn: parent
        text: wsButton.index + 1
        color: wsButton.isActive ? Colors.accent : (wsButton.ws ? Colors.foreground : Colors.muted)

        font {
          pixelSize: 14
          weight: 500
        }
      }

      MouseArea {
        anchors.fill: parent
        onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + (wsButton.index + 1) + " })")
      }
    }
  }
}
