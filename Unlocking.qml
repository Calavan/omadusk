import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// What is left of the lock for a moment after it has opened. It starts as the
// wallpaper the lock showed, then clears to the desktop.
Item {
  id: root

  property var values: null
  // Where the picture was when the lock opened, and its colors.
  property var look: null
  readonly property var tones: look && look.tones ? look.tones : Commons.Color
  readonly property var pose: look && look.pose ? look.pose : ({ zoom: 1, x: 0, y: 0 })
  property string backgroundPath: ""
  readonly property bool lightning: !!values && values.unlock === "lightning"
  readonly property bool picture: backgroundPath !== "" && !Util.isVideoPath(backgroundPath)
  property real progress: 0
  signal finished()

  function play() { progress = 0; run.restart() }
  function reset() { run.stop(); progress = 0 }

  NumberAnimation {
    id: run
    target: root
    property: "progress"
    from: 0; to: 1
    duration: Style.duration(root.lightning ? 900 : 450)
    onFinished: root.finished()
  }

  Item {
    anchors.fill: parent
    // Lightning clears the picture early, behind the flash.
    opacity: 1 - Math.min(1, root.progress * (root.lightning ? 3 : 1))
    Rectangle { anchors.fill: parent; color: root.tones.background }
    BackgroundMedia {
      id: still
      anchors.fill: parent
      path: root.picture ? root.backgroundPath : ""
      cached: true
      constrainDecode: true
      decodeSize: Qt.size(width, height)
    }
    MultiEffect {
      anchors.fill: still
      source: still
      visible: root.picture
      autoPaddingEnabled: false
      blurEnabled: root.values && root.values.blur > 0
      blur: root.values ? root.values.blur / 100 * (1 - root.progress) : 0
      blurMax: 128
      scale: root.pose.zoom
      transform: Translate { x: root.width * (root.pose.zoom - 1) / 2 * root.pose.x; y: root.height * (root.pose.zoom - 1) / 2 * root.pose.y }
    }
    Rectangle {
      anchors.fill: parent
      color: root.tones.background
      opacity: root.values ? root.values.dim / 100 : 0
    }
  }

  ShaderEffect {
    readonly property int kind: 10
    readonly property real time: root.progress
    readonly property real aspect: width / Math.max(1, height)
    // The bolt's shape comes from the alpha here, which is not drawn.
    property color ink: Qt.rgba(1, 1, 1, 0.5)
    readonly property color accent: root.tones.accent
    anchors.fill: parent
    visible: root.lightning && root.progress > 0 && root.progress < 1
    fragmentShader: root.lightning ? Qt.resolvedUrl("shaders/effects.frag.qsb") : ""
    Component.onCompleted: ink = Qt.rgba(1, 1, 1, 0.1 + 0.9 * Math.random())
  }
}
