import QtQuick
import QtQuick.Controls as QQC
import qs.Commons
import qs.Commons as Commons
import "Choices.js" as Choices

// The pictures of a tour, in the order they come. The one being shown is
// marked; press another to go there, or its cross to leave it out.
Column {
  id: strip
  property var app: null
  property var album: []
  property int current: 0
  property string name: ""
  property string every: ""     // how long each stays, in words
  readonly property var words: app.words
  property int over: -1
  signal go(int index)
  signal drop(int index)
  spacing: Style.space(6)
  readonly property var told: album[over === -1 ? current : over] || null

  Item {
    width: parent.width
    height: title.implicitHeight
    Text {
      id: title
      textFormat: Text.PlainText
      text: strip.words.t("tour.title").arg(strip.name).arg(strip.album.length).arg(strip.every)
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
      font.bold: true
    }
    Text {
      textFormat: Text.PlainText
      anchors.left: title.right
      anchors.leftMargin: Style.space(12)
      anchors.right: parent.right
      anchors.baseline: title.baseline
      elide: Text.ElideRight
      horizontalAlignment: Text.AlignRight
      text: strip.told ? strip.words.t("tour.now").arg((strip.over === -1 ? strip.current : strip.over) + 1).arg(Choices.title(strip.told.picture)).arg(Choices.theme(strip.told.picture)) : ""
      color: Commons.Color.foreground
      opacity: 0.75
      font.family: Style.font.family
      font.pixelSize: Style.font.caption
    }
  }
  ListView {
    id: film
    objectName: "tour-film"
    width: parent.width
    height: Style.space(54)
    orientation: ListView.Horizontal
    clip: true
    spacing: Style.space(6)
    boundsBehavior: Flickable.StopAtBounds
    model: strip.album.length
    currentIndex: strip.current
    highlightMoveDuration: 400
    highlightFollowsCurrentItem: true
    // As wide as fits all of them, but never too narrow to know them by.
    readonly property real each: Math.max(Style.space(62), Math.min(height * 1.78, (width - spacing * (count - 1)) / Math.max(1, count)))
    WheelHandler { onWheel: function(event) { film.contentX = Math.max(0, Math.min(film.contentWidth - film.width, film.contentX - event.angleDelta.y)) } }
    delegate: Item {
      id: frame
      required property int index
      readonly property var one: strip.album[index] || ({ picture: "" })
      readonly property bool here: index === strip.current
      objectName: "tour-" + index
      width: film.each
      height: film.height
      activeFocusOnTab: true
      Keys.onReturnPressed: strip.go(index)
      LightPicture {
        app: strip.app
        path: frame.one.picture
        pixels: 240
        opacity: frame.here || pointer.containsMouse ? 1 : 0.6
      }
      Rectangle { anchors.fill: parent; color: "transparent"; border.width: frame.here ? 3 : 1; border.color: frame.here || pointer.containsMouse || frame.activeFocus ? Commons.Color.accent : Util.alpha(Commons.Color.foreground, 0.22) }
      Rectangle {
        x: 4; y: 4
        width: Math.max(height, number.implicitWidth + 8)
        height: number.implicitHeight + 2
        radius: height / 2
        color: Qt.rgba(0, 0, 0, 0.65)
        Text { id: number; textFormat: Text.PlainText; anchors.centerIn: parent; text: frame.index + 1; color: "white"; font.family: Style.font.family; font.pixelSize: Style.font.caption }
      }
      MouseArea { id: pointer; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: strip.go(frame.index); onContainsMouseChanged: strip.over = containsMouse ? frame.index : strip.over === frame.index ? -1 : strip.over }
      Rectangle {
        objectName: "tour-drop-" + frame.index
        visible: strip.album.length > 2 && (pointer.containsMouse || cross.containsMouse)
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 3
        width: Style.space(18)
        height: width
        radius: width / 2
        color: cross.containsMouse ? Commons.Color.urgent : Qt.rgba(0, 0, 0, 0.7)
        Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "✕"; color: "white"; font.pixelSize: Style.font.caption }
        MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: strip.drop(frame.index) }
      }
    }
  }
}
