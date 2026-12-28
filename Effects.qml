import QtQuick
import qs.Commons
import qs.Commons as Commons

// Moving effects in the theme's colors, drawn behind everything else.
Item {
  id: root
  // The colors: the desktop theme's, or those of the lock's own picture.
  property var tones: Commons.Color

  property string kind: "none"
  property color accent: root.tones.accent
  property bool running: true
  property real speed: 1
  readonly property real unit: Math.max(0.6, height / 1080)

  // Everything but rain and stars is one small program for the graphics card.
  ShaderEffect {
    id: shader
    readonly property int kind: ["", "snow", "fireflies", "embers", "aurora", "fog", "waves", "warp", "bokeh", "storm"].indexOf(root.kind)
    // Not always the same moment, or every lock would open on the same lightning.
    readonly property real start: 60 + Math.floor(Math.random() * 600)
    property real time: start
    readonly property real aspect: width / Math.max(1, height)
    readonly property color ink: root.tones.lock.text
    readonly property color accent: root.accent
    anchors.fill: parent
    visible: kind > 0
    fragmentShader: visible ? Qt.resolvedUrl("shaders/effects.frag.qsb") : ""
    NumberAnimation on time {
      running: shader.visible
      paused: running && !root.running
      from: shader.start; to: shader.start + 3600; duration: 3600000 / root.speed
      loops: Animation.Infinite
    }
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: Style.duration(600) } }
  }

  Repeater {
    model: root.kind === "rain" ? 110 : 0
    Rectangle {
      id: drop
      readonly property real depth: Math.random()
      x: Math.random() * root.width
      y: -height - 4
      width: Math.max(1, (0.8 + depth) * root.unit)
      height: (14 + depth * 26) * root.unit
      radius: width / 2
      color: Util.alpha(root.tones.lock.text, 0.12 + depth * 0.28)
      SequentialAnimation {
        running: true
        paused: !root.running
        PauseAnimation { duration: Math.random() * 1500 }
        NumberAnimation {
          target: drop; property: "y"
          from: -50 * root.unit; to: root.height + 10
          duration: (1500 - drop.depth * 750) / root.speed
          loops: Animation.Infinite
        }
      }
    }
  }

  Repeater {
    model: root.kind === "stars" ? 130 : 0
    Rectangle {
      id: star
      readonly property real depth: Math.random()
      readonly property int beat: (1400 + Math.random() * 2600) / root.speed
      x: Math.random() * root.width
      y: Math.random() * root.height
      width: (1.2 + depth * depth * 3) * root.unit
      height: width
      radius: width / 2
      color: depth > 0.85 ? root.accent : root.tones.lock.text
      opacity: 0.15 + depth * 0.3
      SequentialAnimation on opacity {
        running: true
        paused: !root.running
        loops: Animation.Infinite
        NumberAnimation { to: 0.45 + star.depth * 0.5; duration: star.beat; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.1 + star.depth * 0.15; duration: star.beat; easing.type: Easing.InOutSine }
      }
    }
  }
}
