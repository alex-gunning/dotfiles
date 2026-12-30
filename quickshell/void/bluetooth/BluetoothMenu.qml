pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.bar

DeviceMenu {
  id: root
  readonly property var adapter: Bluetooth.defaultAdapter
  property var scanningAdapter: null
  property string kind: ""
  property string notice: ""
  property string selectedName: ""
  title: "Bluetooth"
  selecting: connection.running
  actionText: selecting ? "Cancel" : !adapter?.enabled ? "Turn on" : scanningAdapter ? "Stop" : "Scan"
  actionEnabled: !!adapter
  prompt: kind === "pin" ? "Device PIN" : kind === "passkey" ? "Numeric passkey" : ""
  numeric: kind === "passkey"
  secret: kind === "pin"
  submitText: kind === "confirm" ? "Confirm" : prompt ? "Submit" : ""
  message: {
    if (!adapter) return "No Bluetooth adapter"
    if (!adapter.enabled) return "Bluetooth is off"
    if (notice) return selectedName + "\n" + notice
    if (scanningAdapter) return "Scanning for devices…"
    return list.count ? "Select a device to connect" : "No devices found"
  }

  function startScan() {
    if (!adapter?.enabled || adapter.discovering) return
    selectedName = notice = ""
    scanningAdapter = adapter
    adapter.discovering = true
    timeout.restart()
  }
  function stopScan() {
    timeout.stop()
    if (scanningAdapter) scanningAdapter.discovering = false
    scanningAdapter = null
  }
  Component.onCompleted: startScan()
  Component.onDestruction: stopScan()
  Connections {
    target: root.adapter
    function onEnabledChanged() {
      if (root.adapter.enabled) root.startScan()
      else root.stopScan()
    }
  }
  Timer { id: timeout; interval: 30000; onTriggered: root.stopScan() }

  onAction: {
    if (selecting) {
      connection.running = false
      kind = notice = selectedName = ""
    } else if (!adapter.enabled) adapter.enabled = true
    else if (scanningAdapter) stopScan()
    else startScan()
  }
  onSubmit: value => {
    connection.write((kind === "confirm" ? "yes" : value) + "\n")
    kind = "busy"
  }

  Process {
    id: connection
    stdinEnabled: true
    stdout: SplitParser {
      onRead: line => {
        const response = JSON.parse(line)
        root.kind = response.kind
        root.notice = response.message
      }
    }
    onExited: code => {
      if (code && root.kind) root.notice = "Connection failed. Check BlueZ and python3-dbus-fast."
    }
  }

  list.model: adapter?.enabled ? adapter.devices : null
  list.delegate: MenuAction {
    required property var modelData
    width: ListView.view.width
    text: modelData.name || modelData.address
    highlightedRow: modelData.connected
    enabled: !modelData.connected && !modelData.blocked
    subtitle: {
      if (modelData.connected) return modelData.batteryAvailable
        ? "Connected · " + Math.round(modelData.battery * 100) + "%" : "Connected"
      if (modelData.blocked) return "Blocked"
      return (modelData.paired ? "Paired" : "Pair") + "  ·  " + modelData.address
    }
    onClicked: {
      root.selectedName = text
      root.notice = "Connecting…"
      root.kind = "busy"
      connection.command = ["python3", Quickshell.shellPath("bluetooth/pair.py"), modelData.dbusPath]
      connection.running = true
      root.stopScan()
    }
  }
}
