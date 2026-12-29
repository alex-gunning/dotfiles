import Quickshell
import QtQuick

PanelWindow {
  anchors { top: true; left: true; right: true }

  required property bool showPanel

  visible: showPanel
  color: "black"
  focusable: false
  implicitHeight: 30
  // Hyprland adds a 20px outer gap. Leave 5px below the bar.
  exclusionMode: ExclusionMode.Normal
  exclusiveZone: implicitHeight - 15
}
