import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One logo per AI CLI agent that is working or waiting for permission.
// State comes from ~/.local/state/agent-status/index.json, written by the
// `agent-status` script that agent hooks call (codex, claude, gemini,
// devin, opencode, ...).
BarWidget {
  id: root
  moduleName: "abullah.agent-status"

  // Entries older than this are treated as stale (agent crashed or hooks
  // stopped firing) and hidden.
  // Hooks refresh this while an agent is active; hide abandoned records promptly.
  readonly property int staleAfterSec: 10 * 60

  property var agents: []

  Component.onCompleted: stateFile.reload()

  function refresh() {
    if (!stateFile.text()) { agents = []; return }
    try {
      const data = JSON.parse(stateFile.text())
      const now = Date.now() / 1000
      agents = (data.agents || []).filter(function(a) {
        if (!a || !/^[A-Za-z0-9_-]{1,32}$/.test(String(a.agent || ""))) return false
        if (a.status !== "working" && a.status !== "waiting") return false
        var updated = Number(a.updated)
        return Number.isFinite(updated) && updated <= now + 300 && now - updated < staleAfterSec
      }).sort(function(a, b) { return String(a.agent).localeCompare(String(b.agent)) })
    } catch (e) {
      agents = []
    }
  }

  function assetAgent(agent) {
    var aliases = { commandcode: "command-code", gemini: "gemini", agy: "gemini", freebuff: "freebuff" }
    return aliases[agent] || agent
  }

  readonly property int iconSize: Math.round(Style.bar.iconSize * 1.15)
  readonly property int badgeSize: Math.round(iconSize * 0.62)

  implicitWidth: root.vertical ? buttonHeight : grid.implicitWidth
  implicitHeight: root.vertical ? grid.implicitHeight : buttonHeight
  visible: agents.length > 0

  readonly property int buttonHeight: bar ? bar.barSize : Style.bar.sizeHorizontal

  FileView {
    id: stateFile
    path: Quickshell.env("HOME") + "/.local/state/agent-status/index.json"
    watchChanges: true
    printErrors: false
    onLoaded: root.refresh()
    onLoadFailed: root.agents = []
    onFileChanged: reload()
  }

  Timer {
    interval: 30000
    running: root.agents.length > 0
    repeat: true
    onTriggered: root.refresh()
  }

  Grid {
    id: grid
    anchors.centerIn: parent
    columns: root.vertical ? 1 : Math.max(1, root.agents.length)
    spacing: Style.space(2)

    Repeater {
      model: root.agents

      delegate: Item {
        id: cell
        required property var modelData
        readonly property string agent: modelData.agent || ""
        readonly property bool waiting: modelData.status === "waiting"
        readonly property int pending: Math.max(0, Math.min(99, Number(modelData.pending) || 0))

        width: root.iconSize
        height: root.iconSize

        // Pick the surface-appropriate mark, then fall back to the other variant.
        property var candidates: [
          Qt.resolvedUrl("assets/" + root.assetAgent(agent) + (root.lightSurface ? "-light.svg" : ".svg")),
          Qt.resolvedUrl("assets/" + root.assetAgent(agent) + (root.lightSurface ? ".svg" : "-light.svg"))
        ]
        property int candidateIndex: 0

        Image {
          id: logo
          anchors.centerIn: parent
          width: root.iconSize
          height: root.iconSize
          source: cell.candidates[cell.candidateIndex]
          sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
          fillMode: Image.PreserveAspectFit
          asynchronous: true
          smooth: true
          mipmap: true
          opacity: cell.waiting ? 1.0 : 0.75
          onStatusChanged: {
            if (status === Image.Error && cell.candidateIndex < cell.candidates.length - 1)
              cell.candidateIndex++
          }
        }

        Text {
          anchors.centerIn: parent
          visible: logo.status === Image.Error || logo.status === Image.Null
          textFormat: Text.PlainText
          text: cell.agent.charAt(0).toUpperCase()
          color: Commons.Color.bar.text
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }

        // Permission-request count, macOS-notification-badge style.
        Rectangle {
          visible: cell.waiting && cell.pending > 0
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.rightMargin: -root.badgeSize * 0.28
          anchors.topMargin: -root.badgeSize * 0.28
          width: root.badgeSize
          height: root.badgeSize
          radius: width / 2
          color: Commons.Color.accent
          border.width: Math.max(1, Style.space(1))
          border.color: Commons.Color.bar.background

          Text {
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: cell.pending > 9 ? "9+" : String(cell.pending)
            color: "#FFFFFF"
            font.family: Style.font.family
            font.pixelSize: Math.round(root.badgeSize * 0.72)
            font.bold: true
          }
        }
      }
    }
  }

  readonly property bool lightSurface: Util.luminance(bar ? bar.background : Commons.Color.background) >= 0.5
}
