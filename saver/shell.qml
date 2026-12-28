import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import "lock" as Lock

// The screensaver's own small program, apart from the desktop shell and the
// lock. Any key, click or real mouse movement ends it. It never locks.
ShellRoot {
  id: root

  // The desktop's, unless the screensaver has a picture of its own that is there.
  property string backgroundPath: ""
  property string desktopPath: ""
  property string posterPath: ""
  readonly property string draft: Quickshell.env("OMADUSK_SAVER_OPTIONS") || ""
  readonly property real rate: Math.max(1, Number(Quickshell.env("OMADUSK_SAVER_RATE")) || 1)

  Process {
    running: true
    command: ["realpath", Quickshell.env("HOME") + "/.local/state/omarchy/current/background"]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: { root.desktopPath = text.trim(); choosing.restart() } }
  }
  // A moment later, when the saved choices have been read.
  Timer {
    id: choosing
    interval: 60
    onTriggered: {
      own.wanted = chosen.saverOptions.wallpaper
      if (own.wanted) own.running = true
      else root.backgroundPath = root.desktopPath
    }
  }
  Process {
    id: own
    property string wanted: ""
    command: ["test", "-r", wanted]
    onExited: function(code) { root.backgroundPath = code === 0 ? wanted : root.desktopPath }
  }
  Process {
    running: Util.isVideoPath(root.backgroundPath)
    command: ["bash", Quickshell.env("OMARCHY_PATH") + "/shell/plugins/lock/poster.sh", root.backgroundPath]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: root.posterPath = text.trim() }
  }

  Lock.Look {
    id: chosen
    shown: true
    saver: true
    backgroundPath: root.backgroundPath || root.desktopPath
    saverDraft: { try { return root.draft ? JSON.parse(root.draft) : null } catch (e) { return null } }
  }

  Variants {
    model: Quickshell.screens
    PanelWindow {
      id: window
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "black"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omadusk-saver"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

      Lock.Saver {
        id: saver
        anchors.fill: parent
        look: chosen
        backgroundPath: root.backgroundPath
        posterPath: root.posterPath
        rate: root.rate
        time: Number(Quickshell.env("OMADUSK_SAVER_FROM")) || 0
        focus: true
        Keys.onPressed: Qt.quit()
      }
      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.AllButtons
        cursorShape: Qt.BlankCursor
        property point from: Qt.point(-1, -1)
        // Where the pointer already was is not movement, nor is a jogged desk.
        onPositionChanged: function(mouse) {
          if (from.x < 0) from = Qt.point(mouse.x, mouse.y)
          else if (Math.abs(mouse.x - from.x) + Math.abs(mouse.y - from.y) > 12) Qt.quit()
        }
        onPressed: Qt.quit()
        onWheel: Qt.quit()
      }
    }
  }
}
