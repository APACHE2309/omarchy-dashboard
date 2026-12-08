import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Ui
import "lib"
import "components"

Item {
  id: root

  property var bar: null
  property var settings: ({})
  property var anchorItem: null
  property var hostWidget: null

  readonly property bool opened: panelWindow.visible
  readonly property bool popoutSwitchClosing: false

  function open() { panelWindow.visible = true }
  function close() {
    dashboard.menuOpen = false
    dashboard.settingsOpen = false
    dashboard.locationOpen = false
    panelWindow.visible = false
  }
  function toggle() { panelWindow.visible ? close() : open() }
  function closeForPopoutSwitch() { close() }

  Config { id: cfg }
  ThemeState { id: themeState; followTheme: cfg.followTheme }
  TimeState { id: clockState; backendDir: cfg.backendDir }
  SystemState { id: sysState; backendDir: cfg.backendDir }

  PanelWindow {
    id: panelWindow
    visible: false
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "omarchy-dashboard-panel"
    WlrLayershell.keyboardFocus: dashboard.wantsKeyboard ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true

    // Click outside the card closes the panel.
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: root.close()
    }

    Item {
      id: cardHost
      width: cfg.panelWidth
      height: cfg.panelHeight
      // Default: top-right, leaving room for the bar. The card is draggable.
      x: Math.max(12, parent.width - width - 12)
      y: 44

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: function(mouse) { mouse.accepted = true }
      }

      Dashboard {
        id: dashboard
        anchors.fill: parent
        config: cfg
        theme: themeState
        timeState: clockState
        systemState: sysState
        onMoveRequested: function(dx, dy) {
          cardHost.x = Math.max(8, Math.min(panelWindow.width - cardHost.width - 8, cardHost.x + dx))
          cardHost.y = Math.max(8, Math.min(panelWindow.height - cardHost.height - 8, cardHost.y + dy))
        }
        onMoveFinished: { }
        onHideRequested: root.close()
      }
    }

    // Escape closes the panel.
    Shortcut {
      sequence: "Escape"
      enabled: panelWindow.visible
      onActivated: root.close()
    }
  }

  Connections {
    target: cfg
    function onLocationTimezoneChanged() { clockState.reload() }
  }
}
