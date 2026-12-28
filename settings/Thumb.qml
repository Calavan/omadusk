import QtQuick
import qs.Commons as Commons
import "../LookModel.js" as Model
import "../Designs.js" as Designs

// A small lock screen or screensaver. It is drawn once, by the lock's own view,
// and kept as a picture in ~/.cache, also for the next start. Only one that
// looks different now is drawn again, behind the picture there was. Under the
// pointer it comes alive.
Item {
  id: mini
  property var app: null
  property Item card: null
  property Flickable scroller: null     // scrolls it into view
  property bool shown: true         // whether its page is
  property bool lively: false
  property bool always: false       // in sight wherever it is
  property var reader: null         // gives the look
  property int beat: 0              // and is asked again when this changes
  anchors.fill: parent

  readonly property bool near: shown && always || shown && !!card && !!scroller && card.visible && card.width > 0 && card.y < scroller.contentY + scroller.height + 200 && card.y + card.height > scroller.contentY - 200
  property var values: null
  property string picture: ""       // the wallpaper, and the light copy of it
  property string paper: ""
  // Everything that can be seen of it, as one short text.
  property string key: ""
  readonly property bool made: key !== "" && app.shots[key] === true
  property string file: ""
  property bool drawing: false
  property bool awake: false
  property bool stuck: false        // it could not be kept, so it stays as it is drawn

  property bool waiting: false      // for the light copy
  onNearChanged: look()
  onBeatChanged: look()
  Connections { target: mini.app; function onShotStampChanged() { mini.look() } function onLightChanged() { if (mini.waiting) mini.look() } }
  Component.onCompleted: look()
  Component.onDestruction: if (app) app.shotDone(mini)

  function look() {
    if (!near || !reader || !app.shotStamp) return
    var next = Model.fill(reader()), plain = Designs.compose(next).scene === "wallpaper"
    picture = plain ? next.picture || app.wallpaper : ""
    waiting = picture !== "" && !app.light[picture]
    if (waiting) { app.wantLight(picture); return }
    // What does not show in a still picture does not make another one of it.
    var seen = Object.assign({}, next)
    ;["motion", "pace", "play", "course", "after", "wake", "typing", "unlock", "screenOff", "video"].forEach(function(k) { delete seen[k] })
    delete seen.picture
    var sheet = picture ? app.light[picture] : "", name = Qt.md5(JSON.stringify([app.shotStamp, seen, sheet.split("/").pop()]))
    if (name === key) return
    values = next
    paper = sheet
    stuck = false
    key = name
    if (app.shots[key] !== true) app.wantShot(mini)
  }
  // Asked of the list itself: right after a change `made` may still be about the last one.
  function show() { if (app.shots[key] === true) file = app.shotFolder + "/" + key + ".png" }
  onMadeChanged: show()
  onKeyChanged: show()

  Image {
    id: kept
    anchors.fill: parent
    z: 1
    source: mini.file ? Commons.Util.fileUrl(mini.file) : ""
    asynchronous: true
    retainWhileLoading: true
    smooth: true
    mipmap: true
    onStatusChanged: if (status === Image.Error && mini.file) { var gone = mini.key; mini.file = ""; mini.app.dropShot(gone); mini.app.wantShot(mini) }
  }

  // A pointer on its way elsewhere wakes nothing.
  Timer { running: mini.lively && mini.near; interval: 250; onTriggered: mini.awake = true }
  onLivelyChanged: if (!lively) awake = false

  Loader {
    id: scene
    anchors.fill: parent
    active: (mini.drawing || mini.awake || mini.stuck) && mini.values !== null
    asynchronous: true
    readonly property bool complete: !!item && item.complete
    z: complete && mini.awake ? 2 : 0
    onCompleteChanged: if (complete && mini.drawing) rest.restart()
    sourceComponent: Scene { app: mini.app; values: mini.values; picture: mini.picture; paper: mini.paper; awake: mini.awake }
  }

  // ---- Keeping it ----

  // Settings.qml has a few drawn at a time.
  function begin() { drawing = true; patience.restart(); if (scene.complete) rest.restart() }
  function end() { drawing = false; rest.stop(); patience.stop(); app.shotDone(mini) }
  onDrawingChanged: if (!drawing) rest.stop()
  Timer { id: rest; interval: 120; onTriggered: mini.keep() }   // its letters and effects come a little later
  Timer { id: patience; interval: 5000; onTriggered: { mini.stuck = !mini.made; mini.end() } }
  function keep() {
    var name = key, app = mini.app
    var taken = scene.item && scene.item.grabToImage(function(result) {
      if (!mini.drawing) return
      if (name === mini.key && !mini.made && result.saveToFile(app.shotFolder + "/" + name + ".png")) app.shotMade(name)
      mini.end()
      if (name !== mini.key && !mini.made) app.wantShot(mini)
    }, Qt.size(480, Math.round(480 * app.screenHeight / app.screenWidth)))
    if (!taken) end()
  }
}
