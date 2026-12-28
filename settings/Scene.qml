import QtQuick
import qs.Commons as Commons
import ".." as Lock

// A look drawn by the lock's own view, at a fixed moment, as small as this is.
// For the galleries, and for the pictures that looks.py makes.
Item {
  id: scene
  property var app: null            // Settings.qml or Bench.qml
  property var values: null         // the look, complete
  property string picture: ""       // the wallpaper, and the copy of it that is drawn
  property string paper: ""
  property bool awake: false
  property real share: 0.5          // of the screen's size, to draw it at
  readonly property bool complete: view.drawn && (picture === "" || !!looks.map)
  Lock.LockView {
    id: view
    width: Math.round(scene.app.screenWidth * scene.share)
    height: Math.round(scene.app.screenHeight * scene.share)
    transformOrigin: Item.TopLeft
    scale: scene.width / width
    // Drawn at twice the size it is shown at or more, then averaged down:
    // shrunk directly, thin digits break up into steps.
    layer.enabled: scene.share < 1
    layer.smooth: true
    layer.mipmap: true
    layer.textureSize: Qt.size(Math.min(width, 960), Math.round(Math.min(width, 960) * height / Math.max(1, width)))
    inputEnabled: false
    displayAwake: scene.awake
    look: looks
    backgroundPath: scene.paper
  }
  QtObject {
    id: looks
    readonly property var values: scene.values
    readonly property string picture: scene.paper
    readonly property var map: scene.app.maps[scene.picture] || null
    readonly property bool settling: false
    Component.onCompleted: scene.app.wantMap(scene.picture)
    readonly property var tones: values.tones ? scene.app.lockLook.palette(values.tones) : Commons.Color
    readonly property var hues: values.tones ? scene.app.lockLook.huesOf(values.tones) : scene.app.lockLook.themeHues
    // Always the same moment, or none of these pictures could be kept.
    readonly property var now: scene.app.sampleNow
    readonly property var quote: values.quotes === "off" ? null : scene.app.firstQuote
    readonly property var weather: ({ temperature: 64, unit: "F", condition: "clear", glyph: "󰖙" })
    readonly property var track: null
    readonly property bool app: true
    readonly property string movie: ""
    readonly property bool clipMissing: false
  }
}
