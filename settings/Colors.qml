import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../LookModel.js" as Model
import "../Backdrop.js" as Backdrop

// The theme's colors as dots to press, and a place for any other.
Column {
  id: root
  property var app: null
  property string title: ""
  // One of the names, a color like #e5b84b, or empty for the design's own.
  property string current: ""
  property bool brief: false      // without the place for any other
  property string prefix: "color-"
  property var names: ["", "ink", "accent"].concat(Model.HUES, ["white", "black"])
  property var source: app.lockLook   // whose theme: a look with a picture of its own has another
  signal picked(string value)
  readonly property var tones: source.tones
  function shade(name) {
    if (Model.HUES.indexOf(name) !== -1) return source.hues[name] || tones.accent
    return ({ ink: tones.lock.text, foreground: tones.foreground, accent: tones.accent, urgent: tones.urgent, warning: tones.warning, white: "#ffffff", black: "#000000" })[name] || (name.charAt(0) === "#" ? name : "transparent")
  }
  // Some themes use one color for several things, or two that look alike: one dot
  // is enough. A color in use that has none otherwise gets its own.
  readonly property var shown: {
    var kept = [], seen = []
    names.concat(current && current.charAt(0) !== "#" && names.indexOf(current) === -1 ? [current] : []).forEach(function(n) {
      if (!n) { kept.push(n); return }
      var c = Qt.color(shade(n)), v = Backdrop.lab([c.r, c.g, c.b])
      if (n !== current && seen.some(function(w) { return Math.sqrt(Math.pow(v[0] - w[0], 2) + Math.pow(v[1] - w[1], 2) + Math.pow(v[2] - w[2], 2)) < 0.03 })) return
      kept.push(n); seen.push(v)
    })
    return kept
  }
  width: parent ? parent.width : 0
  spacing: Style.space(6)
  Text {
    textFormat: Text.PlainText
    text: root.title
    color: Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }
  Flow {
    width: parent.width
    spacing: Style.space(6)
    Repeater {
      model: root.shown
      Rectangle {
        id: dot
        required property string modelData
        readonly property bool chosen: root.current === modelData
        objectName: root.prefix + (modelData || "auto")
        width: Style.space(27); height: width; radius: width / 2
        color: root.shade(modelData)
        border.width: chosen || activeFocus ? 3 : 1
        border.color: chosen || activeFocus ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.4)
        activeFocusOnTab: true
        Keys.onReturnPressed: root.picked(modelData)
        Keys.onSpacePressed: root.picked(modelData)
        Rectangle { visible: dot.chosen; anchors.fill: parent; anchors.margins: 3; radius: width / 2; color: "transparent"; border.width: 2; border.color: Commons.Color.background }
        Text { visible: dot.modelData === ""; anchors.centerIn: parent; text: "A"; textFormat: Text.PlainText; color: Commons.Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption }
        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked(dot.modelData) }
        Rectangle {
          visible: over.containsMouse
          z: 9
          anchors.bottom: parent.top; anchors.bottomMargin: 4; anchors.horizontalCenter: parent.horizontalCenter
          width: tip.implicitWidth + 12; height: tip.implicitHeight + 6
          color: Commons.Color.background; border.width: 1; border.color: Util.alpha(Commons.Color.foreground, 0.4)
          Text { id: tip; anchors.centerIn: parent; textFormat: Text.PlainText; text: root.app.words.t(dot.modelData.charAt(0) === "#" ? "color.own" : "color." + (dot.modelData || "auto")); color: Commons.Color.foreground; font.family: Style.font.family; font.pixelSize: Style.font.caption }
        }
      }
    }
  }
  TextField {
    visible: !root.brief
    width: parent.width
    placeholderText: root.app.words.t("accent.custom")
    text: root.current.charAt(0) === "#" && root.names.indexOf(root.current) === -1 ? root.current : ""
    onTextEdited: if (/^#[0-9a-fA-F]{6}$/.test(text.trim())) root.picked(text.trim())
  }
}
