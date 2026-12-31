pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
  id: root
  property var palette: ({})
  readonly property color accent: palette.accent
  readonly property color icon: palette.icon
  readonly property color foreground: palette.foreground
  readonly property color secondary: palette.secondary
  readonly property color muted: palette.muted
  readonly property color background: palette.background
  readonly property color surface: palette.surface
  readonly property color control: palette.control
  readonly property color outline: palette.outline
  readonly property color selected: palette.selected
  readonly property color hover: palette.hover
  readonly property color pressed: palette.pressed

  FileView {
    id: file
    path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/theme/colors.json"
    blockLoading: true
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        const next = JSON.parse(text())
        const keys = ["accent", "icon", "inactiveBorder", "shadow", "foreground", "secondary",
                      "muted", "background", "surface", "control", "outline", "selected", "hover", "pressed"]
        for (const key of keys)
          if (!/^#[0-9a-f]{6}$/i.test(next[key])) throw Error("Invalid color for " + key)
        const old = root.palette
        root.palette = next
        if (old.accent && ["accent", "inactiveBorder", "shadow"].some(k => old[k] !== next[k]))
          Quickshell.execDetached(["hyprctl", "reload"])
      } catch (error) {
        console.warn("Keeping previous theme:", error)
      }
    }
  }

  Component.onCompleted: file.text()
}
