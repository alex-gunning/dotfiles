import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

Scope {
  id: root
  readonly property var device: Networking.devices.values.find(d => d instanceof WifiDevice)
  readonly property bool joining: connection.running
  property string result: ""
  signal joined()

  function join(network, password) {
    if (joining || !device?.name) return
    result = ""
    connection.payload = JSON.stringify({ssid: network.ssid, mode: network.mode,
                                         profile: network.profile, password: password})
    connection.command = ["python3", Quickshell.shellPath("wifi/network.py"), device.name, "join"]
    connection.running = true
  }

  // Keep the connection attempt alive if the popup is dismissed.
  Process {
    id: connection
    property string payload: ""
    stdinEnabled: true
    onStarted: {
      write(payload + "\n")
      payload = ""
    }
    stdout: StdioCollector {
      onStreamFinished: {
        const response = JSON.parse(text || "{}")
        root.result = response.error ?? response.message ?? "Connection failed"
        root.refresh()
        if (response.message) root.joined()
      }
    }
  }

  property string link: ""
  readonly property bool connected: link.startsWith("Connected to ")
  readonly property string ssid: link.match(/^\s*SSID: (.*)$/m)?.[1] ?? ""
  readonly property string signalDbm: link.match(/signal:\s*(-?\d+) dBm/)?.[1] ?? ""
  readonly property string status: {
    if (!device) return "No adapter"
    if (connected) return ssid || "Connected"
    if (!Networking.wifiEnabled || !Networking.wifiHardwareEnabled) return "Off"
    return link.includes("Not connected") ? "Disconnected" : "Unavailable"
  }

  // wpa_supplicant can own the link even when NetworkManager reports disconnected.
  function refresh() {
    if (!device?.name || probe.running) return
    probe.command = ["iw", "dev", device.name, "link"]
    probe.running = true
  }
  onDeviceChanged: {
    link = ""
    refresh()
  }

  Process {
    id: probe
    stdout: StdioCollector {
      onStreamFinished: root.link = text
    }
  }
  Timer {
    running: !!root.device
    interval: 5000
    repeat: true
    onTriggered: root.refresh()
  }
}
