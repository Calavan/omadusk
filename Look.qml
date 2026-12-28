import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "LookModel.js" as Model
import "Designs.js" as Designs
import "Backdrop.js" as Backdrop

// What the lock should look like right now: the saved options for this theme
// and wallpaper, and the quote, weather and music lines. It reads small local
// files only and is never given the password.
Item {
  id: root

  // Set by the lock.
  property bool shown: false
  property bool locked: false
  property string backgroundPath: ""
  // The settings window previews a look before it is saved, or another theme.
  property var draft: null
  property string draftTheme: ""

  readonly property string configHome: Quickshell.env("HOME") + "/.config/omarchy"
  property string themeName: ""
  readonly property string theme: draftTheme || themeName
  readonly property string wallpaper: Model.wallpaperKey(theme, backgroundPath)
  property var settings: Model.parseSettings("")
  // The screensaver has its own choices, or a draft of them, and none of the lock's.
  property bool saver: false
  property var saverDraft: null
  readonly property var saverOptions: saverDraft || Model.saverOptions(settings, theme, wallpaper)
  readonly property var lockValues: draft ? Model.fill(draft) : Model.resolve(settings, theme, wallpaper)
  // Whose turn it is: the picture of a tour, and the effect of several.
  property int slide: 0
  property string turn: ""
  readonly property var values: saver ? Model.saverValues(saverOptions, slide, turn) : lockValues
  // What the pieces on the screen need: a forecast, a player, each second.
  readonly property var pieces: Designs.shown(Designs.compose(values))
  readonly property bool ticking: !!pieces.clock && !!values.parts.clock && values.parts.clock.seconds === true
  // The lock's own picture, or the desktop's when that is chosen or its file is gone.
  property string gone: ""
  readonly property string picture: values.picture && values.picture !== gone ? values.picture : backgroundPath
  readonly property var tones: values.picture && values.picture === picture && values.tones ? palette(values.tones) : Commons.Color
  // The rest of the theme's palette: red, blue and so on, by name.
  readonly property var hues: values.picture && values.picture === picture && values.tones ? huesOf(values.tones) : themeHues
  property var themeHues: ({})
  function huesOf(text) {
    var c = text.split(" ").slice(12), out = {}
    if (c.length === Model.HUES.length) Model.HUES.forEach(function(name, i) { out[name] = c[i] })
    return out
  }
  FileView {
    id: huesFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme/colors.toml"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { var next = Model.hues(text()); if (JSON.stringify(next) !== JSON.stringify(root.themeHues)) root.themeHues = next }
  }
  onThemeNameChanged: huesFile.reload()
  Connections { target: Commons.Color; function onBackgroundChanged() { huesFile.reload() } function onAccentChanged() { huesFile.reload() } }
  function palette(text) {
    var c = text.split(" ").map(function(v) { return Qt.color(v) })
    return { background: c[0], foreground: c[1], accent: c[2], urgent: c[3], warning: c[4],
      lock: { background: c[5], text: c[6], placeholder: c[7], textError: c[8], borderActive: c[9], borderError: c[10], selection: c[11] } }
  }

  // What the picture looks like, for words that must be readable on it. Read
  // when the picture changes, so it is there before the lock is. A theme's
  // picture can have the name of the last one, so a new theme reads it again.
  property var backdrop: null
  readonly property var map: backdrop && backdrop.path === picture ? backdrop : null
  // The same of the picture an animation ends on, when it goes away from this one:
  // words are then drawn to be readable on both, and never change color halfway.
  property var lastBackdrop: null
  readonly property var lastMap: ending && lastBackdrop && lastBackdrop.path === ending ? lastBackdrop : null
  readonly property string mapWanted: !picture ? "" : picture + "\n" + theme + "\n" + stamp + (ending ? "\n" + ending : "")
  property string stamp: ""
  // Nothing is drawn in a place or color it would leave a moment later.
  readonly property bool settling: !app && mapPatience.running && (!map || !!ending && !lastMap)
  onMapWantedChanged: { mapPatience.restart(); readMap() }
  function readMap() {
    if (!mapWanted || mapProcess.running) return
    mapProcess.job = mapWanted
    mapProcess.command = ["python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("backdrop.py")).replace(/^file:\/\//, "")), picture].concat(ending ? [ending] : [])
    mapProcess.running = true
  }
  Timer { id: mapPatience; interval: 900 }
  Process {
    id: mapProcess
    property string job: ""
    stdout: StdioCollector { id: mapOutput; waitForEnd: true }
    onExited: {
      if (job === root.mapWanted) { var read = mapOutput.text.trim().split("\n").map(Backdrop.parse); root.backdrop = read.find(function(m) { return m && m.path !== root.ending }) || null; root.lastBackdrop = read.find(function(m) { return m && m.path === root.ending }) || null; mapPatience.stop() }
      else Qt.callLater(root.readMap)
    }
  }

  // The background's movement. It waits for the picture in full detail, then
  // leaves the exact framing of the desktop gently, so there is never a jump.
  property real most: 1
  property real time: 0
  property real ease: 0   // from standing still to its pace, in three seconds
  readonly property bool filmed: Util.isVideoPath(picture)   // the wallpaper itself is a video
  readonly property string motion: values.motion !== "clip" ? values.motion : filmed ? "still" : clipMissing || played ? values.after : "still"
  readonly property bool moves: motion !== "still" && !Style.reduceMotion
  readonly property var pose: {
    if (!moves) return { zoom: 1, x: 0, y: 0 }
    var at = Model.pose(motion, time, most)
    return { zoom: 1 + (at.zoom - 1) * away, x: at.x, y: at.y }
  }
  function settled(room) { if (most === 1) most = room }
  function still() { most = 1; time = 0; ease = 0; played = false; there = false; woken = rising = false; away = 1; if (values.video) clipPatience.restart() }
  onMotionChanged: { time = 0; ease = 0 }
  onAsleepChanged: { ease = 0; if (asleep && rising) risen() }
  onPictureChanged: still()
  FrameAnimation {
    running: root.moves && !root.rising && root.shown && root.most > 1 && !root.asleep
    onTriggered: {
      var step = Math.min(0.1, frameTime)
      root.ease = Math.min(1, root.ease + step / 3)
      root.time += step * Model.PACES[root.values.pace] * root.ease * root.ease * (3 - 2 * root.ease)
    }
  }
  property bool asleep: false

  // Set by the settings window, which asks the lock itself what it shows.
  property bool app: false
  // Gives the path of a lighter copy of a picture, for previews.
  property var lighter: null
  signal settingsReady()
  IpcHandler {
    target: "omadusk"
    enabled: !root.app
    function showing(): string { return JSON.stringify({ values: root.values, picture: root.picture, moves: root.moves }) }
  }

  // The lock's own picture, kept ready so that its first frame has it.
  Repeater {
    model: !root.app && !root.saver && root.values.picture ? Quickshell.screens : []
    BackgroundMedia {
      required property var modelData
      visible: false
      path: root.values.picture
      cached: true
      constrainDecode: true
      decodeSize: Qt.size(modelData.width, modelData.height)
      onFailedChanged: if (failed) root.gone = path
    }
  }

  readonly property int idleMs: Model.idleMs(values)
  // The settings window lists the saved values it starts from.
  readonly property var savedOverrides: Model.merge(Model.chain(settings, theme, wallpaper))

  property var ownQuotes: []
  property var builtInQuotes: []
  readonly property var quotes: ownQuotes.length ? ownQuotes : builtInQuotes
  property int lockCount: 0
  readonly property var quote: values.quotes === "off" ? null
    : Model.quoteAt(quotes, Model.dayNumber(clock.date) + (values.quotes === "lock" ? lockCount : 0))

  property var weather: null
  readonly property alias now: clock.date

  readonly property var track: playing.item ? playing.item.track : null

  // The theme's own animation for a still wallpaper, made ready ahead of the lock.
  readonly property string clipWanted: values.video && picture && !Util.isVideoPath(picture)
    ? JSON.stringify([picture, Model.clipOrder(values), theme]) : ""
  property string movie: ""
  // One that winds down ends on another picture than it began with, which then
  // moves on: put `there` behind the animation while it covers everything.
  property string ending: ""
  property bool there: false
  readonly property string standing: ending && there ? ending : picture
  // Wound down, it winds up again when someone types: the theme's own clip takes
  // over at the same moment of the scene, and ends on the picture.
  property string rise: ""
  property bool woken: false
  property bool rising: false
  property real away: 1   // back to how the desktop frames the picture meanwhile
  Behavior on away { enabled: root.rising; NumberAnimation { duration: 3200; easing.type: Easing.InOutSine } }
  function wake(begun) {
    if (woken || saver || !values.video || values.course !== "down" || !values.wake || !rise || played && !there) return
    woken = true
    if (!begun) { played = true; return }   // not on its way yet, so it stays
    rising = true
    away = 0
  }
  function risen() {
    rising = false
    there = false
    played = true
    time = 0
    ease = 0
    away = 1
  }
  // It plays once, and then the picture moves on by itself. One that is not
  // ready when it is wanted is left out: starting it later would be a jump.
  property bool played: false
  readonly property bool playing: values.video && movie !== "" && !played
  readonly property bool repeats: movie.indexOf("-loops-") !== -1
  // Whether to hold the first frame back for it a moment.
  readonly property bool expecting: !app && !!clipWanted && !movie && !clipMissing && !played
  // A smoother one than is being shown waits for the next time.
  property string better: ""
  onPlayedChanged: { time = 0; ease = 0 }
  Timer { id: clipPatience; interval: 1500; onTriggered: if (!root.app && root.shown && !root.movie) root.played = true }
  readonly property bool clipBusy: clipProcess.running
  // Looked for and not found, so the lock moves the picture itself.
  property bool clipMissing: false
  onClipWantedChanged: {
    movie = better = ending = rise = ""
    there = woken = rising = false
    away = 1
    clipMissing = false
    played = false
    clipPatience.restart()
    if (clipProcess.running) clipProcess.running = false
    else prepareClip()
  }
  function prepareClip() {
    if (!clipWanted || clipProcess.running) return
    clipProcess.job = clipWanted
    var wanted = JSON.parse(clipWanted)
    clipProcess.command = ["python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("clip.py")).replace(/^file:\/\//, "")), wanted[1], wanted[0]]
    clipProcess.running = true
  }
  Process {
    id: clipProcess
    property string job: ""
    // First perhaps a rough one, to look at while the smooth one is made.
    stdout: SplitParser {
      onRead: function(line) { if (clipProcess.job !== root.clipWanted || !line) return; if (/-opening-[^\/]*\.png$/.test(line)) root.ending = line; else if (line.indexOf("/intros/") !== -1) root.rise = line; else if (root.movie && root.shown) root.better = line; else root.movie = line }
    }
    onExited: {
      if (job === root.clipWanted) root.clipMissing = root.movie === "" && job !== ""
      else Qt.callLater(root.prepareClip)
    }
  }

  function refresh() {
    themeFile.reload()
    huesFile.reload()
    settingsFile.reload()
    quotesFile.reload()
    if (pieces.weather && !weatherProcess.running) weatherProcess.running = true
  }

  onPiecesChanged: if (pieces.weather && !weather && !weatherProcess.running) weatherProcess.running = true

  onShownChanged: {
    if (better) { movie = better; better = "" }
    if (shown) still()
    if (!shown) return
    still()
    lockCount += 1
    refresh()
  }
  onBackgroundPathChanged: themeFile.reload()
  Component.onCompleted: {
    lockCount = Math.floor(Math.random() * 100000)
    refresh()
  }

  SystemClock {
    id: clock
    enabled: root.shown
    precision: root.ticking ? SystemClock.Seconds : SystemClock.Minutes
  }

  FileView {
    id: themeFile
    path: Quickshell.env("HOME") + "/.local/state/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.themeName = text().trim().slice(0, 200)
  }

  FileView {
    id: settingsFile
    path: root.configHome + "/omadusk.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: { root.settings = Model.parseSettings(text()); root.settingsReady() }
    onLoadFailed: { root.settings = Model.parseSettings(""); root.settingsReady() }
  }

  // The user's own list, or the one that came with the plugin.
  FileView {
    id: quotesFile
    path: root.configHome + "/omadusk-quotes.txt"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.ownQuotes = Model.parseQuotes(text())
    onLoadFailed: root.ownQuotes = []
  }

  FileView {
    path: decodeURIComponent(String(Qt.resolvedUrl("quotes.txt")).replace(/^file:\/\//, ""))
    printErrors: false
    onLoaded: root.builtInQuotes = Model.parseQuotes(text())
  }

  Process {
    id: weatherProcess
    command: ["python3", "-I", decodeURIComponent(String(Qt.resolvedUrl("weather.py")).replace(/^file:\/\//, ""))]
    stdout: StdioCollector { id: weatherOutput; waitForEnd: true }
    onExited: root.weather = Model.parseWeather(weatherOutput.text, Date.now())
  }

  Timer {
    interval: 600000
    repeat: true
    running: root.shown && !!root.pieces.weather
    onTriggered: weatherProcess.running = true
  }

  // Kept through the end of a lock, which is when it plays.
  Loader {
    active: root.values.unlock !== "none" && !Style.reduceMotion
    source: "UnlockLayer.qml"
    onLoaded: {
      item.values = Qt.binding(function() { return root.values })
      item.look = root
      item.backgroundPath = Qt.binding(function() { return root.picture })
      item.locked = Qt.binding(function() { return root.locked })
    }
  }

  // Loaded only when wanted, so its libraries cannot trouble a lock without it.
  Loader {
    id: playing
    active: root.shown && !!root.pieces.music
    source: "NowPlaying.qml"
  }
}
