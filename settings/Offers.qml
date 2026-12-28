import QtQuick
import qs.Commons
import qs.Commons as Commons
import ".." as Lock
import "../Designs.js" as Designs

// The choices of one tab, each drawn on the look as it is.
Grid {
  id: offers
  property var app: null
  property string tab: ""
  property var choices: []
  property var given: ({})
  property bool shown: true
  property int beat: 0
  property string prefix: ""
  signal chosen(var look)
  width: parent ? parent.width : 0
  // Fonts have to be seen well to be chosen.
  columns: tab === "font" ? 2 : 3
  spacing: Style.space(8)
  Repeater {
    model: offers.choices.length
    PictureTile {
      id: choice
      required property int index
      readonly property var it: offers.choices[index] || ({ id: "", name: "", on: false, look: {} })
      objectName: offers.prefix + offers.tab + "-" + it.id
      width: Math.floor((offers.width - (offers.columns - 1) * offers.spacing) / offers.columns)
      ratio: offers.app.screenHeight / offers.app.screenWidth
      name: it.name
      selected: it.on
      onChosen: offers.chosen(it.look)
      Thumb {
        visible: offers.tab !== "font"
        app: offers.app; card: visible ? choice : null; always: visible; shown: offers.shown; lively: choice.lively
        // Everything but this is as it was when things last came to rest.
        readonly property var given: offers.given
        onGivenChanged: look()
        reader: function() { return visible ? Object.assign({}, offers.given, choice.it.look) : {} }
      }
      // A font is chosen by its digits, so they fill the tile.
      Text {
        textFormat: Text.PlainText
        id: specimen
        readonly property var cast: Designs.face(choice.it.id)
        visible: offers.tab === "font"
        anchors.centerIn: parent
        renderTypeQuality: Text.VeryHighRenderTypeQuality
        text: sample.hourText + ":" + sample.minuteText
        color: choice.lively || choice.selected ? Commons.Color.accent : Commons.Color.foreground
        font.family: cast.family || Style.font.family
        font.weight: cast.weight || 400
        font.variableAxes: Designs.axes(cast, cast.weight || 400, 200)
        font.pixelSize: Math.round(parent.height * 0.72 * (cast.grow || 1))
      }
      Lock.LockClock { id: sample; visible: false; kind: "off"; now: offers.app.lockLook.now; twentyFour: offers.given.hours === "24" }
    }
  }
}
