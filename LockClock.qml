import QtQuick
import qs.Commons
import qs.Commons as Commons
import "LookModel.js" as Model

Item {
  id: root
  // The colors: the desktop theme's, or those of the lock's own picture.
  property var tones: Commons.Color

  property date now: new Date()
  property string kind: "digital"
  property bool twentyFour: false
  property real size: 96
  property color color: root.tones.lock.text
  property color accent: root.tones.accent
  property string family: Style.font.family
  property int weight: Font.DemiBold
  // What a variable font is set to; see Designs.js.
  property var axes: ({})

  readonly property int hour: twentyFour ? now.getHours() : (now.getHours() % 12 || 12)
  readonly property string hourText: twentyFour && hour < 10 ? "0" + hour : String(hour)
  readonly property string minuteText: (now.getMinutes() < 10 ? "0" : "") + now.getMinutes()

  // The widest a line of words may get.
  property real limit: 100000
  property int side: Text.AlignHCenter

  readonly property Item drawn: ({ analog: face, stacked: stacked, flip: cards, words: words })[kind] || digitalBox
  implicitWidth: drawn.width
  implicitHeight: drawn.height
  visible: kind !== "off"

  component Digits: Text {
    textFormat: Text.PlainText
    renderTypeQuality: Text.VeryHighRenderTypeQuality
    style: Text.Raised; styleColor: "transparent"
    color: root.color
    font.family: root.family
    font.pixelSize: root.size
    font.weight: root.weight; font.variableAxes: root.axes
    lineHeight: 0.86
  }

  Item {
    id: digitalBox
    visible: root.kind === "digital"
    width: digital.implicitWidth
    // Digits have no descenders, so the font's own line height leaves a gap.
    height: Math.round(root.size * 1.02)
    Digits {
      id: digital
      anchors.verticalCenter: parent.verticalCenter
      lineHeight: 1
      text: root.hourText + ":" + root.minuteText
    }
  }

  Column {
    id: stacked
    visible: root.kind === "stacked"
    Digits { text: root.hourText.length < 2 ? "0" + root.hourText : root.hourText; height: Math.round(root.size * 0.98); verticalAlignment: Text.AlignVCenter }
    Digits { text: root.minuteText; color: root.accent; height: Math.round(root.size * 0.98); verticalAlignment: Text.AlignVCenter }
  }

  Row {
    id: cards
    visible: root.kind === "flip"
    spacing: Math.round(root.size * 0.07)
    // A place for each digit, kept as the time changes so that it can turn.
    readonly property string digits: (root.hourText.length < 2 ? "0" : "") + root.hourText + root.minuteText
    component Digit: FlipCard { tones: root.tones; weight: root.weight; axes: root.axes; size: root.size; color: root.color; family: root.family }
    Digit { value: cards.digits.charAt(0) }
    Digit { value: cards.digits.charAt(1) }
    Item { width: Math.round(root.size * 0.12); height: 1 }
    Digit { value: cards.digits.charAt(2) }
    Digit { value: cards.digits.charAt(3) }
  }

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  Column {
    id: words
    visible: root.kind === "words"
    readonly property var time: Model.spoken(root.now.getHours(), root.now.getMinutes())
    readonly property real wanted: root.size * 0.5
    readonly property real fit: Math.min(1, root.limit / Math.max(1, measure.advanceWidth))
    TextMetrics { id: measure; text: first.text.length > second.text.length ? first.text : second.text; font.family: root.family; font.weight: root.weight; font.variableAxes: root.axes; font.pixelSize: Math.max(1, words.wanted) }
    component Words: Digits { lineHeight: 1; height: Math.round(font.pixelSize * 1.02); verticalAlignment: Text.AlignVCenter; width: words.width; horizontalAlignment: root.side; font.pixelSize: Math.max(1, Math.floor(words.wanted * words.fit)) }
    width: Math.ceil(measure.advanceWidth * fit) + 2
    Words { id: first; text: strings.t("words." + words.time.part) }
    Words { id: second; color: root.accent; text: strings.t(words.time.part ? "words.hour" : "words.oclock").arg(strings.t("hour." + words.time.hour)) }
  }

  Item {
    id: face
    visible: root.kind === "analog"
    width: root.size * 1.7
    height: width

    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: Util.alpha(root.tones.background, 0.35)
      border.color: Util.alpha(root.color, 0.5)
      border.width: Math.max(1, Math.round(root.size * 0.018))
    }
    Repeater {
      model: 12
      Item {
        required property int index
        anchors.fill: parent
        rotation: index * 30
        Rectangle {
          anchors.horizontalCenter: parent.horizontalCenter
          y: parent.height * 0.06
          width: Math.max(2, root.size * 0.025)
          height: parent.height * (parent.index % 3 === 0 ? 0.085 : 0.045)
          radius: width / 2
          color: Util.alpha(root.color, parent.index % 3 === 0 ? 0.95 : 0.5)
        }
      }
    }
    component Hand: Item {
      id: hand
      property real length: 0.3
      property real thickness: 0.05
      property color tint: root.color
      anchors.fill: parent
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - height + width / 2
        width: Math.max(3, root.size * hand.thickness)
        height: parent.height * hand.length
        radius: width / 2
        color: hand.tint
      }
    }
    Hand { length: 0.26; thickness: 0.07; rotation: (root.now.getHours() % 12) * 30 + root.now.getMinutes() / 2 }
    Hand { length: 0.38; thickness: 0.045; tint: root.accent; rotation: root.now.getMinutes() * 6 }
    Rectangle {
      anchors.centerIn: parent
      width: root.size * 0.12
      height: width
      radius: width / 2
      color: root.accent
    }
  }
}
