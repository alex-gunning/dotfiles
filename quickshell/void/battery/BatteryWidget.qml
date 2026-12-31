pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.bar

StatusIcon {
  implicitWidth: indicator.implicitWidth
  heading: power.available ? `Battery · ${power.percent}%` : "Battery"
  details: {
    const lines = [power.status]
    if (power.charging) lines.push(`Time to full: ${duration(power.timeToFull)}`)
    else if (power.discharging) lines.push(`Time to empty: ${duration(power.timeToEmpty)}`)
    if (power.available && power.capacity > 0)
      lines.push(`${power.stored.toFixed(1)} / ${power.capacity.toFixed(1)} Wh`)
    return lines.join("\n")
  }
  accessory: BatteryMeter {
    tint: Colors.foreground
    percent: power.percent
  }

  function duration(seconds: real): string {
    if (seconds <= 0) return "—"
    const minutes = Math.ceil(seconds / 60)
    if (minutes < 60) return `${minutes} min`
    return `${Math.floor(minutes / 60)} h ${minutes % 60} min`
  }

  BatteryProvider { id: power }

  Row {
    id: indicator
    anchors.centerIn: parent
    height: 18
    spacing: 3

    Text {
      anchors.verticalCenter: parent.verticalCenter
      visible: power.charging
      text: "ϟ"
      font.bold: true
      font.pixelSize: 16
      color: Colors.icon
    }
    BatteryMeter {
      anchors.verticalCenter: parent.verticalCenter
      percent: power.percent
    }
  }
}
