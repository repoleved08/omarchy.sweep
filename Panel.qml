import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model

Panel {
  id: root
  moduleName: "norman.sweep"
  ipcTarget: "norman.sweep"
  manageIpc: false

  property var anchorItem: null
  property var hostWidget: null
  readonly property var barIdentity: hostWidget || root

  readonly property var sweep: hostWidget
  readonly property var orphanList: sweep ? sweep.orphans : []
  readonly property real pkgCacheBytes: sweep ? sweep.pkgCacheBytes : 0
  readonly property real aurCacheBytes: sweep ? sweep.aurCacheBytes : 0
  readonly property bool isScanning: sweep ? sweep.scanning : false
  readonly property date lastScanned: sweep ? sweep.lastScanned : new Date(0)
  readonly property real totalBytes: sweep ? sweep.totalBytes : 0
  readonly property string totalLabel: Model.formatBytes(totalBytes)

  readonly property string statusLine: {
    if (isScanning) return "scanning…"
    if (lastScanned.getTime() > 0)
      return "reclaimable · updated " + Qt.formatDateTime(lastScanned, "HH:mm")
    return "not scanned yet"
  }

  property string armedKey: ""

  readonly property color contentForeground: bar ? bar.foreground : Color.foreground
  readonly property string contentFontFamily: bar ? bar.fontFamily : Style.font.family

  Timer {
    id: armTimer
    interval: 4000
    onTriggered: root.armedKey = ""
  }

  function arm(key) {
    root.armedKey = key
    armTimer.restart()
  }

  function disarm() {
    root.armedKey = ""
    armTimer.stop()
  }

  function removeOrphan(name) {
    if (root.sweep) root.sweep.removeOrphans([name])
  }

  function removeAllOrphans() {
    var names = []
    for (var i = 0; i < orphanList.length; i++) names.push(orphanList[i].name)
    if (root.sweep) root.sweep.removeOrphans(names)
  }

  function prunePkgCache() {
    if (root.sweep) root.sweep.prunePkgCache()
  }

  function purgeUninstalled() {
    if (root.sweep) root.sweep.purgeUninstalled()
  }

  function clearAurCache() {
    if (root.sweep) root.sweep.clearAurCache()
  }

  component ConfirmButton: Rectangle {
    id: confirmButton

    property string confirmKey: ""
    property string label: ""
    property var action: null

    readonly property bool isArmed: root.armedKey === confirmKey

    width: confirmLabel.implicitWidth + Style.space(18)
    height: Style.space(24)
    radius: Style.cornerRadius
    color: isArmed
      ? Qt.rgba(Color.urgent.r, Color.urgent.g, Color.urgent.b, 0.16)
      : (buttonMouse.containsMouse
         ? Style.hoverFillFor(root.contentForeground, Color.accent)
         : "transparent")
    border.width: Style.spacing.hairline
    border.color: isArmed ? Color.urgent : Style.normalBorderFor(root.contentForeground, Color.accent)

    Behavior on color {
      ColorAnimation { duration: 140 }
    }

    Text {
      id: confirmLabel
      anchors.centerIn: parent
      text: isArmed ? "SURE?" : label
      color: isArmed ? Color.urgent : root.contentForeground
      font.family: root.contentFontFamily
      font.pixelSize: Style.font.caption
      font.bold: isArmed
    }

    MouseArea {
      id: buttonMouse
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: {
        if (!isArmed) {
          root.arm(confirmKey)
          return
        }
        root.disarm()
        if (action) action()
      }
    }
  }

  component SectionHeader: Item {
    id: sectionHeader

    property string title: ""
    default property alias content: actionSlot.data

    width: parent ? parent.width : 0
    height: Style.space(24)

    Text {
      anchors.left: parent.left
      anchors.verticalCenter: parent.verticalCenter
      text: title
      color: Qt.darker(root.contentForeground, 1.5)
      font.family: root.contentFontFamily
      font.pixelSize: Style.font.caption
      font.letterSpacing: 1
      font.bold: true
    }

    Item {
      id: actionSlot
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      width: childrenRect.width
      height: childrenRect.height
    }
  }

  function open() {
    if (root.hostWidget && root.hostWidget.refresh) root.hostWidget.refresh()
    root.controller.show()
    Qt.callLater(function() {
      if (root.opened) setCenterHoverRevealSuppressed(true)
    })
  }

  function close() {
    setCenterHoverRevealSuppressed(false)
    root.disarm()
    root.controller.hide()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open()
  }

  function switchPanel(direction) {
    if (root.bar && typeof root.bar.switchPanelFrom === "function")
      return root.bar.switchPanelFrom(root.barIdentity, direction)
    return false
  }

  function setCenterHoverRevealSuppressed(value) {
    if (root.bar && "centerHoverRevealSuppressed" in root.bar)
      root.bar.centerHoverRevealSuppressed = value
  }

  function refresh() {
  }

  KeyboardPanel {
    id: panel
    anchorItem: root.anchorItem
    owner: root.barIdentity
    bar: root.bar
    open: root.opened
    centerOnBar: true
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(520))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight)

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Flickable {
        id: sweepScroll
        anchors.fill: parent
        contentWidth: contentColumn.width
        contentHeight: contentColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height || contentWidth > width

        Column {
          id: contentColumn
          width: Math.max(sweepScroll.width, Style.space(480))
          spacing: Style.space(12)

          Item {
            width: parent.width
            height: heroRow.height

            Row {
              id: heroRow
              anchors.left: parent.left
              anchors.verticalCenter: parent.verticalCenter
              spacing: Style.space(14)

              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "\uF185"
                color: root.contentForeground
                font.family: root.contentFontFamily
                font.pixelSize: 42
              }

              Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Text {
                  text: root.totalLabel
                  color: root.contentForeground
                  font.family: root.contentFontFamily
                  font.pixelSize: 36
                  font.bold: true
                }

                Text {
                  text: root.statusLine
                  color: Qt.darker(root.contentForeground, 1.5)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.caption
                }
              }
            }
          }

          Text {
            visible: root.orphanList.length === 0 && !root.isScanning
                      && root.pkgCacheBytes <= 0 && root.aurCacheBytes <= 0
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Nothing to sweep"
            color: Qt.darker(root.contentForeground, 1.9)
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.bodySmall
          }

          Column {
            visible: root.orphanList.length > 0
            width: parent.width
            spacing: Style.space(4)

            SectionHeader {
              title: "ORPHANED PACKAGES · " + root.orphanList.length
              ConfirmButton {
                confirmKey: "orphansAll"
                label: "Remove all"
                action: root.removeAllOrphans
              }
            }

            Repeater {
              model: root.orphanList

              Item {
                id: orphanRow
                required property var modelData

                width: parent.width
                height: Style.space(24)

                Text {
                  anchors.left: parent.left
                  anchors.verticalCenter: parent.verticalCenter
                  width: parent.width - Style.space(170)
                  elide: Text.ElideRight
                  text: orphanRow.modelData.name
                  color: root.contentForeground
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.bodySmall
                }

                Text {
                  anchors.left: parent.left
                  anchors.leftMargin: Style.space(150)
                  anchors.verticalCenter: parent.verticalCenter
                  text: orphanRow.modelData.repo.toUpperCase()
                  color: Qt.darker(root.contentForeground, 1.9)
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.caption
                }

                Text {
                  anchors.right: orphanTrash.left
                  anchors.rightMargin: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  width: Style.space(80)
                  horizontalAlignment: Text.AlignRight
                  text: Model.formatBytes(orphanRow.modelData.sizeBytes)
                  color: root.contentForeground
                  font.family: root.contentFontFamily
                  font.pixelSize: Style.font.bodySmall
                }

                PanelActionButton {
                  id: orphanTrash
                  anchors.right: parent.right
                  anchors.rightMargin: -Style.space(8)
                  anchors.verticalCenter: parent.verticalCenter
                  iconText: "\uF1F8"
                  tooltipText: "Remove " + orphanRow.modelData.name
                  foreground: root.contentForeground
                  fontFamily: root.contentFontFamily
                  onClicked: root.removeOrphan(orphanRow.modelData.name)
                }
              }
            }
          }

          Column {
            visible: root.pkgCacheBytes > 0
            width: parent.width
            spacing: Style.space(4)

            SectionHeader {
              title: "PACMAN CACHE · " + Model.formatBytes(root.pkgCacheBytes)
              Row {
                spacing: Style.space(8)

                ConfirmButton {
                  confirmKey: "pkgKeep"
                  label: "Keep 2 versions"
                  action: root.prunePkgCache
                }

                ConfirmButton {
                  confirmKey: "pkgUninstalled"
                  label: "Drop uninstalled"
                  action: root.purgeUninstalled
                }
              }
            }

            Text {
              width: parent.width
              text: "paccache keeps the newest versions of installed packages; uninstalled packages keep none."
              wrapMode: Text.WordWrap
              color: Qt.darker(root.contentForeground, 1.9)
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Column {
            visible: root.aurCacheBytes > 0
            width: parent.width
            spacing: Style.space(4)

            SectionHeader {
              title: "AUR BUILD CACHE · " + Model.formatBytes(root.aurCacheBytes)
              ConfirmButton {
                confirmKey: "aurClear"
                label: "Clear"
                action: root.clearAurCache
              }
            }

            Text {
              width: parent.width
              text: "Build clones under ~/.cache/yay; clearing them never touches installed packages."
              wrapMode: Text.WordWrap
              color: Qt.darker(root.contentForeground, 1.9)
              font.family: root.contentFontFamily
              font.pixelSize: Style.font.caption
            }
          }

          Rectangle {
            width: parent.width
            height: Style.spacing.hairline
            color: root.contentForeground
            opacity: 0.1
          }

          Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Privileged cleanups ask through polkit · nothing deletes automatically"
            color: Qt.darker(root.contentForeground, 1.9)
            font.family: root.contentFontFamily
            font.pixelSize: Style.font.caption
          }
        }
      }
    }
  }
}
