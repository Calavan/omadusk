import QtQuick
import qs.Commons
import qs.Commons as Commons

// Ripples or sparks from the password field with each key. It is told how many
// characters there are, never which, and everything about a burst is random.
Item {
  id: root
  // The colors: the desktop theme's, or those of the lock's own picture.
  property var tones: Commons.Color

  property string kind: "none"
  property int passwordLength: 0
  property bool failed: false
  property color accent: root.tones.accent
  property real unit: 1
  property rect field: Qt.rect(0, 0, 0, 0)
  property int next: 0
  property int last: 0

  function burst(strong) {
    if (Style.reduceMotion || kind === "none") return
    var item = pool.itemAt(next)
    next = (next + 1) % pool.count
    if (item) item.start(strong)
  }
  onPasswordLengthChanged: {
    if (passwordLength > last) burst(false)
    last = passwordLength
  }
  onFailedChanged: if (failed) burst(true)

  Repeater {
    id: pool
    model: 7
    Item {
      id: wave
      property real age: 1
      property bool strong: false
      property var seeds: []
      readonly property color tint: strong ? root.tones.lock.textError : root.accent
      visible: age < 1

      function start(hard) {
        strong = hard
        var list = []
        if (root.kind === "sparks") for (var i = 0; i < 18; i++) list.push([Math.random(), Math.random(), Math.random(), Math.random()])
        seeds = list
        run.restart()
      }
      NumberAnimation { id: run; target: wave; property: "age"; from: 0; to: 1; duration: root.kind === "ripples" ? 1300 : 1050 }

      Rectangle {
        readonly property real grow: (1 - Math.pow(1 - wave.age, 2.2)) * (wave.strong ? 340 : 230) * root.unit
        visible: root.kind === "ripples"
        x: root.field.x - grow
        y: root.field.y - grow
        width: root.field.width + 2 * grow
        height: root.field.height + 2 * grow
        radius: Style.cornerRadius + grow
        color: Util.alpha(wave.tint, 0.09 * (1 - wave.age))
        border.width: Math.max(1.5, 7 * root.unit * (1 - wave.age))
        border.color: Util.alpha(wave.tint, 0.8 * Math.pow(1 - wave.age, 1.4))
      }

      Repeater {
        model: root.kind === "sparks" ? 18 : 0
        Rectangle {
          required property int index
          readonly property var seed: wave.seeds[index] || [0, 0, 0, 0]
          // Out from the top or bottom edge, then pulled down.
          readonly property bool up: seed[1] < 0.7
          readonly property real reach: (90 + 260 * seed[2]) * root.unit * (wave.strong ? 1.5 : 1)
          readonly property real eased: 1 - Math.pow(1 - wave.age, 2)
          x: root.field.x + root.field.width * (0.08 + 0.84 * seed[0]) + (seed[0] - 0.5) * 2 * reach * eased + (seed[3] - 0.5) * 50 * root.unit * eased
          y: (up ? root.field.y : root.field.y + root.field.height) + (up ? -1 : 0.5) * reach * eased + 210 * root.unit * wave.age * wave.age
          width: (6 + 7 * seed[3]) * root.unit * (1 - 0.55 * wave.age)
          height: width
          radius: width / 2
          color: seed[3] > 0.6 && !wave.strong ? root.tones.lock.text : wave.tint
          opacity: 1 - wave.age * wave.age
          Rectangle { anchors.centerIn: parent; width: parent.width * 2.6; height: width; radius: width / 2; color: Util.alpha(parent.color, 0.22) }
        }
      }
    }
  }
}
