import QtQuick
import Quickshell
import Quickshell.Io

// One kernel snapshot supplies all battery fields, without a polling subprocess.
Scope {
  id: root
  property string device: "BAT0"
  property var dataFields: ({})
  readonly property int percent: Number(dataFields.CAPACITY ?? -1)
  readonly property string status: dataFields.STATUS ?? "Unavailable"
  readonly property bool charging: status === "Charging"
  readonly property real watts: Number(dataFields.POWER_NOW ?? 0) / 1e6
  readonly property real stored: Number(dataFields.ENERGY_NOW ?? 0) / 1e6
  readonly property real capacity: Number(dataFields.ENERGY_FULL ?? 0) / 1e6

  FileView {
    id: snapshot
    path: "/sys/class/power_supply/" + root.device + "/uevent"
    printErrors: false
    onLoadFailed: root.dataFields = ({})
    onLoaded: {
      const fields = {}
      for (const line of text().split("\n")) {
        const parts = line.split("=")
        if (parts.length === 2) fields[parts[0].slice(13)] = parts[1]
      }
      root.dataFields = fields
    }
  }

  Process {
    id: events
    command: ["stdbuf", "-oL", "acpi_listen"]
    running: true
    stdout: SplitParser {
      onRead: line => {
        if (line.startsWith("ac_adapter ")) {
          snapshot.reload()
          settled.restart()
        } else if (line.startsWith("battery ")) {
          snapshot.reload()
        }
      }
    }
    onExited: reconnect.restart()
  }

  // The battery controller can update its status after the adapter event.
  Timer {
    id: settled
    interval: 1000
    onTriggered: snapshot.reload()
  }

  Timer {
    id: reconnect
    interval: 5000
    onTriggered: events.running = true
  }

  Timer {
    running: true
    repeat: true
    interval: 30000
    onTriggered: snapshot.reload()
  }
}
