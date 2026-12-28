import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "lock" as Lock
import "lock/settings" as Parts
import "lock/LookModel.js" as Model
import "lock/Designs.js" as Designs
import "lock/Picks.js" as Picks
import "lock/Savers.js" as Savers
import "lock/Backdrop.js" as Backdrop

// The part of looks.py that needs the app's own code: what is allowed, what is
// wrong with a look, and a picture of one. Never shows or changes anything.
ShellRoot {
  id: root
  readonly property var job: JSON.parse(Quickshell.env("OMADUSK_LOOKS_JOB"))
  readonly property real screenWidth: job.width || 1920
  readonly property real screenHeight: job.height || 1080
  readonly property var maps: { var out = {}, one = job.map ? Backdrop.parse(job.map) : null; if (one) out[one.path] = one; return out }
  function wantMap(path) {}
  readonly property alias lockLook: look
  readonly property var sampleNow: new Date(2026, 0, 8, 10, 8)
  readonly property var firstQuote: look.quotes.length ? look.quotes[0] : null

  function answer(value) { out.setText(JSON.stringify(value)) }
  FileView { id: out; path: root.job.answer; printErrors: true; onSaved: Qt.quit(); onSaveFailed: Qt.exit(1) }

  function complete(e, saver) {
    var made = Object.assign({ motion: "pan", pace: "slow" }, saver ? Savers.QUIET : {}, Picks.made(e, root.job.fromTheme === true, screenWidth, screenHeight))
    if (e.album.length) { made.picture = e.album[0].picture; made.tones = root.job.entry ? reader.of(root.job.entry, root.job.current) : "" }
    return saver ? Model.saverValues(Model.cleanSaver({ kind: "look", own: made })) : Model.fill(made)
  }
  Component.onCompleted: {
    if (job.what === "options") answer({
      designs: Designs.LIST.filter(function(d) { return !d.old }).map(function(d) { return { id: d.id, name: d.name, scene: d.scene, pieces: Object.keys(Designs.shown(Designs.compose(Model.fill({ design: d.id })))) } }),
      look: Model.OPTIONS, pieces: Model.PARTS, fonts: Designs.CHOICES.map(function(f) { return "@" + f }), moods: Designs.MOODS, hues: Model.HUES })
    else if (job.what === "check") answer(job.entries.map(function(e) { return Picks.mistakes(e) }))
    else begin.start()
  }
  Parts.Tones { id: reader; home: root; base: Qt.resolvedUrl("reader.qml") }
  Lock.Look { id: look; shown: false; app: true }
  // In a file of its own: what makes a window cannot even be loaded without a desktop.
  Timer { id: begin; interval: 300; onTriggered: { scene.values = root.complete(root.job.entry1, root.job.saver === true); scene.picture = Designs.compose(scene.values).scene === "wallpaper" ? scene.values.picture || root.job.wallpaper : ""; panel.active = true } }
  QtObject { id: scene; property var values: null; property string picture: "" }
  Loader { id: panel; active: false; source: "lock/settings/BenchPanel.qml"; onLoaded: item.bench = root }
  readonly property alias scene: scene
}
