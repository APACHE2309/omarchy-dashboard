import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Bar button that opens the dashboard panel. The actual dashboard UI lives in
// Panel.qml and is kept loaded so weather refresh/state survives panel closes.
BarWidget {
  id: root
  moduleName: "com.renatojelencic.dashboard"

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  function open() {
    if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function toggle() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    if (!panelLoader.item) return
    if ("bar" in panelLoader.item) panelLoader.item.bar = root.bar
    if ("settings" in panelLoader.item) panelLoader.item.settings = root.settings
    if ("anchorItem" in panelLoader.item) panelLoader.item.anchorItem = button
    if ("hostWidget" in panelLoader.item) panelLoader.item.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight
  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Loader {
    id: panelLoader
    active: true
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      root.injectPanel()
      Qt.callLater(root.injectPanel)
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: ""
    labelVisible: false
    hasVisualContent: true
    fixedWidth: Math.max(20, Math.round(button.barSize * 0.84))
    tooltipText: "Dashboard"
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.LeftButton) root.toggle()
    }

    Canvas {
      id: icon
      anchors.centerIn: parent
      width: Math.max(14, Math.round(button.barSize * 0.54))
      height: Math.max(14, Math.round(button.barSize * 0.54))
      scale: button.pressScale
      antialiasing: true
      readonly property color strokeColor: button.active && button.useActiveColor ? button.activeColor : button.foreground
      onStrokeColorChanged: requestPaint()
      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.scale(width / 24, height / 24)
        ctx.strokeStyle = strokeColor
        ctx.lineWidth = 1.8
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeRect(3, 3, 18, 18)
        ctx.beginPath(); ctx.moveTo(11, 3); ctx.lineTo(11, 21); ctx.stroke()
        ctx.beginPath(); ctx.moveTo(3, 10); ctx.lineTo(11, 10); ctx.stroke()
        ctx.beginPath(); ctx.arc(16, 9, 1.8, 0, Math.PI * 2); ctx.stroke()
      }
    }
  }
}
