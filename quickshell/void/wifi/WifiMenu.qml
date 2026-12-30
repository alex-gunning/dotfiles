pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar

DeviceMenu {
  id: root
  required property WifiProvider wifi
  property var chosen: null
  property string notice: ""
  readonly property bool protectedNetwork: !!chosen && ["WPA", "WPA2", "WPA3"].includes(chosen.mode)
  readonly property bool unsupported: !!chosen && !chosen.profile && ["Enterprise", "Other"].includes(chosen.mode)
  title: "Wi-Fi"
  selecting: !!chosen || wifi.joining
  actionText: chosen && !wifi.joining ? "Back" : "Scan"
  actionEnabled: !scan.running && !wifi.joining
  prompt: protectedNetwork && !chosen.profile && !wifi.joining ? "Wi-Fi password" : ""
  secret: true
  submitText: unsupported || wifi.joining ? "" : chosen?.profile ? "Use saved network" : "Connect"
  message: {
    if (wifi.joining) return "Connecting…"
    if (chosen) {
      const info = chosen.name + "\n" + description(chosen)
      if (unsupported) return info + "\nSet up this network with your system Wi-Fi tools first."
      if (wifi.result) return info + "\n" + wifi.result
      return chosen.mode === "Open" ? info + "\nThis network is unencrypted." : info
    }
    if (scan.running) return "Scanning for networks…"
    return notice || wifi.result || wifi.status
  }

  function description(n) {
    return [n.active ? "Connected" : n.profile ? "Saved" : "", n.mode,
            (n.frequency / 1000).toFixed(2) + " GHz", n.level + " dBm"].filter(Boolean).join("  ·  ")
  }
  function rescan() {
    if (!wifi.device?.name) {
      notice = "No Wi-Fi adapter"
      return
    }
    notice = ""
    scan.command = ["python3", Quickshell.shellPath("wifi/network.py"), wifi.device.name, "scan"]
    scan.running = true
  }
  Component.onCompleted: if (!wifi.joining) rescan()
  onAction: {
    wifi.result = ""
    if (chosen) chosen = null
    else rescan()
  }
  onSubmit: value => wifi.join(chosen, value)

  Connections {
    target: root.wifi
    function onDeviceChanged() {
      if (!root.wifi.joining && !scan.running) root.rescan()
    }
    function onJoined() {
      root.chosen = null
      root.rescan()
    }
  }
  Process {
    id: scan
    stdout: StdioCollector {
      onStreamFinished: {
        const response = JSON.parse(text || "{}")
        root.list.model = response.networks ?? []
        root.notice = response.error ?? (response.networks?.length ? "" : "No networks found")
      }
    }
  }
  list.delegate: MenuAction {
    required property var modelData
    width: ListView.view.width
    text: modelData.name
    subtitle: root.description(modelData)
    highlightedRow: modelData.active
    enabled: !modelData.active && !scan.running
    onClicked: {
      root.wifi.result = ""
      root.chosen = modelData
    }
  }
}
