import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The screensaver: the lock's own view of a look, without its password field.
Item {
  id: root

  property var look: null
  property string backgroundPath: ""
  property string posterPath: ""
  // Tests run the clock faster.
  property real rate: 1
  property real time: 0

  readonly property var values: look.values
  readonly property var options: look.saverOptions
  // A tour changes its picture behind a curtain.
  readonly property var album: options.album
  readonly property bool touring: album.length > 1
  readonly property real brightness: options.brightness / 100

  // Each time another picture first; in the settings window the one that was pressed.
  readonly property int begin: look.app ? 0 : Math.floor(Date.now() / 60000)
  readonly property int stop: touring ? Math.floor(time / options.each) : 0
  readonly property int slide: touring ? (begin + stop) % album.length : 0
  Binding { target: root.look; property: "slide"; value: root.slide }

  // One effect after another, with a short dark moment between them.
  readonly property var effects: options.vary > 0 ? options.effects : []
  readonly property int effectSeconds: Math.max(1, options.vary * 60)
  readonly property int first: Math.floor(Date.now() / 60000)
  readonly property int effectTurn: Math.floor(time / effectSeconds)
  readonly property string turn: effects.length ? effects[(first + effectTurn) % effects.length] : ""
  readonly property string effect: turn || values.effect
  Binding { target: root.look; property: "turn"; value: root.turn }
  readonly property real effectFade: {
    if (effects.length < 2) return 1
    var within = time - effectTurn * effectSeconds
    return Math.max(0, Math.min(1, within / 1.5, (effectSeconds - within) / 1.5 - 0.2))
  }

  // Lit for ten minutes at most, whatever the times and choices are, and black
  // after that: one picture for hours can burn into an OLED screen. The lock
  // has its own limit, see OPTIONS.screenOff in LookModel.js.
  readonly property int most: 600
  property bool over: false
  Timer { id: limit; onTriggered: root.over = true }
  Component.onCompleted: if (!look.app) { limit.interval = Math.max(1, (most - time) * 1000 / rate); limit.start() }

  FrameAnimation { running: !root.over; onTriggered: root.time += Math.min(0.25, frameTime) * root.rate }

  Rectangle { anchors.fill: parent; color: "black" }

  Item {
    id: scene
    clip: true
    anchors.fill: parent
    // The curtain rises when there is something to see, and falls between two pictures.
    readonly property bool open: !root.over && view.drawn && !root.look.settling && !(root.touring && root.time - root.stop * root.options.each > root.options.each - 1.5 * root.rate)
    property real curtain: open ? 1 : 0
    Behavior on curtain { NumberAnimation { duration: 1400; easing.type: Easing.InOutSine } }
    readonly property real light: curtain * root.brightness * root.effectFade

    LockView {
      id: view
      anchors.fill: parent
      displayAwake: root.visible && !root.over
      inputEnabled: false
      enabled: false
      look: root.look
      preview: root.look.app
      backgroundPath: root.backgroundPath
      videoPosterPath: root.posterPath
    }

    Rectangle { anchors.fill: parent; color: "black"; opacity: 1 - scene.light }
  }
}
