import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Ui

Panel {
  id: root
  moduleName: "ficsit.ada"
  ipcTarget: "ficsit.ada"
  manageIpc: false

  readonly property color fg: root.bar ? root.bar.foreground : Color.foreground
  readonly property color urgent: root.bar ? root.bar.urgent : Color.urgent
  readonly property color accent: Color.accent
  readonly property color dim: Qt.darker(fg, 1.45)
  readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

  property bool isSpeaking: false
  property bool isDistracted: false
  property string activeTitle: ""
  property string tooltipText: "FICSIT ADA: Nominal Operations"
  property var dailyStats: null
  property int currentTab: 0

  readonly property bool showLabel: root.setting("showLabel", true)
  readonly property int refreshInterval: Math.max(1, root.setting("refreshIntervalSec", 3))

  readonly property var mediaService: root.bar?.shell?.firstPartyServiceFor("omarchy.media")
  readonly property var activePlayer: mediaService ? mediaService.activePlayer : null

  function evaluateScreen() {
    root.close()
    Quickshell.execDetached(["ada", "look"])
  }

  function playQuote() {
    root.close()
    Quickshell.execDetached(["ada", "quote"])
  }

  function askAda(prompt) {
    if (!prompt || String(prompt).trim() === "") return
    root.close()
    Quickshell.execDetached(["ada", "ask", String(prompt).trim()])
  }

  function startTimer() {
    root.close()
    Quickshell.execDetached(["omarchy-launch-terminal", "ada", "timer", "25"])
  }

  property bool isSyncing: false
  property string syncStatusText: ""

  function syncToPulse() {
    if (!syncProcess.running) {
      root.isSyncing = true
      root.syncStatusText = "Syncing..."
      syncProcess.running = true
    }
  }

  function triggerReview() {
    root.close()
    Quickshell.execDetached(["ada", "review"])
  }

  function fetchStatus() {
    if (!statusProcess.running) statusProcess.running = true
  }

  function fetchStats() {
    if (!statsProcess.running) statsProcess.running = true
  }

  function parseStatus(raw) {
    try {
      var data = JSON.parse(raw)
      root.isSpeaking = !!data.speaking
      root.isDistracted = !!data.distracted
      root.activeTitle = data.active_title || ""
      root.tooltipText = data.tooltip || "FICSIT ADA"
    } catch (e) {}
  }

  function parseStats(raw) {
    try {
      var data = JSON.parse(raw)
      root.dailyStats = data
    } catch (e) {}
  }

  Process {
    id: statusProcess
    command: ["ada", "status-json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parseStatus(text)
    }
  }

  Process {
    id: statsProcess
    command: ["ada", "stats", "--json"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.parseStats(text)
    }
  }

  Process {
    id: syncProcess
    command: ["ada", "sync"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        root.isSyncing = false
        root.syncStatusText = text.trim()
        root.fetchStats()
      }
    }
    onExited: function(exitCode, exitStatus) {
      root.isSyncing = false
      if (exitCode !== 0) {
        root.syncStatusText = "Sync failed"
      }
    }
  }

  Timer {
    interval: root.refreshInterval * 1000
    repeat: true
    running: true
    onTriggered: root.fetchStatus()
  }

  onOpenedChanged: {
    if (opened) {
      root.fetchStatus()
      root.fetchStats()
    }
  }

  Component.onCompleted: {
    root.fetchStatus()
    root.fetchStats()
  }

  IpcHandler {
    target: root.ipcTarget

    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.toggle() }
    function look(): string { root.evaluateScreen(); return "ok" }
    function quote(): string { root.playQuote(); return "ok" }
    function ask(query: string): string { root.askAda(query); return "ok" }
    function refresh(): string { root.fetchStatus(); root.fetchStats(); return "ok" }
    function ledger(): void {
      root.open()
      root.currentTab = 1
      root.fetchStats()
    }
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.showLabel ? "󱚣 ADA" : "󱚣"
    tooltipText: root.tooltipText
    active: root.isSpeaking || root.isDistracted
    activeColor: root.isDistracted ? root.urgent : (root.isSpeaking ? root.accent : root.urgent)
    useActiveColor: true
    onPressed: function(buttonCode) {
      if (buttonCode === Qt.RightButton) {
        root.evaluateScreen()
      } else if (buttonCode === Qt.MiddleButton) {
        root.playQuote()
      } else {
        root.toggle()
      }
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: askField
    contentWidth: panel.fittedContentWidth(Style.space(400))
    contentHeight: panel.fittedContentHeight(contentColumn.implicitHeight, Style.space(680))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      blocked: askField.activeFocus
      onCloseRequested: root.close()

      Flickable {
        id: panelFlick
        anchors.fill: parent
        contentWidth: width
        contentHeight: contentColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        ColumnLayout {
          id: contentColumn
          width: parent.width
          spacing: Style.space(10)

          // Header with status indicator
          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(8)

            Text {
              text: "FICSIT INC. // ADA"
              color: root.fg
              font.bold: true
              font.pixelSize: Style.font.title
              font.family: root.fontFamily
              Layout.fillWidth: true
              Layout.alignment: Qt.AlignVCenter
            }

            Rectangle {
              radius: Style.cornerRadius
              color: root.isSpeaking
                ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.2)
                : (root.isDistracted
                  ? Qt.rgba(root.urgent.r, root.urgent.g, root.urgent.b, 0.2)
                  : Qt.rgba(root.fg.r, root.fg.g, root.fg.b, 0.1))
              border.color: root.isSpeaking ? root.accent : (root.isDistracted ? root.urgent : root.dim)
              border.width: 1
              implicitWidth: statusText.implicitWidth + Style.space(12)
              implicitHeight: statusText.implicitHeight + Style.space(4)
              Layout.alignment: Qt.AlignVCenter

              Text {
                id: statusText
                anchors.centerIn: parent
                text: root.isSpeaking ? "TRANSMITTING" : (root.isDistracted ? "DISTRACTION" : "NOMINAL")
                color: root.isSpeaking ? root.accent : (root.isDistracted ? root.urgent : root.dim)
                font.pixelSize: Style.font.caption
                font.bold: true
                font.family: root.fontFamily
              }
            }
          }

          // Active Target info
          RowLayout {
            visible: root.activeTitle !== ""
            Layout.fillWidth: true
            spacing: Style.space(6)

            Text {
              text: "󰖲"
              color: root.accent
              font.pixelSize: Style.font.caption
              font.family: root.fontFamily
            }

            Text {
              text: root.activeTitle
              color: root.fg
              font.pixelSize: Style.font.caption
              font.bold: true
              font.family: root.fontFamily
              elide: Text.ElideRight
              Layout.fillWidth: true
            }
          }

          // Tab Switcher
          RowLayout {
            Layout.fillWidth: true
            spacing: Style.space(6)

            Button {
              Layout.fillWidth: true
              text: "Operations"
              iconText: "󱚣"
              selected: root.currentTab === 0
              bordered: true
              onClicked: root.currentTab = 0
            }

            Button {
              Layout.fillWidth: true
              text: "Daily Ledger"
              iconText: "󰑐"
              selected: root.currentTab === 1
              bordered: true
              onClicked: {
                root.currentTab = 1
                root.fetchStats()
              }
            }
          }

          PanelSeparator {
            foreground: root.fg
          }

          // TAB 0: OPERATIONS & DIRECTIVES
          ColumnLayout {
            Layout.fillWidth: true
            spacing: Style.space(10)
            visible: root.currentTab === 0

            PanelSectionHeader {
              text: "DIRECT PIONEER DIRECTIVE"
            }

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(6)

              TextField {
                id: askField
                placeholderText: "Ask ADA a directive..."
                Layout.fillWidth: true
                font.family: root.fontFamily
                onAccepted: {
                  root.askAda(askField.text)
                  askField.text = ""
                }
              }

              Button {
                text: "Ask"
                tooltipText: "Broadcast directive to ADA"
                onClicked: {
                  root.askAda(askField.text)
                  askField.text = ""
                }
              }
            }

            PanelSeparator {
              foreground: root.fg
            }

            PanelSectionHeader {
              text: "OPERATIONAL ACTIONS"
            }

            GridLayout {
              columns: 2
              rowSpacing: Style.space(6)
              columnSpacing: Style.space(6)
              Layout.fillWidth: true

              Button {
                Layout.fillWidth: true
                iconText: "󰄀"
                text: "Observe Screen"
                tooltipText: "Screen capture & OCR evaluation (ada look)"
                onClicked: root.evaluateScreen()
              }

              Button {
                Layout.fillWidth: true
                iconText: "󰢚"
                text: "Voice Quote"
                tooltipText: "Play random canonical quote (ada quote)"
                onClicked: root.playQuote()
              }

              Button {
                Layout.fillWidth: true
                iconText: "󱫌"
                text: "Focus Sprint (25m)"
                tooltipText: "Start 25-minute FICSIT focus timer"
                onClicked: root.startTimer()
              }

              Button {
                Layout.fillWidth: true
                iconText: "󰑐"
                text: "Review"
                tooltipText: "Deliver retrospective recap (ada review)"
                onClicked: root.triggerReview()
              }

              // FACTORY BOOMBOX // AUDIO CONTROLS
              BorderSurface {
                id: audioBox
                Layout.fillWidth: true
                Layout.columnSpan: 2
                radius: Style.spacing.labelGap
                color: Style.normalFillFor(root.fg, root.accent)
                borderSpec: Border.controlSpec("normal", root.fg, root.accent)
                implicitHeight: audioCol.implicitHeight + Style.space(16)

                ColumnLayout {
                  id: audioCol
                  anchors.left: parent.left
                  anchors.right: parent.right
                  anchors.top: parent.top
                  anchors.margins: Style.space(8)
                  spacing: Style.space(6)

                  RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.space(8)

                    Text {
                      text: "󰝚"
                      color: root.accent
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.subtitle
                    }

                    ColumnLayout {
                      Layout.fillWidth: true
                      spacing: 0

                      Text {
                        textFormat: Text.PlainText
                        text: (root.activePlayer && root.activePlayer.trackTitle) ? root.activePlayer.trackTitle : "Satisfactory Boombox"
                        color: root.fg
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.bodySmall
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                      }

                      Text {
                        textFormat: Text.PlainText
                        text: (root.activePlayer && root.activePlayer.trackArtist) ? root.activePlayer.trackArtist : "FICSIT Audio Subsystem"
                        color: root.dim
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.caption
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                      }
                    }
                  }

                  // Playback & Seek Controls Row
                  RowLayout {
                    Layout.fillWidth: true
                    spacing: Style.space(4)

                    Button {
                      Layout.fillWidth: true
                      iconText: "󰒮"
                      tooltipText: "Previous Track"
                      enabled: root.activePlayer !== null
                      onClicked: {
                        if (root.mediaService) root.mediaService.runAction("previous", false)
                        else Quickshell.execDetached(["ada", "boombox", "prev"])
                      }
                    }

                    Button {
                      Layout.fillWidth: true
                      iconText: "󰑟"
                      text: "30s"
                      tooltipText: "Rewind 30 Seconds"
                      enabled: root.activePlayer !== null
                      onClicked: {
                        Quickshell.execDetached(["ada", "boombox", "back", "30"])
                      }
                    }

                    Button {
                      Layout.fillWidth: true
                      iconText: (root.activePlayer && root.activePlayer.isPlaying) ? "󰏤" : "󰐊"
                      text: (root.activePlayer && root.activePlayer.isPlaying) ? "Pause" : "Play"
                      tooltipText: "Toggle Play/Pause"
                      onClicked: {
                        if (root.activePlayer) {
                          if (root.mediaService) root.mediaService.runAction("playPause", false)
                          else Quickshell.execDetached(["ada", "boombox", "toggle"])
                        } else {
                          Quickshell.execDetached(["ada", "boombox", "play"])
                        }
                      }
                    }

                    Button {
                      Layout.fillWidth: true
                      iconText: "󰈑"
                      text: "30s"
                      tooltipText: "Fast-forward 30 Seconds"
                      enabled: root.activePlayer !== null
                      onClicked: {
                        Quickshell.execDetached(["ada", "boombox", "fwd", "30"])
                      }
                    }

                    Button {
                      Layout.fillWidth: true
                      iconText: "󰒭"
                      tooltipText: "Next Track"
                      enabled: root.activePlayer !== null
                      onClicked: {
                        if (root.mediaService) root.mediaService.runAction("next", false)
                        else Quickshell.execDetached(["ada", "boombox", "next"])
                      }
                    }
                  }
                }
              }

              Button {
                Layout.fillWidth: true
                Layout.columnSpan: 2
                iconText: "󰑐"
                text: root.isSyncing ? "Syncing to Pulse Monolith..." : "Sync with Pulse Monolith Bot"
                tooltipText: "Sync telemetry to Pulse Monolith Bot (ada sync)"
                enabled: !root.isSyncing
                onClicked: root.syncToPulse()
              }
            }
          }

          // TAB 1: DAILY ACTIVITY LEDGER
          ColumnLayout {
            Layout.fillWidth: true
            spacing: Style.space(10)
            visible: root.currentTab === 1

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(4)

              PanelSectionHeader {
                text: "FICSIT ACTIVITY LEDGER"
                Layout.fillWidth: true
              }

              Button {
                text: root.isSyncing ? "󰑐 Syncing..." : "󰑐 Sync"
                tooltipText: "Sync telemetry to Pulse Monolith Bot (ada sync)"
                fontSize: Style.font.caption
                horizontalPadding: Style.space(6)
                verticalPadding: Style.space(3)
                enabled: !root.isSyncing
                onClicked: root.syncToPulse()
              }

              Button {
                text: "󰑓"
                tooltipText: "Refresh ledger"
                fontSize: Style.font.caption
                horizontalPadding: Style.space(6)
                verticalPadding: Style.space(3)
                onClicked: root.fetchStats()
              }
            }

            // Summary Metrics Row
            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(8)

              ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.space(2)

                Text {
                  text: "Focused Time"
                  color: root.accent
                  font.bold: true
                  font.pixelSize: Style.font.caption
                  font.family: root.fontFamily
                }
                Text {
                  text: (root.dailyStats && root.dailyStats.focused_minutes !== undefined ? (root.dailyStats.focused_minutes + " min") : "0 min")
                  color: root.accent
                  font.bold: true
                  font.pixelSize: Style.font.body
                  font.family: root.fontFamily
                }
                Text {
                  visible: root.dailyStats && root.dailyStats.focus_percentage !== undefined
                  text: (root.dailyStats ? (root.dailyStats.focus_percentage + "% focus") : "")
                  color: root.dim
                  font.pixelSize: Style.font.caption
                  font.family: root.fontFamily
                }
              }

              ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.space(2)

                Text {
                  text: "Total Active"
                  color: root.dim
                  font.pixelSize: Style.font.caption
                  font.family: root.fontFamily
                }
                Text {
                  text: (root.dailyStats ? (root.dailyStats.total_active_minutes + " min") : "0 min")
                  color: root.fg
                  font.bold: true
                  font.pixelSize: Style.font.body
                  font.family: root.fontFamily
                }
              }

              ColumnLayout {
                Layout.fillWidth: true
                spacing: Style.space(2)

                Text {
                  text: "Shift Window"
                  color: root.dim
                  font.pixelSize: Style.font.caption
                  font.family: root.fontFamily
                }
                Text {
                  text: (root.dailyStats && root.dailyStats.first_active_time && root.dailyStats.first_active_time !== "N/A"
                        ? (root.dailyStats.first_active_time + " - " + root.dailyStats.last_active_time)
                        : "Inactive")
                  color: root.fg
                  font.bold: true
                  font.pixelSize: Style.font.body
                  font.family: root.fontFamily
                }
              }
            }

            PanelSeparator {
              foreground: root.fg
            }

            Button {
              Layout.fillWidth: true
              iconText: "󰑐"
              text: root.isSyncing ? "Syncing to Pulse Monolith..." : "Sync with Pulse Monolith Bot"
              tooltipText: "Push current activity ledger to Pulse Monolith Bot (Telegram)"
              enabled: !root.isSyncing
              onClicked: root.syncToPulse()
            }

            Text {
              visible: root.syncStatusText.length > 0
              text: root.syncStatusText
              color: root.accent
              font.pixelSize: Style.font.caption
              font.family: root.fontFamily
              horizontalAlignment: Text.AlignHCenter
              Layout.fillWidth: true
            }

            PanelSeparator {
              foreground: root.fg
            }

            // Categories Breakdown
            ColumnLayout {
              Layout.fillWidth: true
              spacing: Style.space(4)
              visible: root.dailyStats && root.dailyStats.categories && root.dailyStats.categories.length > 0

              Text {
                text: "CATEGORY BREAKDOWN"
                color: root.dim
                font.pixelSize: Style.font.caption
                font.bold: true
                font.family: root.fontFamily
              }

              Repeater {
                model: (root.dailyStats && root.dailyStats.categories) ? root.dailyStats.categories : []

                RowLayout {
                  required property var modelData
                  Layout.fillWidth: true

                  Text {
                    text: (modelData.is_productive ? "󰅩 " : "󰒓 ") + modelData.name
                    color: modelData.is_productive ? root.fg : root.dim
                    font.pixelSize: Style.font.caption
                    font.family: root.fontFamily
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                  }

                  Text {
                    text: modelData.minutes + " min"
                    color: modelData.is_productive ? root.accent : root.fg
                    font.bold: modelData.is_productive
                    font.pixelSize: Style.font.caption
                    font.family: root.fontFamily
                  }
                }
              }
            }

            PanelSeparator {
              foreground: root.fg
              visible: root.dailyStats && root.dailyStats.top_windows && root.dailyStats.top_windows.length > 0
            }

            // Top Tasks & Windows
            ColumnLayout {
              Layout.fillWidth: true
              spacing: Style.space(4)
              visible: root.dailyStats && root.dailyStats.top_windows && root.dailyStats.top_windows.length > 0

              Text {
                text: "TOP TASKS & WINDOWS"
                color: root.dim
                font.pixelSize: Style.font.caption
                font.bold: true
                font.family: root.fontFamily
              }

              Repeater {
                model: (root.dailyStats && root.dailyStats.top_windows) ? root.dailyStats.top_windows.slice(0, 5) : []

                RowLayout {
                  required property var modelData
                  Layout.fillWidth: true

                  Text {
                    text: modelData.title
                    color: root.fg
                    font.pixelSize: Style.font.caption
                    font.family: root.fontFamily
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                  }

                  Text {
                    text: modelData.minutes + " min"
                    color: root.dim
                    font.pixelSize: Style.font.caption
                    font.family: root.fontFamily
                  }
                }
              }
            }
          }
        }
      }
    }
  }
}
