import QtQuick
import qs.Commons
import qs.Ui
import "../LookModel.js" as Model

// How the picture moves: the same choices on both pages. Only what applies to
// the picture there is, each with a line on what it will do.
Column {
  id: root
  property var app: null
  property var from: null       // the look it is about
  property string clip: ""      // what animation its picture has; see Settings.qml
  property bool touring: false
  property var each: null       // how long a tour stays, if it is one
  property string prefix: ""
  property bool locks: false    // someone types over it
  readonly property var words: app.words
  readonly property var values: from.values
  signal picked(string key, var value)
  signal eachPicked(int value)
  signal again()
  width: parent ? parent.width : 0
  spacing: Style.space(16)
  function answers(kind, list) { return list.map(function(v) { return { value: v, label: words.t(kind + "." + v) } }) }

  Pick {
    visible: root.touring
    name: root.prefix + "each"
    title: root.words.t("saver.option.each")
    answers: Model.SAVER.each.values.map(function(v) { return { value: v, label: root.words.t("saver.each." + v) } })
    current: root.each
    onPicked: function(value) { root.eachPicked(value) }
  }
  Pick {
    name: root.prefix + "motion"
    title: root.words.t("option.motion")
    answers: root.answers("motion", (root.clip !== "" || root.values.motion === "clip" ? ["clip"] : []).concat(["pan", "zoom", "still"]))
    current: root.values.motion
    hint: root.app.motionOff ? root.words.t("motion.off")
      : root.values.motion !== "clip" ? root.words.t("motion.hint." + root.values.motion)
      : root.clip === "" ? root.words.t("clip.none") : root.clip === "intros" ? "" : root.words.t("motion.hint.clip." + root.clip)
    onPicked: function(value) { root.picked("motion", value) }
  }
  Column {
    visible: root.values.motion === "clip" && root.clip !== ""
    width: parent.width
    spacing: root.spacing
    Pick {
      visible: root.clip === "intros"
      name: root.prefix + "course"
      title: root.words.t("option.course")
      answers: root.answers("course", Model.OPTIONS.course.values)
      current: root.values.course
      hint: root.words.t(root.values.course === "down" && root.from.movie && !root.from.ending ? "course.hint.empty" : "course.hint." + root.values.course)
      onPicked: function(value) { root.picked("course", value) }
    }
    Column {
      visible: root.locks && root.clip === "intros" && root.values.course === "down"
      width: parent.width
      spacing: Style.space(6)
      Switch {
        objectName: root.prefix + "wake"
        width: parent.width
        label: root.words.t("option.wake")
        checked: root.values.wake
        onClicked: root.picked("wake", !checked)
      }
      Hint { text: root.words.t("wake.hint") }
    }
    Pick {
      name: root.prefix + "play"
      title: root.words.t(root.clip === "intros" ? "option.play" : "option.play.speed")
      answers: root.answers(root.clip === "intros" ? "play" : "play.speed", Model.OPTIONS.play.values)
      current: root.values.play
      hint: root.from.clipBusy ? root.words.t("clip.busy") : ""
      onPicked: function(value) { root.picked("play", value) }
    }
    Pick {
      visible: root.clip === "intros"
      name: root.prefix + "after"
      title: root.words.t("option.after")
      answers: root.answers("after", Model.OPTIONS.after.values)
      current: root.values.after
      onPicked: function(value) { root.picked("after", value) }
    }
  }
  Pick {
    visible: root.values.motion === "pan" || root.values.motion === "zoom" || root.values.motion === "clip" && (root.clip === "intros" || root.clip === "") && root.values.after !== "still"
    name: root.prefix + "pace"
    title: root.words.t(root.values.motion === "clip" ? "option.pace.after" : "option.pace")
    answers: root.answers("pace", ["slow", "normal", "fast"])
    current: root.values.pace
    onPicked: function(value) { root.picked("pace", value) }
  }
  Button { objectName: root.prefix + "again"; visible: root.values.motion === "clip" && root.clip === "intros"; text: root.words.t("clip.again"); iconText: "󰐊"; bordered: true; focusable: true; onClicked: root.again() }
}
