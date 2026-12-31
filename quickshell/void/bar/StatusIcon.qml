import QtQuick
import qs
import Quickshell
import Quickshell.Wayland

Item {
  id: root
  required property string heading
  required property string details
  property Component accessory
  property Component menu
  property bool menuOpen: false
  onVisibleChanged: if (!visible) menuOpen = false
  readonly property bool hovered: hover.hovered
  implicitWidth: 20
  implicitHeight: 30

  HoverHandler { id: hover; margin: 3 }

  TapHandler {
    enabled: !!root.menu
    onTapped: root.menuOpen = !root.menuOpen
  }

  // Cover both displays only while a menu is open. Consume the dismissal
  // click so it cannot also activate the application underneath.
  Variants {
    model: root.menuOpen ? Quickshell.screens : []

    PanelWindow {
      id: overlay
      required property ShellScreen modelData
      readonly property bool hostsMenu: modelData === root.QsWindow.window?.screen
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: hostsMenu ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
      WlrLayershell.namespace: "void-device-menu"
      color: "transparent"

      Shortcut {
        sequence: "Escape"
        enabled: overlay.hostsMenu
        onActivated: root.menuOpen = false
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: mouse => {
          if (!card.visible || !card.contains(card.mapFromItem(this, mouse.x, mouse.y)))
            root.menuOpen = false
        }
      }

      Rectangle {
        id: card
        visible: overlay.hostsMenu
        x: Math.max(8, Math.min(parent.width - width - 8,
                               root.mapToItem(null, root.width / 2, 0).x - width / 2))
        y: root.height + 4
        width: 320
        height: body.implicitHeight + 28
        radius: 12
        color: Colors.surface
        border.color: Colors.outline

        Loader {
          id: body
          width: parent.width - 28
          anchors.centerIn: parent
          active: overlay.hostsMenu
          sourceComponent: root.menu
          focus: true
        }
      }
    }
  }

  PopupWindow {
    anchor.item: root
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    visible: root.visible && root.hovered && !root.menuOpen
    color: "transparent"
    implicitWidth: 230
    implicitHeight: content.implicitHeight + 28

    Rectangle {
      anchors.fill: parent
      anchors.topMargin: 4
      radius: 12
      color: Colors.surface
      border.color: Colors.outline

      Column {
        id: content
        anchors.centerIn: parent
        width: parent.width - 32
        spacing: 5

        Text {
          width: parent.width
          text: root.heading
          textFormat: Text.PlainText
          color: Colors.foreground
          font.pixelSize: 15
          font.bold: true
          wrapMode: Text.Wrap
        }
        Loader {
          width: parent.width
          sourceComponent: root.accessory
          visible: !!item
        }
        Text {
          width: parent.width
          text: root.details
          textFormat: Text.PlainText
          color: Colors.secondary
          font.pixelSize: 13
          wrapMode: Text.Wrap
        }
      }
    }
  }
}
