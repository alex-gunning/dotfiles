pragma ComponentBehavior: Bound
import QtQuick
import qs
import qs.bar

StatusIcon {
  id: root
  heading: "Wi-Fi"
  details: provider.status + (provider.signalDbm ? "  ·  " + provider.signalDbm + " dBm" : "")
  onHoveredChanged: if (hovered) provider.refresh()

  WifiProvider { id: provider }
  menu: WifiMenu { wifi: provider }

  Canvas {
    readonly property color iconTint: Colors.icon
    onIconTintChanged: requestPaint()
    anchors.centerIn: parent
    width: 20
    height: 18
    readonly property int strength: !provider.connected ? 0
      : !provider.signalDbm || Number(provider.signalDbm) >= -60 ? 3
      : Number(provider.signalDbm) >= -75 ? 2 : 1
    onStrengthChanged: requestPaint()

    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.lineWidth = 2.2
      ctx.lineCap = "round"
      ctx.strokeStyle = ctx.fillStyle = iconTint
      for (let i = 1; i <= 3; i++) {
        ctx.globalAlpha = i <= strength ? 1 : 0.32
        ctx.beginPath()
        ctx.arc(10, 15, i * 4, Math.PI * 1.25, Math.PI * 1.75)
        ctx.stroke()
      }
      ctx.globalAlpha = strength ? 1 : 0.45
      ctx.beginPath()
      ctx.arc(10, 15, 1.6, 0, Math.PI * 2)
      ctx.fill()
    }
  }
}
