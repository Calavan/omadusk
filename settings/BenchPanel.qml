import QtQuick
import Quickshell
import Quickshell.Wayland

// Two empty pixels in a corner, with a whole lock screen in them that a picture is
// taken of. Above everything, as nothing is drawn of what a window covers.
PanelWindow {
  id: panel
  property var bench: null
  visible: true
  implicitWidth: 2
  implicitHeight: 2
  color: "transparent"
  mask: Region {}   // clicks go through it
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.namespace: "omadusk-look"
  anchors { top: true; left: true }
  Loader {
    active: panel.bench !== null
    sourceComponent: Scene {
      id: drawn
      app: panel.bench
      share: 1
      x: 2   // out of sight
      width: app.screenWidth
      height: app.screenHeight
      values: app.scene.values
      picture: app.scene.picture
      paper: app.scene.picture
      onCompleteChanged: if (complete) rest.start()
      Component.onCompleted: if (complete) rest.start()
      Timer { id: rest; interval: 900; onTriggered: drawn.grabToImage(function(result) { panel.bench.answer(result.saveToFile(panel.bench.job.image)) }) }
    }
  }
}
