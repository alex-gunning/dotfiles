import QtQuick
import qs
import Quickshell.Bluetooth
import qs.bar

StatusIcon {
  id: root
  implicitWidth: 16
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property var connectedDevices: Bluetooth.devices.values.filter(d => d.connected)
  heading: "Bluetooth"
  menu: BluetoothMenu {}
  details: {
    if (connectedDevices.length) {
      return connectedDevices.map(d => d.name + (d.batteryAvailable
        ? "  ·  " + Math.round(d.battery * 100) + "%" : "")).join("\n")
    }
    if (!adapter) return "No adapter"
    return adapter.enabled ? "On · No devices connected" : "Off"
  }

  Canvas {
    readonly property color iconTint: Colors.icon
    onIconTintChanged: requestPaint()
    anchors.centerIn: parent
    width: 16
    height: 20
    opacity: root.connectedDevices.length ? 1 : root.adapter?.enabled ? 0.65 : 0.32
    onPaint: {
      const ctx = getContext("2d")
      ctx.reset()
      ctx.strokeStyle = iconTint
      ctx.lineWidth = 1.8
      ctx.lineCap = ctx.lineJoin = "round"
      ctx.beginPath()
      ctx.moveTo(3, 5)
      ctx.lineTo(13, 14)
      ctx.lineTo(8, 18)
      ctx.lineTo(8, 2)
      ctx.lineTo(13, 6)
      ctx.lineTo(3, 15)
      ctx.stroke()
    }
  }
}
