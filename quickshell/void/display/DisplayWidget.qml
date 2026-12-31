pragma ComponentBehavior: Bound
import QtQuick
import qs
import QtQuick.Controls.Basic
import Quickshell
import Quickshell.Io
import qs.bar

StatusIcon {
  id: root
  property var levels: ({})
  property var colors: null
  property string error: ""
  property var pending: ({})
  readonly property var panels: ["eDP-1", "eDP-2"]

  heading: "Displays"
  details: error || (Object.keys(levels).length
    ? Object.keys(levels).sort().map(name => name + " · " + levels[name] + "% brightness").join("\n")
    : "No panel backlights found")
  Component.onCompleted: refresh()
  onHoveredChanged: if (hovered) refresh()
  onMenuOpenChanged: if (menuOpen) refresh()

  function refresh() {
    if (!worker.running && !delay.running) execute([])
  }

  function execute(args) {
    worker.command = ["python3", Quickshell.shellPath("display/display.py"), ...args]
    worker.running = true
  }

  function adjust(key, values) {
    pending[key] = values
    if (!delay.running) delay.start()
  }

  function setColors(contrast, warmth) {
    colors = [contrast, warmth]
    adjust("colors", colors)
  }

  // Coalesce slider motion while serializing changes to different panels.
  Timer {
    id: delay
    interval: 80
    onTriggered: {
      if (worker.running) return
      const key = Object.keys(root.pending)[0]
      if (!key) return
      const values = root.pending[key]
      delete root.pending[key]
      root.execute([key, ...values.map(String)])
    }
  }

  Process {
    id: worker
    stdout: SplitParser {
      onRead: line => {
        const state = JSON.parse(line)
        if (!Object.keys(root.pending).length) {
          root.levels = state.levels
          root.colors = state.colors
        }
      }
    }
    onExited: code => {
      root.error = code === 0 ? "" : "Could not apply display settings"
      if (Object.keys(root.pending).length) delay.restart()
    }
  }

  component Adjustment: Column {
    id: row
    required property string label
    required property int current
    property int minimum: 0
    property int maximum: 100
    signal changed(int percent)
    width: parent.width
    Item {
      width: parent.width
      height: 17
      Text {
        text: row.label
        font.pixelSize: 13
        color: Colors.foreground
      }
      Text {
        anchors.right: parent.right
        text: Math.round(slider.value) + "%"
        font.pixelSize: 13
        color: Colors.secondary
      }
    }
    Slider {
      id: slider
      width: row.width
      Accessible.name: row.label
      palette.highlight: Colors.accent
      palette.mid: Colors.outline
      palette.button: Colors.foreground
      from: row.minimum
      to: row.maximum
      stepSize: 1
      snapMode: Slider.SnapAlways
      value: row.current
      onMoved: row.changed(Math.round(value))
    }
  }

  menu: Column {
    spacing: 6
    Text {
      text: "Brightness"
      font.pixelSize: 15
      font.bold: true
      color: Colors.foreground
    }
    Repeater {
      model: root.panels
      Adjustment {
        required property string modelData
        visible: root.levels[modelData] !== undefined
        label: modelData
        current: root.levels[modelData] ?? 100
        minimum: 5
        onChanged: percent => root.adjust(modelData, [percent])
      }
    }
    Rectangle { width: parent.width; height: 1; color: Colors.outline }
    Item {
      width: parent.width
      height: 30
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Color · All displays"
        font.pixelSize: 15
        font.bold: true
        color: Colors.foreground
      }
      MenuAction {
        anchors.right: parent.right
        compact: true
        text: "Reset"
        enabled: !!root.colors
        onClicked: root.setColors(100, 0)
      }
    }
    Adjustment {
      visible: !!root.colors
      label: "Contrast"
      minimum: 70
      maximum: 130
      current: root.colors?.[0] ?? 100
      onChanged: percent => root.setColors(percent, root.colors[1])
    }
    Adjustment {
      visible: !!root.colors
      label: "Warmth"
      current: root.colors?.[1] ?? 0
      onChanged: percent => root.setColors(root.colors[0], percent)
    }
    Text {
      width: parent.width
      visible: !!text
      text: root.error || (!root.colors ? "Another screen shader is active." : "")
      wrapMode: Text.Wrap
      color: Colors.secondary
      font.pixelSize: 13
    }
  }

  Canvas {
    readonly property color iconTint: Colors.icon
    onIconTintChanged: requestPaint()
    anchors.centerIn: parent
    width: 20
    height: 18
    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.strokeStyle = ctx.fillStyle = iconTint
      ctx.lineWidth = 1.6
      ctx.lineCap = "round"
      ctx.beginPath()
      ctx.roundedRect(1, 1, 18, 12, 2, 2)
      ctx.moveTo(10, 13)
      ctx.lineTo(10, 16)
      ctx.moveTo(6, 16.5)
      ctx.lineTo(14, 16.5)
      ctx.stroke()
      ctx.beginPath()
      ctx.arc(10, 7, 3.2, 0, Math.PI * 2)
      ctx.stroke()
      ctx.beginPath()
      ctx.arc(10, 7, 3.2, Math.PI / 2, Math.PI * 1.5)
      ctx.fill()
    }
  }
}
