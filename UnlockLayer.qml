import QtQuick
import Quickshell
import Quickshell.Wayland

// Waits under the lock and plays once the lock is gone. The unlock itself
// never waits for this: clicks and keys go straight through to the desktop,
// and it removes itself even if the animation does not finish.
Item {
  id: root

  property bool locked: false
  property var values: null
  property var look: null
  property string backgroundPath: ""
  property bool up: false
  property bool playing: false

  function stop() { up = false; playing = false }
  onLockedChanged: {
    if (locked) { stop(); settle.restart(); return }
    settle.stop()
    if (!up) return
    playing = true
    limit.restart()
  }
  // Not before the lock covers the desktop, or it would show first.
  Timer { id: settle; interval: 1000; running: root.locked; onTriggered: root.up = root.locked }
  Timer { id: limit; interval: 1400; onTriggered: root.stop() }

  Variants {
    model: root.up ? Quickshell.screens : []
    PanelWindow {
      id: window
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      mask: Region {}
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omadusk-unlock"
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      Unlocking {
        id: view
        anchors.fill: parent
        values: root.values
        look: root.look
        backgroundPath: root.backgroundPath
        onFinished: root.stop()
        Connections {
          target: root
          function onPlayingChanged() { if (root.playing) view.play() }
        }
      }
    }
  }
}
