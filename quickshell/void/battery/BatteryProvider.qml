import Quickshell
import Quickshell.Services.UPower

Scope {
  readonly property UPowerDevice battery: UPower.displayDevice
  readonly property bool available: battery.ready && battery.isPresent
  readonly property int percent: available ? Math.round(battery.percentage * 100) : -1
  readonly property bool charging: available && battery.state === UPowerDeviceState.Charging
  readonly property bool discharging: available && battery.state === UPowerDeviceState.Discharging
  readonly property string status: {
    if (!available) return "Unavailable"
    switch (battery.state) {
      case UPowerDeviceState.FullyCharged: return "Full"
      case UPowerDeviceState.PendingCharge:
      case UPowerDeviceState.PendingDischarge: return "Idle"
      default: return UPowerDeviceState.toString(battery.state)
    }
  }

  readonly property real stored: battery.energy
  readonly property real capacity: battery.energyCapacity
  readonly property real timeToEmpty: available ? battery.timeToEmpty : 0
  readonly property real timeToFull: charging ? battery.timeToFull : 0
}
