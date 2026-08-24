import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui
import "Model.js" as Model

BarWidget {
  id: root
  moduleName: "norman.sweep"

  property bool scanning: false
  property var orphans: []
  property real pkgCacheBytes: 0
  property real aurCacheBytes: 0
  property date lastScanned: new Date(0)

  readonly property real totalBytes: Model.totalBytes(orphans, pkgCacheBytes, aurCacheBytes)
  readonly property string totalLabel: Model.formatBytes(totalBytes)
  readonly property string breakdown: Model.breakdownLabel(orphans, pkgCacheBytes, aurCacheBytes)

  readonly property string scanScript: [
    "echo \"==ORPHANS==\"",
    "orphans=$(pacman -Qtdq 2>/dev/null)",
    "if [ -n \"$orphans\" ]; then",
    "  printf '%s\\n' \"$orphans\" | expac -Q '%n|%r|%m' -",
    "fi",
    "echo \"==PKGCACHE==\"",
    "du -sb /var/cache/pacman/pkg 2>/dev/null | cut -f1",
    "echo \"==AURCACHE==\"",
    "du -sb \"$HOME/.cache/yay\" 2>/dev/null | cut -f1"
  ].join("\n")

  function refresh() {
    if (scanProcess.running) return
    scanning = true
    scanProcess.command = ["/bin/bash", "-c", scanScript]
    scanProcess.running = true
    if (panelLoader.item && panelLoader.item.refresh) panelLoader.item.refresh()
  }

  function applyScan() {
    scanning = false
    var summary = Model.sweepSummary(scanCollector.text)
    orphans = summary.orphans
    pkgCacheBytes = summary.pkgCacheBytes
    aurCacheBytes = summary.aurCacheBytes
    lastScanned = new Date()
  }

  function runClean(process, command) {
    if (process.running || command.length === 0) return
    process.command = command
    process.running = true
  }

  function removeOrphans(names) {
    runClean(orphanCleanProcess, Model.removeCommand(names || []))
  }

  function prunePkgCache() {
    runClean(pkgCacheCleanProcess, ["pkexec", "paccache", "-rk2"])
  }

  function purgeUninstalled() {
    runClean(uninstalledCleanProcess, ["pkexec", "paccache", "-ruk0"])
  }

  function clearAurCache() {
    var home = Quickshell.env("HOME")
    if (home === "") return
    runClean(aurCacheCleanProcess, ["rm", "-rf", home + "/.cache/yay"])
  }

  readonly property bool opened: panelLoader.item ? panelLoader.item.opened === true : false

  function open() {
    if (panelLoader.item) panelLoader.item.open()
  }

  function close() {
    if (panelLoader.item) panelLoader.item.close()
  }

  function togglePanel() {
    if (panelLoader.item) panelLoader.item.toggle()
  }

  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing === true : false

  function closeForPopoutSwitch() {
    if (panelLoader.item) panelLoader.item.closeForPopoutSwitch()
  }

  function injectPanel() {
    var target = panelLoader.item
    if (!target) return
    if ("bar" in target) target.bar = root.bar
    if ("settings" in target) target.settings = root.settings
    if ("anchorItem" in target) target.anchorItem = button
    if ("hostWidget" in target) target.hostWidget = root
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  onBarChanged: injectPanel()
  onSettingsChanged: injectPanel()

  Timer {
    interval: 900000
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: root.refresh()
  }

  Process {
    id: scanProcess
    stdout: StdioCollector {
      id: scanCollector
      waitForEnd: true
    }
    onExited: root.applyScan()
  }

  Process {
    id: orphanCleanProcess
    onExited: root.refresh()
  }

  Process {
    id: pkgCacheCleanProcess
    onExited: root.refresh()
  }

  Process {
    id: uninstalledCleanProcess
    onExited: root.refresh()
  }

  Process {
    id: aurCacheCleanProcess
    onExited: root.refresh()
  }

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

  IpcHandler {
    target: "norman.sweep"

    function rescan(): void { root.refresh() }
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical ? "\uF185" : ("\uF185 " + root.totalLabel)
    hasVisualContent: text !== ""
    dimmed: !root.scanning && root.totalBytes <= 0
    tooltipText: root.scanning ? "Sweeping…" : (root.totalBytes > 0 ? root.breakdown : "Nothing to sweep")

    onPressed: function(b) {
      if (b === Qt.LeftButton) root.togglePanel()
    }
  }

  readonly property real openPanelIndicatorWidth: button.labelWidth
  readonly property real openPanelIndicatorHeight: Math.max(Style.space(10), Math.round(Style.bar.iconSlot * 0.55))
}
