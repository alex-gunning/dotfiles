pragma ComponentBehavior: Bound
import QtQuick
import qs
import QtQuick.Controls.Basic
import Quickshell.Services.Pipewire
import qs.bar

StatusIcon {
  id: root
  readonly property PwNode sink: Pipewire.defaultAudioSink
  readonly property PwNodeAudio audio: sink?.audio ?? null
  readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
  readonly property bool muted: audio?.muted ?? false

  heading: audio ? `Sound · ${percent}%${muted ? " · Muted" : ""}` : "Sound"
  details: sink ? outputName(sink) : "No audio output available"

  PwObjectTracker { objects: root.sink ? [root.sink] : [] }

  function outputName(node: PwNode): string {
    return node.description || node.nickname || node.name
  }

  function toggleMute() {
    if (audio) audio.muted = !muted
  }

  TapHandler {
    acceptedButtons: Qt.MiddleButton
    onTapped: root.toggleMute()
  }

  WheelHandler {
    enabled: !!root.audio
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
      root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + event.angleDelta.y / 120 * 0.05))
    }
  }

  menu: DeviceMenu {
    id: controls
    title: root.heading
    message: root.details
    actionText: root.muted ? "Unmute" : "Mute"
    actionEnabled: !!root.audio
    onAction: root.toggleMute()

    list.header: Slider {
      width: controls.width
      enabled: !!root.audio
      Accessible.name: "Output volume"
      palette.highlight: Colors.accent
      palette.mid: Colors.outline
      palette.button: Colors.foreground
      value: root.audio?.volume ?? 0
      onMoved: if (root.audio) root.audio.volume = value
    }
    list.model: Pipewire.nodes.values.filter(node => node.audio && node.isSink && !node.isStream)
    list.delegate: MenuAction {
      required property PwNode modelData
      width: controls.width
      text: root.outputName(modelData)
      highlightedRow: modelData === root.sink
      onClicked: Pipewire.preferredDefaultAudioSink = modelData
    }
  }

  Canvas {
    readonly property color iconTint: Colors.icon
    onIconTintChanged: requestPaint()
    anchors.centerIn: parent
    width: 20
    height: 18
    opacity: root.audio ? 1 : 0.4
    readonly property int waves: !root.audio || root.muted ? -1
      : root.percent === 0 ? 0 : root.percent <= 50 ? 1 : 2
    onWavesChanged: requestPaint()

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.fillStyle = ctx.strokeStyle = iconTint
      ctx.lineWidth = 1.8
      ctx.lineCap = "round"
      ctx.beginPath()
      ctx.moveTo(1, 6)
      ctx.lineTo(5, 6)
      ctx.lineTo(10, 2)
      ctx.lineTo(10, 16)
      ctx.lineTo(5, 12)
      ctx.lineTo(1, 12)
      ctx.closePath()
      ctx.fill()
      if (waves < 0) {
        ctx.beginPath()
        ctx.moveTo(13, 6.5)
        ctx.lineTo(18, 11.5)
        ctx.moveTo(18, 6.5)
        ctx.lineTo(13, 11.5)
        ctx.stroke()
      }
      for (let i = 1; i <= waves; i++) {
        ctx.beginPath()
        ctx.arc(10, 9, i * 4, -0.85, 0.85)
        ctx.stroke()
      }
    }
  }
}
