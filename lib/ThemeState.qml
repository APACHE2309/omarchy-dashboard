import QtQuick
import Quickshell
import Quickshell.Io
import "Theme.js" as Theme

// Watches the active Omarchy theme files and exposes the parsed palette.
// Switching theme rewrites these files, so the widget recolours live.
Item {
  id: root

  readonly property string themeDir: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme"
  readonly property string monoFamily: "JetBrainsMono Nerd Font"

  property bool followTheme: true
  property string colorsText: ""
  property string shellText: ""
  property string themeName: ""

  readonly property var activePalette: {
    var pal = Theme.buildPalette(colorsText, shellText, followTheme)
    pal.themeName = themeName
    return pal
  }

  FileView {
    id: colorsFile
    path: root.themeDir + "/colors.toml"
    watchChanges: true
    printErrors: false
    onLoaded: root.colorsText = text()
    onFileChanged: reload()
    onLoadFailed: root.colorsText = ""
  }

  FileView {
    id: shellFile
    path: root.themeDir + "/shell.toml"
    watchChanges: true
    printErrors: false
    onLoaded: root.shellText = text()
    onFileChanged: reload()
    onLoadFailed: root.shellText = ""
  }

  FileView {
    id: nameFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onLoaded: root.themeName = text().trim()
    onFileChanged: reload()
    onLoadFailed: root.themeName = ""
  }

  function reread() {
    colorsFile.reload()
    shellFile.reload()
    nameFile.reload()
  }

  Component.onCompleted: reread()
}
