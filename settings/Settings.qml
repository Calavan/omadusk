//@ pragma AppId omadusk
import QtQuick
import QtQuick.Controls as QQC
import QtQuick.Dialogs
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "lock" as Lock
import "lock/settings" as Parts
import "lock/LookModel.js" as Model
import "lock/Designs.js" as Designs
import "lock/Picks.js" as Picks
import "lock/Savers.js" as Savers
import "lock/Backdrop.js" as Backdrop

// Two pages, the lock screen and the screensaver. Each has its own draft, its
// own Save, Undo and Restore, and neither changes the other.
ShellRoot {
  id: root

  property var catalog: ({ theme: "", wallpaper: "", themes: [], packs: [] })
  property bool saverPage: false
  readonly property real screenWidth: window.screen ? window.screen.width : 1920
  readonly property real screenHeight: window.screen ? window.screen.height : 1080
  readonly property alias poster: lockPoster.still
  readonly property alias words: words
  readonly property alias lockLook: look
  readonly property alias saverLook: saverLook
  readonly property bool ready: catalog.theme !== "" && settingsSeen && look.themeName === catalog.theme
  property bool settingsSeen: false
  readonly property string desktopWallpaper: Model.wallpaperKey(catalog.theme, catalog.wallpaper)
  // What each page's last save replaced.
  readonly property var previous: Model.parsePrevious(previousFile.content)

  Commons.Translations { id: words; directory: Qt.resolvedUrl("lock/i18n") }

  function local(path) { return decodeURIComponent(String(Qt.resolvedUrl("lock/" + path)).replace(/^file:\/\//, "")) }
  function entryFor(name) { return catalog.themes.find(function(t) { return t.value === name }) || null }
  function duration(seconds) {
    return seconds < 60 || seconds % 30 ? words.t("time.seconds").arg(Commons.I18n.formatNumber(seconds))
      : words.t("time.minutes").arg(Commons.I18n.formatNumber(seconds / 60))
  }

  property alias colorReader: toneReader.reader
  Parts.Tones { id: toneReader; home: root; base: Qt.resolvedUrl("reader.qml") }
  function tonesOf(entry) { return toneReader.of(entry, entryFor(catalog.theme)) }

  // Writes the settings, and keeps what this page's save replaces.
  function write(next, replaced) {
    previousFile.content = JSON.stringify(Object.assign({}, previous, replaced), null, 2) + "\n"
    previousFile.setText(previousFile.content)
    settingsFile.setText(JSON.stringify(next, null, 2) + "\n")
    look.settings = next
    saverLook.settings = next
  }

  // ---- The lock screen ----

  // What the page shows, complete. Nothing is written before Use.
  property var draft: ({})
  property string scope: "everywhere"
  property string kindDraft: ""
  property string lockNotice: ""
  readonly property string theme: catalog.theme
  readonly property string wallpaper: catalog.wallpaper
  readonly property var values: look.values
  readonly property string savedScope: Model.scopeOf(look.settings, theme, desktopWallpaper)
  readonly property var saved: Model.fill(look.savedOverrides)
  readonly property int others: Model.others(look.settings, scope, theme, desktopWallpaper).length
  readonly property string savedKind: Model.lockKind(shellFile.content)
  // Omarchy's lock or this one.
  readonly property string lockKind: kindDraft || savedKind
  readonly property bool switching: switchProcess.running
  readonly property bool lookChanged: ready && (scope !== savedScope || JSON.stringify(Model.fill(draft)) !== JSON.stringify(saved))
  readonly property bool changed: !switching && ready && (lockKind !== savedKind || (lockKind === "own" && lookChanged))
  // The page opens, and Undo returns, to what the lock uses now.
  // Later, so that everything that follows from the files has caught up. A
  // change being tried on survives a change of the desktop's theme.
  property bool edited: false
  onReadyChanged: if (ready && !edited) Qt.callLater(function() { undoLock(); lockPage.rested = values; begunWith = saved.design; opened = true })
  // Stays on offer while the app is open: the gallery is not made anew for its sake.
  property string begunWith: ""
  property bool opened: false

  // As the preview decided it, for the picture as it is.
  property bool turned: false
  readonly property var design: Designs.compose(values, turned)
  readonly property string clockSide: Designs.side(Designs.compose(values))
  readonly property var shown: Designs.shown(design)
  readonly property var parts: values.parts
  // Some designs draw their own scene and have no use for a picture.
  readonly property bool pictured: lockKind === "own" && design.scene === "wallpaper"
  // Whether the picture shown came with an animation, and whether the desktop allows any.
  // What it is, if so: "intros" for one that ends, "loops", or "video".
  readonly property string clip: clipOf(look.picture)
  readonly property var clips: { var out = {}; catalog.themes.forEach(function(t) { t.wallpapers.forEach(function(w) { if (w.moves) out[t.value + "/" + w.label.replace(/\.[^.]*$/, "")] = w.moves }) }); return out }
  function clipOf(path) {
    if (Util.isVideoPath(path)) return "video"
    var at = path.split("/"), name = at.pop().replace(/\.[^.]*$/, "")
    at.pop()
    // The desktop's own is a copy of its theme's, in a folder of another name.
    var theme = at.pop()
    return clips[(theme === "theme" ? catalog.theme : theme) + "/" + name] || ""
  }
  readonly property bool motionOff: Style.reduceMotion

  // Ways to show the picture there is, and scenes that are drawn instead of one.
  // An older design is only there while it is in use.
  readonly property alias cards: cardList.list
  readonly property alias drawn: drawnList.list
  Same { id: cardList; from: Designs.LIST.filter(function(d) { return d.scene === "wallpaper" && (!d.old || d.id === root.saved.design || d.id === root.begunWith) }) }
  Same { id: drawnList; from: Designs.LIST.filter(function(d) { return d.scene !== "wallpaper" && (!d.old || d.id === root.saved.design || d.id === root.begunWith) }) }
  readonly property string picked: lockKind === "stock" ? "stock" : values.design
  readonly property string inUse: savedKind === "stock" ? "stock" : saved.design
  readonly property var sampleQuote: look.quotes.length ? Model.quoteAt(look.quotes, Model.dayNumber(look.now)) : null

  // Every step can be taken back. Quick changes to one thing are one step.
  property var before: []
  property var after: []
  property string lastStep: ""
  property double lastTime: 0
  // While something is dragged, all of it is one step.
  property bool holding: false
  function step(what) {
    var now = Date.now(), one = what !== "" && what === lastStep && (holding || now - lastTime < 900)
    lastStep = what
    lastTime = now
    edited = true
    lockNotice = ""
    if (one) return
    before = before.concat([{ draft: draft, kind: lockKind, scope: scope }]).slice(-100)
    after = []
  }
  function stepBack() { travel("before", "after") }
  function stepOn() { travel("after", "before") }
  function travel(from, to) {
    if (!root[from].length || switching) return
    var there = root[from][root[from].length - 1]
    root[to] = root[to].concat([{ draft: draft, kind: lockKind, scope: scope }])
    root[from] = root[from].slice(0, -1)
    draft = there.draft
    kindDraft = there.kind
    scope = there.scope
    lastStep = ""
    lockNotice = ""
  }

  // What was done to each design, for coming back to it.
  property var visited: ({})
  // Another design keeps the picture, the movement and general habits. Moods and
  // effects stay behind, so that each is seen as it was drawn.
  function lookFor(id) {
    if (id === "stock") return null
    var mine = visited[id] || (id === saved.design ? look.savedOverrides : null)
    var out = Object.assign({}, mine || {}, carried())
    out.design = id
    if (!mine || !mine.parts) out.parts = ownWords()
    if (!out.motion) out.motion = "pan"
    return out
  }
  function carried() {
    var out = {}
    ;["picture", "tones", "motion", "pace", "hours", "font", "accent", "quotes", "typing", "unlock", "screenOff"]
      .forEach(function(key) { out[key] = root.values[key] })
    // Before anything was chosen nothing moved; a chosen design does.
    if (draft.motion === undefined && draft.design === undefined) delete out.motion
    return out
  }
  // Your own words and photo are yours in any design.
  function ownWords() {
    var p = values.parts, out = {}
    function keep(name, keys) { keys.forEach(function(k) { if (p[name] && p[name][k] !== undefined) { out[name] = out[name] || {}; out[name][k] = p[name][k] } }) }
    keep("box", ["mark", "words"]); keep("message", ["text"]); keep("photo", ["path", "shape", "ring"]); keep("music", ["detail"]); keep("clock", ["seconds"])
    return out
  }
  function pick(id) {
    if (switching || id === picked) return
    step("")
    if (lockKind === "own") { var seen = Object.assign({}, visited); seen[values.design] = draft; visited = seen }
    kindDraft = id === "stock" ? "stock" : "own"
    if (id !== "stock" && id !== values.design) draft = lookFor(id)
  }
  function set(key, value) {
    step(key)
    var next = Object.assign({}, draft)
    next[key] = value
    draft = next
  }
  function setMood(look) {
    step("mood")
    draft = Object.assign({}, draft, look)
  }
  // One or more things about one piece; undefined goes back to the design's own.
  function setPart(name, changes) {
    step(name + Object.keys(changes).join())
    // A piece gets a spot of its own, so the others stay where they are too.
    if (changes.at && values.mirror === "auto") draft = Object.assign({}, draft, { mirror: turned ? "yes" : "no" })
    var all = Object.assign({}, values.parts), one = Object.assign({}, all[name], changes)
    for (var k in one) if (one[k] === undefined) delete one[k]
    // A clock's color is that of its digits, but in Cutout that of the whole sheet.
    var now = design.pieces.find(function(p) { return p.kind === "clock" })
    if (name === "clock" && changes.style && now && (changes.style === "cutout") !== (now.style === "cutout")) delete one.color
    all[name] = one
    draft = Object.assign({}, draft, { parts: all })
  }
  // What the design has by itself; anything else is an extra that needs a spot.
  readonly property var builtIn: Designs.shown(Designs.compose({ design: values.design, parts: {}, scene: values.scene }))
  function showPart(name, on, spot) {
    if (on && name === "quote" && values.quotes === "off") set("quotes", "daily")
    if (builtIn[name]) setPart(name, { show: on ? undefined : false })
    else setPart(name, on && !(parts[name] && parts[name].at) ? Object.assign({ show: true }, spot || {}) : { show: on })
  }
  function resetPart(name) {
    var all = Object.assign({}, values.parts)
    delete all[name]
    step("")
    draft = Object.assign({}, draft, { parts: all })
  }
  // As the design was drawn, with the background and habits kept.
  function resetDesign() {
    step("")
    var id = values.design, seen = Object.assign({}, visited), out = carried()
    delete seen[id]
    visited = seen
    out.design = id
    out.parts = {}
    draft = out
  }
  readonly property bool reshaped: JSON.stringify(values.parts) !== "{}" || values.scene !== "auto" || values.shade !== "auto"
  // A picture brings its theme's colors along. Empty follows the desktop.
  function setPicture(path, entry) {
    step("")
    draft = Object.assign({}, draft, { picture: path, tones: path ? tonesOf(entry) : "" }, values.scene !== "auto" && !pictured ? { scene: "wallpaper" } : {})
  }

  // ---- Looks made for one wallpaper ----

  readonly property alias picks: pickList.list
  Same { id: pickList; from: Picks.LIST.map(function(p) {
    var entry = root.entryFor(p.theme), file = entry ? entry.wallpapers.find(function(w) { return w.label === p.file }) : null
    return file ? { id: p.name, name: p.name, theme: p.theme, look: Object.assign(Picks.look(p, root.screenWidth, root.screenHeight), { picture: file.value }) } : null
  }).filter(Boolean) }

  // ---- Looks that people made, and that themes bring (see MAKE-LOOKS.md) ----

  // From files outside the app, read by catalog.py and never written here.
  readonly property alias ownPicks: ownPickList.list
  readonly property alias ownSavers: ownSaverList.list
  Same { id: ownPickList; from: root.packed("looks", function(e, pack) {
    return { id: pack.file + "/" + e.name, name: e.name, theme: e.album.length ? e.album[0].theme || root.catalog.theme : "", from: pack.name,
      look: Object.assign({ motion: "pan", pace: "slow" }, Picks.made(e, pack.theme !== "", root.screenWidth, root.screenHeight), { picture: e.album.length ? e.album[0].picture : "" }) }
  }) }
  Same { id: ownSaverList; from: root.packed("screensavers", function(e, pack) {
    var look = Object.assign({}, Savers.QUIET, e.alive ? { motion: "clip" } : {}, Picks.made(e, pack.theme !== "", root.screenWidth, root.screenHeight))
    var one = { id: "own-" + Qt.md5(pack.file + "/" + e.name).slice(0, 16), name: e.name, about: e.about, from: pack.name, look: look }
    if (e.album.length) one.album = e.album.map(function(p) { return { picture: p.picture, theme: p.theme || root.catalog.theme } })
    else one.whole = Designs.compose(Model.fill(look)).scene !== "wallpaper"
    return one
  }) }
  function packed(kind, make) { return [].concat.apply([], (catalog.packs || []).map(function(pack) { return pack[kind].map(function(e) { return make(e, pack) }) })) }
  // What in those files could not be used, in words.
  readonly property var packProblems: [].concat.apply([], (catalog.packs || []).map(function(pack) {
    var file = pack.file.split("/").slice(-2).join("/")
    return pack.problems.concat([].concat.apply([], pack.looks.concat(pack.screensavers).map(function(e) { return Picks.mistakes(e).map(function(m) { return e.name + ": " + m }) })))
      .map(function(m) { return file + ": " + m })
  }))
  // What to tell an AI agent, ready to paste.
  property bool promptCopied: false
  function copyPrompt() {
    Quickshell.clipboardText = words.t("make.prompt").arg(local("MAKE-LOOKS.md"))
    promptCopied = true
  }

  // A list that is only another one when something in it is: a gallery makes all
  // of its pictures anew for another list, however alike.
  component Same: QtObject {
    property var from: []
    property var list: []
    onFromChanged: if (JSON.stringify(from) !== JSON.stringify(list)) list = from
  }
  // Not while a picture is being drawn: reading a theme's colors sets the window's.
  property bool toned: false
  onPicksChanged: Qt.callLater(tone)
  onOwnPicksChanged: Qt.callLater(tone)
  onOwnSaversChanged: Qt.callLater(tone)
  function tone() {
    picks.concat.apply(picks.concat(ownPicks), madeSavers.map(function(m) { return m.album })).forEach(function(p) { tonesFor(p.theme) })
    toned = catalog.themes.length > 0
  }
  readonly property alias best: bestList.list
  Same { id: bestList; from: {
    var out = []
    root.catalog.themes.forEach(function(t) { (Picks.BEST[t.value] || []).forEach(function(f) {
      var w = t.wallpapers.find(function(w) { return w.label === f })
      if (w) out.push({ value: w.value, label: w.label, theme: t.value })
    }) })
    return out
  } }
  // Every theme's colors, read once and in one go.
  property var toneCache: ({})   // filled in place, so that nothing is told
  function tonesFor(theme) {
    if (!theme) return ""
    if (!toneCache[theme]) toneCache[theme] = tonesOf(entryFor(theme))
    return toneCache[theme]
  }
  function pickLook(p) {
    var out = {}
    ;["hours", "quotes", "typing", "unlock", "screenOff"].forEach(function(k) { out[k] = values[k] })
    return Object.assign(out, p.look, { tones: tonesFor(p.theme) })
  }
  readonly property var pickInUse: lockKind === "own" ? pickLike(ownPicks) || pickLike(picks) : null
  function pickLike(list) {
    var like = list.filter(function(p) { return p.look.picture === values.picture && p.look.design === values.design })
    return like.find(function(p) { return JSON.stringify(Model.cleanParts(p.look.parts || {})) === JSON.stringify(values.parts) }) || (list === picks ? like[0] : null) || null
  }
  function takePick(p) {
    step("")
    if (lockKind === "own") { var seen = Object.assign({}, visited); seen[values.design] = draft; visited = seen }
    kindDraft = "own"
    draft = pickLook(p)
  }

  // ---- Looks kept under a name ----

  readonly property var mine: Model.parseMine(mineFile.content)
  readonly property var mineSavers: Model.parseMineSavers(mineFile.content)
  function writeMine(list, savers) {
    mineFile.content = JSON.stringify({ version: 1, looks: list, savers: savers || mineSavers }, null, 2) + "\n"
    mineFile.setText(mineFile.content)
  }
  function keepLook(name) {
    name = String(name).trim().slice(0, 40)
    if (!name) {
      var n = 1
      while (mine.some(function(m) { return m.name === design.name + " " + n })) n += 1
      name = design.name + " " + n
    }
    var look = Model.clean(values)
    Model.LEGACY.forEach(function(k) { delete look[k] })
    writeMine(mine.filter(function(m) { return m.name !== name }).concat([{ name: name, look: look }]))
  }
  function takeLook(kept) {
    step("")
    kindDraft = "own"
    draft = Object.assign({}, kept.look)
  }
  function dropLook(name) { writeMine(mine.filter(function(m) { return m.name !== name })) }
  FileView {
    id: mineFile
    property string content: ""
    path: Quickshell.env("HOME") + "/.config/omarchy/omadusk-mine.json"
    printErrors: false
    atomicWrites: true
    onLoaded: content = text()
    onSaveFailed: root.lockNotice = words.t("error.save")
  }

  function setScope(value) {
    step("")
    scope = value
  }
  function undoLock() {
    if (switching) return
    kindDraft = ""
    edited = false
    before = []
    after = []
    draft = Object.assign({}, look.savedOverrides)
    scope = savedScope
    lockNotice = ""
  }
  function writeLock(next, notice, kind) {
    if (switching) return
    // The screensaver's part stays word for word as it was. One that was never
    // saved is written down now, or it would follow the lock's look.
    next = Model.saveSaver(next, savedSaver)
    write(next, { lock: Model.lockPart(look.settings), lockKind: savedKind })
    undoLock()
    lockNotice = notice
    if (kind && kind !== savedKind) {
      kindDraft = kind
      // In a session of its own: closing this window must not stop it halfway.
      switchProcess.command = ["setsid", "--fork", "--wait", "bash", "-c", "exec \"$0\" \"$1\" >/dev/null 2>&1", local("switch.sh"), kind]
      switchProcess.running = true
      lockNotice = words.t("lock.switching")
    } else if (savedKind === "own") check.begin()
  }
  // What is on the page becomes the lock screen. "Always" clears any look an
  // earlier version kept for one theme or wallpaper, or that would hide this one.
  function saveLock() {
    if (!changed) return
    if (lockKind === "own" && pictured) makeClips(values, [look.picture])
    writeLock(lookChanged && lockKind === "own" ? Model.save(look.settings, scope, theme, desktopWallpaper, draft, true) : look.settings,
      words.t("lock.checking"), lockKind)
  }
  function previousLock() { if (previous.lock) writeLock(Model.withLockPart(look.settings, previous.lock), words.t("lock.checking"), previous.lockKind) }

  // Asks the running lock what it would show, rather than trust the file.
  Process {
    id: check
    property int tries: 0
    property bool good: false
    function begin() { tries = 0; good = false; running = false; soon.restart() }
    command: ["omarchy-shell", "omadusk", "showing"]
    stdout: StdioCollector { id: answer; waitForEnd: true }
    onExited: {
      var told = null
      try { told = JSON.parse(answer.text) } catch (e) {}
      good = !!told && JSON.stringify(told.values) === JSON.stringify(root.saved) && told.picture === look.picture
      if (good) root.lockNotice = words.t("lock.checked")
      else if (++tries < 8) soon.restart()
      else root.lockNotice = words.t(told ? "error.check" : "error.reach")
    }
  }
  Timer { id: soon; interval: 350; onTriggered: check.running = true }

  // ---- Trying it: the lock's own view, full screen, with nothing locked ----

  property bool trying: false
  function tryLock() { tryView.begin(); trying = true }
  function editQuotes() {
    Quickshell.execDetached(["bash", "-c",
      "f=\"$HOME/.config/omarchy/omadusk-quotes.txt\"; [[ -e $f ]] || cp -- \"$1\" \"$f\"; exec xdg-open \"$f\"", "_", local("quotes.txt")])
  }

  // ---- The screensaver ----

  readonly property var savedSaver: Model.saverOptions(look.settings, catalog.theme, desktopWallpaper)
  readonly property var savedTimes: Model.parseTiming(shellFile.content)
  // Empty until something is changed.
  property var saverDraft: null
  property var timesDraft: null
  readonly property var saver: saverDraft || savedSaver
  readonly property var times: timesDraft || savedTimes
  property string saverNotice: ""
  readonly property bool timesChanged: JSON.stringify(times) !== JSON.stringify(savedTimes)
  readonly property bool saverChanged: catalog.theme !== "" && (timesChanged || JSON.stringify(saver) !== JSON.stringify(savedSaver))
  readonly property string saverPicture: saver.wallpaper || catalog.wallpaper
  property alias saversOff: toggleProcess.off

  // Every step can be taken back here too; quick changes to one thing are one.
  property var saverBefore: []
  property var saverAfter: []
  property string saverStep: ""
  property double saverTime: 0
  function setSaver(changes, what) {
    var now = Date.now(), one = !!what && what === saverStep && now - saverTime < 900
    saverStep = what || ""
    saverTime = now
    if (!one) { saverBefore = saverBefore.concat([saver]).slice(-100); saverAfter = [] }
    saverDraft = Model.cleanSaver(Object.assign({}, saver, changes))
    saverNotice = ""
  }
  function saverBack() { saverTravel("saverBefore", "saverAfter") }
  function saverOn() { saverTravel("saverAfter", "saverBefore") }
  function saverTravel(from, to) {
    if (!root[from].length) return
    var there = root[from][root[from].length - 1]
    root[to] = root[to].concat([saver])
    root[from] = root[from].slice(0, -1)
    saverDraft = there
    saverStep = ""
    saverNotice = ""
  }
  // Something about how it looks. The first change to Omarchy's makes it one's own.
  function setOwn(changes, what) { setSaver({ kind: "look", own: Object.assign({}, saver.own, changes) }, what) }

  readonly property var saverValues: Model.saverValues(saver)
  readonly property var saverShown: Designs.shown(Designs.compose(saverValues))
  readonly property string saverStill: saverPoster.still
  readonly property string saverClip: saver.album.length > 1 ? saver.album.map(function(p) { return clipOf(p.picture) }).find(function(c) { return c !== "" }) || "" : clipOf(saverLook.picture)

  // Savers.js with the pictures that are here.
  function pictureOf(name) {
    var at = name.split("/"), entry = entryFor(at[0]), file = entry ? entry.wallpapers.find(function(w) { return w.label === at[1] }) : null
    return file ? { theme: at[0], picture: file.value } : null
  }
  readonly property alias saverTours: tourList.list
  readonly property alias saverAlive: aliveList.list
  readonly property alias saverMade: madeList.list
  Same { id: tourList; from: Savers.TOURS.map(function(t) {
    var album = t.pictures.map(root.pictureOf).filter(Boolean)
    return album.length >= Savers.FEWEST ? { id: t.id, name: t.name, about: t.about, look: Object.assign({}, Savers.QUIET, t.look), album: album } : null
  }).filter(Boolean) }
  Same { id: aliveList; from: Savers.ALIVE.map(function(m) { return root.single(m, Savers.PLAYED) }).filter(function(m) { return m && root.clipOf(m.album[0].picture) !== "" }) }
  Same { id: madeList; from: Savers.MADE.map(function(m) {
    var pick = m.pick ? Picks.LIST.find(function(p) { return p.name === m.pick }) : null
    return root.single(m, pick ? Picks.look(pick, root.screenWidth, root.screenHeight) : m.look)
  }).filter(Boolean) }
  function single(m, look) { var one = pictureOf(m.picture); return one ? { id: m.id, name: m.name, about: m.about, look: look, album: [one] } : null }
  readonly property var madeSavers: ownSavers.filter(function(m) { return !!m.album }).concat(saverTours, saverAlive, saverMade)
  readonly property int comeWith: saverTours.length + saverAlive.length + saverMade.length
  readonly property var saverDrawn: Savers.DRAWN
  // Ready-made ones whose pictures come with themes that are not on this PC.
  readonly property int morePicks: catalog.themes.length ? Picks.LIST.length - picks.length : 0
  readonly property int moreSavers: catalog.themes.length ? Savers.TOURS.length + Savers.ALIVE.length + Savers.MADE.length - comeWith : 0
  function showMoreLooks() { Quickshell.execDetached(["bash", local("settings/more-looks.sh")]) }
  // The published plugin adds its screensaver to Hyprland only when asked to.
  FileView { id: saverSetup; path: root.local("setup.sh"); printErrors: false }
  FileView { id: saverStart; path: Quickshell.env("HOME") + "/.config/hypr/omadusk-saver.lua"; printErrors: false; watchChanges: true; onFileChanged: reload() }
  readonly property bool saverMissing: saverSetup.loaded && !saverStart.loaded
  property bool saverSettingUp: false
  Process {
    id: settingUp
    command: ["bash", root.local("setup.sh"), "--screensaver", "--yes"]
    onExited: { root.saverSettingUp = false; saverStart.reload() }
  }
  function setUpSaver() { saverSettingUp = true; settingUp.running = true }
  // The tour whose pictures these are, also after its style was changed or some were left out.
  readonly property var saverTour: saver.album.length < 2 ? null : madeSavers.find(function(t) { return saver.album.every(function(p) { return t.album.length > 1 && t.album.some(function(q) { return q.picture === p.picture }) }) }) || null
  function leaveOut(index) { setSaver({ album: saver.album.filter(function(p, i) { return i !== index }) }) }
  // The lock's own look is one of them, unless Omarchy's is in use.
  readonly property var likeLock: savedKind === "own" ? { id: "match", name: words.t("saver.match"), about: words.t("saver.match.about"), look: Model.clean(saved), whole: true } : null
  readonly property var saverCards: Savers.STYLES
  readonly property var saverEntry: ownSavers.concat(madeSavers, saverCards, saverDrawn, likeLock || []).find(function(e) { return e.id === saver.id }) || null
  // Everything there is to it once this one is chosen. Those made for a picture
  // bring it along; the others are shown over the one there is.
  function saverFrom(entry) {
    var own = Object.assign({ motion: "pan", pace: "slow", hours: saverValues.hours }, entry.look), next = { kind: "look", id: entry.id, vary: 0 }
    if (entry.album) {
      var album = entry.album.map(function(p) { return { picture: p.picture, tones: tonesFor(p.theme) } })
      next.wallpaper = ""
      next.album = album.length > 1 ? album : []
      if (album.length === 1) Object.assign(own, album[0])
    } else if (entry.whole || saverDrawn.some(function(d) { return d.id === entry.id })) { next.wallpaper = ""; next.album = [] }
    else if (saver.kind === "look") Object.assign(own, { picture: saver.own.picture || "", tones: saver.own.tones || "" })
    next.own = own
    return Model.cleanSaver(Object.assign({}, saver, next))
  }
  function takeSaver(entry) { setSaver(saverFrom(entry)) }
  // One picture in place of a tour; empty follows the desktop.
  function setSaverPicture(path, entry) {
    var own = Object.assign({}, saver.own, { picture: path, tones: path ? tonesOf(entry) : "" })
    if (Designs.compose(saverValues).scene !== "wallpaper") own.scene = "wallpaper"
    setSaver({ kind: "look", own: own, wallpaper: "", album: [] })
  }
  function keepSaver(name) {
    name = String(name).trim().slice(0, 40)
    var first = saverEntry ? saverEntry.name : words.t("saver.kind.look"), n = 1
    if (!name) {
      while (mineSavers.some(function(m) { return m.name === first + " " + n })) n += 1
      name = first + " " + n
    }
    writeMine(mine, mineSavers.filter(function(m) { return m.name !== name }).concat([{ name: name, saver: saver }]))
  }
  function dropSaver(name) { writeMine(mine, mineSavers.filter(function(m) { return m.name !== name })) }
  function setTimes(start, lock) {
    timesDraft = Model.timing(start, lock)
    saverNotice = ""
  }
  function undoSaver() {
    if (saverChanged) { saverBefore = saverBefore.concat([saver]).slice(-100); saverAfter = [] }
    saverDraft = null
    timesDraft = null
    saverNotice = ""
  }
  function writeSaver(options, wanted, notice) {
    if (timingProcess.running) return
    var before = { saver: savedSaver, times: savedTimes }
    var retime = JSON.stringify(wanted) !== JSON.stringify(savedTimes)
    write(Model.saveSaver(look.settings, options), before)
    saverDraft = null
    saverNotice = words.t(notice)
    if (retime) {
      timesDraft = wanted
      timingProcess.command = ["bash", local("saver/timing.sh"), String(wanted.start), String(wanted.lock)]
      timingProcess.running = true
    } else timesDraft = null
  }
  function saveSaver() {
    if (saver.kind === "look") makeClips(saverValues, saver.album.length > 1 ? saver.album.map(function(p) { return p.picture }) : [saverLook.picture])
    writeSaver(saver, times, "saver.saved")
  }
  // Slow animations take a while to make, so all that are needed are made now,
  // one after another, also after this window is closed.
  function makeClips(from, pictures) {
    var need = from.motion === "clip" ? pictures.filter(function(p) { return ["intros", "loops"].indexOf(clipOf(p)) !== -1 }) : []
    if (need.length) Quickshell.execDetached(["setsid", "--fork", "python3", "-I", local("clip.py"), Model.clipOrder(from)].concat(need))
  }
  function previousSaver() { if (previous.saver) writeSaver(previous.saver, previous.times, "previous.done") }
  function defaultSaver() {
    saverDraft = Model.saverDefaults()
    timesDraft = Object.assign({}, Model.DEFAULT_TIMES)
    saverNotice = words.t("saver.defaults.done")
  }
  // As it is here, saved or not. A key or the mouse ends it.
  function tryFullScreen() {
    if (saver.kind === "look") Quickshell.execDetached({ command: ["bash", local("saver/run.sh")], environment: { OMADUSK_SAVER_OPTIONS: JSON.stringify(saver) } })
    else Quickshell.execDetached({ command: ["bash", local("saver/bin/omarchy-launch-screensaver"), "force"],
      environment: { OMADUSK_SAVER_STOCK: "1", OMADUSK_SAVER_EFFECT: saver.stockEffect } })
  }

  function choosePicture(what) {
    pictureDialog.what = what
    pictureDialog.open()
  }

  // ---- Files and helpers ----

  Process {
    id: catalogProcess
    running: true
    command: ["python3", "-I", root.local("settings/catalog.py")]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var next
        try { next = JSON.parse(text) } catch (e) { root.lockNotice = words.t("error.catalog"); return }
        // The window reads the desktop's colors by itself only when it opens.
        var mine = next.themes.find(function(t) { return t.value === next.theme })
        root.toneCache = {}
        if (mine && mine.colors) { Commons.Color.loadColors(mine.colors); Commons.Color.loadShell(mine.shell); Style.scheduleRefresh() }
        root.lightAsked = []
        root.light = next.light
        root.shotFolder = next.shots.folder
        var have = {}
        next.shots.have.forEach(function(n) { have[n.slice(0, -4)] = true })
        root.shots = have
        root.catalog = next
      }
    }
  }

  // A still picture for a video wallpaper.
  component Poster: Process {
    id: poster
    property string path: ""
    property string still: ""
    onPathChanged: {
      running = false
      still = ""
      if (Util.isVideoPath(path)) running = true
    }
    command: ["bash", Quickshell.env("OMARCHY_PATH") + "/shell/plugins/lock/poster.sh", path]
    stdout: StdioCollector { waitForEnd: true; onStreamFinished: poster.still = String(text || "").trim() }
  }
  Poster { id: lockPoster; path: root.wallpaper }
  Poster { id: saverPoster; path: root.saverPicture }

  // The desktop's theme, wallpaper or colors may change while the window is
  // open. A change takes several steps, so it counts once it has come to rest.
  property string desktop: ""
  property int stamp: 0
  Process {
    id: desktopProcess
    property string last: ""
    command: ["bash", "-c", "cd \"$HOME/.local/state/omarchy/current\" || exit; cat theme.name; readlink -f background; stat -Lc '%y %s %i' background theme/colors.toml 2>/dev/null"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var now = String(text), settled = now === desktopProcess.last
        desktopProcess.last = now
        if (!settled || now === root.desktop) return
        var first = root.desktop === ""
        root.desktop = now
        if (first) return
        // Forgotten first: the new stamp makes every small preview ask again, and
        // what is still known, or being read, is not asked for twice.
        root.maps = ({}); root.asked = []; mapsProcess.batch = []
        mapsProcess.running = false
        root.stamp += 1
        catalogProcess.running = false
        catalogProcess.running = true
      }
    }
  }
  Timer { interval: 400; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!desktopProcess.running) desktopProcess.running = true }

  // ---- Small pictures ----

  // Light copies of the wallpapers, by the path of each.
  property var light: ({})
  property var lightAsked: []
  function wantLight(path) {
    if (!path || light[path] || lightAsked.indexOf(path) !== -1 || Util.isVideoPath(path)) return
    lightAsked.push(path)
    if (!lightProcess.running) Qt.callLater(makeLight)
  }
  function makeLight() {
    var next = lightAsked.filter(function(p) { return !light[p] }).slice(0, 12)
    if (lightProcess.running || !next.length) return
    lightProcess.command = ["python3", "-I", local("settings/catalog.py"), "small"].concat(next)
    lightProcess.running = true
  }
  Process {
    id: lightProcess
    property var fresh: ({})
    stdout: SplitParser { onRead: function(line) { var one; try { one = JSON.parse(line) } catch (e) { return } lightProcess.fresh[one[0]] = one[1]; if (!together.running) together.start() } }
    onExited: { together.triggered(); root.lightAsked = root.lightAsked.filter(function(p) { return !root.light[p] && lightProcess.command.indexOf(p) === -1 }); root.makeLight() }
  }
  Timer { id: together; interval: 60; onTriggered: { root.light = Object.assign({}, root.light, lightProcess.fresh); lightProcess.fresh = {} } }
  // For the large previews: the light copy, or the wallpaper until there is one.
  function lighter(path) { return light[path] || path }

  // The small lock screens that were drawn already; see Thumb.qml.
  property var shots: ({})
  property string shotFolder: ""
  readonly property var sampleNow: new Date(2026, 0, 8, 10, 8)
  readonly property var firstQuote: look.quotes.length ? look.quotes[0] : null
  // Whatever else they show: a change of it makes all of them another picture.
  readonly property string shotStamp: {
    var mine = entryFor(catalog.theme)
    return !ready || !opened || !toned || !firstQuote ? "" : Qt.md5(JSON.stringify([catalog.shots.version, mine ? [mine.colors, mine.shell] : "", toneReader.own, Style.font.family, Style.cornerRadius, Style.reduceMotion,
      screenWidth, screenHeight, Commons.I18n.formatLocale, firstQuote]))
  }
  property var shotQueue: []
  property var shotBusy: []
  function wantShot(mini) { if (shotQueue.indexOf(mini) === -1 && shotBusy.indexOf(mini) === -1) shotQueue.push(mini); nextShot.start() }
  function shotMade(name) { var all = Object.assign({}, shots); all[name] = true; shots = all }
  function dropShot(name) { var all = Object.assign({}, shots); delete all[name]; shots = all }
  function shotDone(mini) {
    shotQueue = shotQueue.filter(function(m) { return m !== mini })
    shotBusy = shotBusy.filter(function(m) { return m !== mini })
    if (shotQueue.length) nextShot.start()
  }
  Timer {
    id: nextShot
    interval: 1
    onTriggered: {
      while (root.shotBusy.length < 3 && root.shotQueue.length) {
        // Of two alike one is drawn, and the other then has it too.
        var at = root.shotQueue.findIndex(function(m) { return !root.shotBusy.some(function(b) { return b.key === m.key }) })
        if (at === -1) return
        var mini = root.shotQueue.splice(at, 1)[0]
        if (mini.made || !mini.near) continue
        root.shotBusy.push(mini)
        mini.begin()
      }
    }
  }

  // What each picture on the page looks like, asked for by the small previews.
  property var maps: ({})
  property var asked: []
  function wantMap(path) {
    if (!path || maps[path] || asked.indexOf(path) !== -1) return
    asked = asked.concat([path])
    if (!mapsProcess.running) Qt.callLater(readMaps)
  }
  function readMaps() {
    if (mapsProcess.running || !asked.length) return
    mapsProcess.batch = asked
    mapsProcess.command = ["python3", "-I", local("backdrop.py")].concat(asked)
    mapsProcess.running = true
  }
  Process {
    id: mapsProcess
    property var batch: []
    stdout: SplitParser {
      onRead: function(line) { var one = mapsProcess.batch.length ? Backdrop.parse(line) : null; if (one) { var all = Object.assign({}, root.maps); all[one.path] = one; root.maps = all } }
    }
    onExited: { root.asked = root.asked.filter(function(p) { return batch.indexOf(p) === -1 }); root.readMaps() }
  }
  FileView {
    id: settingsFile
    path: Quickshell.env("HOME") + "/.config/omarchy/omadusk.json"
    preload: false
    printErrors: false
    atomicWrites: true
    onSaveFailed: root.lockNotice = root.saverNotice = words.t("error.save")
  }
  FileView {
    id: previousFile
    property string content: ""
    path: Quickshell.env("HOME") + "/.config/omarchy/omadusk-previous.json"
    printErrors: false
    atomicWrites: true
    onLoaded: content = text()
  }
  // Omarchy's own times live in its settings; timing.sh changes them.
  FileView {
    id: shellFile
    property string content: ""
    path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    property bool missing: false
    onLoadFailed: missing = true
    onLoaded: {
      content = text()
      if (!root.switching && root.kindDraft === root.savedKind) root.kindDraft = ""
      if (!timingProcess.running && root.timesDraft && !root.timesChanged) root.timesDraft = null
    }
  }
  Process {
    id: timingProcess
    onExited: function(code) {
      shellFile.reload()
      if (code !== 0) root.saverNotice = words.t("error.timing")
    }
  }
  Process {
    id: switchProcess
    onExited: function(code) {
      shellFile.reload()
      root.lockNotice = words.t(code === 0 ? "lock.switched." + root.kindDraft : "error.switch")
      if (code === 0 && root.kindDraft === "own") check.begin()
      if (code !== 0) root.kindDraft = ""
    }
  }
  // Omarchy's menu can switch every screensaver off.
  Process {
    id: toggleProcess
    property bool off: false
    running: root.saverPage
    command: ["omarchy-toggle-enabled", "screensaver-off"]
    onExited: function(code) { off = code === 0 }
  }

  Lock.Look {
    id: look
    shown: true
    app: true
    lighter: root.lighter
    draft: root.draft
    asleep: root.saverPage
    onSettingsReady: root.settingsSeen = true
    backgroundPath: root.wallpaper
    stamp: String(root.stamp)
  }
  Lock.Look {
    id: saverLook
    shown: root.saverPage
    saver: true
    app: true
    lighter: root.lighter
    saverDraft: root.saver
    backgroundPath: root.saverPage ? root.saverPicture : ""
  }

  FloatingWindow {
    id: window
    title: "OmaDusk"
    implicitWidth: 1360
    implicitHeight: 860
    minimumSize: Qt.size(900, 600)
    color: Commons.Color.background
    onVisibleChanged: if (!visible) Qt.quit()

    component Label: Text {
      textFormat: Text.PlainText
      color: Commons.Color.foreground
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }

    Item {
      anchors.fill: parent
      anchors.margins: Style.space(16)

      Row {
        id: tabs
        spacing: Style.space(8)
        Repeater {
          model: ["lock", "saver"]
          Button {
            required property string modelData
            objectName: "tab-" + modelData
            text: words.t("tab." + modelData)
            iconText: modelData === "saver" ? "󱄄" : "󰌾"
            fontSize: Style.font.subtitle
            verticalPadding: Style.space(9)
            horizontalPadding: Style.space(18)
            bordered: true
            focusable: true
            selected: root.saverPage === (modelData === "saver")
            onClicked: root.saverPage = modelData === "saver"
          }
        }
      }
      Row {
        anchors.right: parent.right
        anchors.verticalCenter: tabs.verticalCenter
        spacing: Style.space(8)
        Button { objectName: "undo"; text: words.t("step.back"); iconText: "󰕌"; bordered: true; focusable: true; opacity: (root.saverPage ? root.saverBefore : root.before).length ? 1 : 0.4; onClicked: root.saverPage ? root.saverBack() : root.stepBack() }
        Button { objectName: "redo"; text: words.t("step.on"); iconText: "󰑎"; bordered: true; focusable: true; opacity: (root.saverPage ? root.saverAfter : root.after).length ? 1 : 0.4; onClicked: root.saverPage ? root.saverOn() : root.stepOn() }
      }
      Shortcut { sequences: [StandardKey.Undo]; enabled: !root.trying; onActivated: root.saverPage ? root.saverBack() : root.stepBack() }
      Shortcut { sequences: ["Ctrl+Shift+Z", "Ctrl+Y"]; enabled: !root.trying; onActivated: root.saverPage ? root.saverOn() : root.stepOn() }
      Shortcut { sequence: "Escape"; enabled: !root.saverPage && !root.trying; onActivated: lockPage.piece = "" }

      Parts.LockPage {
        id: lockPage
        app: root
        visible: !root.saverPage && root.ready
        anchors.top: tabs.bottom
        anchors.topMargin: Style.space(16)
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
      }

      // Made when it is first wanted, or once the window has nothing else to do.
      Loader {
        id: saverHolder
        anchors.fill: lockPage
        active: wanted
        asynchronous: !root.saverPage
        property bool wanted: false
        Connections { target: root; function onSaverPageChanged() { saverHolder.wanted = true } }
        Timer { running: root.shotStamp !== "" && !saverHolder.wanted; interval: 2500; onTriggered: saverHolder.wanted = true }
        sourceComponent: Parts.SaverPage { app: root; visible: root.saverPage && root.ready }
      }
    }
  }

  // The same view, look and size as the lock, over everything. Nothing is
  // locked: Esc ends it, and so do two minutes without a key.
  PanelWindow {
    id: tryWindow
    visible: root.trying
    screen: window.screen
    anchors { top: true; bottom: true; left: true; right: true }
    color: Commons.Color.background
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "omadusk-try"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.trying ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Lock.LockView {
      id: tryView
      objectName: "tryView"
      property int wrong: 0
      anchors.fill: parent
      visible: root.trying
      loadBackground: root.trying
      look: root.lockKind === "own" ? look : null
      backgroundPath: root.wallpaper
      backgroundVersion: root.stamp
      videoPosterPath: lockPoster.still
      inputEnabled: root.trying
      // Any text will do here, so it is not kept: only as many dots.
      onPasswordTextEdited: function(typed) { passwordText = "\u25CF".repeat(typed.length); idle.restart() }
      onClearFailureRequested: failureMessage = ""
      // The first try is wrong and the second opens, to show both.
      onSubmitPassword: {
        passwordText = ""
        idle.restart()
        if (++wrong === 1) { failureMessage = words.t("try.wrong"); failedAttempts += 1 }
        else if (root.values.unlock !== "none" && look) { opening.play() }
        else end()
      }
      function begin() { passwordText = ""; failureMessage = ""; wrong = 0; failedAttempts = 0; look.still(); idle.restart(); Qt.callLater(forcePasswordFocus) }
      function end() { root.trying = false; passwordText = ""; opening.reset(); idle.stop() }
      Keys.onEscapePressed: end()
    }
    Lock.Unlocking {
      id: opening
      anchors.fill: parent
      visible: progress > 0
      values: root.values
      look: look
      backgroundPath: look.picture
      onFinished: tryView.end()
    }
    Timer { id: idle; interval: 120000; onTriggered: tryView.end() }
    Shortcut { sequence: "Escape"; onActivated: tryView.end() }
    Rectangle {
      id: hint
      anchors.horizontalCenter: parent.horizontalCenter
      y: Style.space(18)
      width: hintText.implicitWidth + Style.space(32)
      height: hintText.implicitHeight + Style.space(16)
      radius: height / 2
      color: Qt.rgba(0, 0, 0, 0.72)
      Text {
        id: hintText
        textFormat: Text.PlainText
        anchors.centerIn: parent
        text: words.t("try.hint")
        color: "white"
        font.family: Style.font.family
        font.pixelSize: Style.font.body
      }
      SequentialAnimation on opacity {
        running: root.trying
        PropertyAction { value: 1 }
        PauseAnimation { duration: 5000 }
        NumberAnimation { to: 0; duration: 800 }
      }
    }
  }

  FileDialog {
    id: pictureDialog
    property string what: "avatar"
    title: words.t(what !== "avatar" ? "saver.wallpaper.choose" : "avatar.choose")
    nameFilters: ["Pictures (*.png *.jpg *.jpeg *.webp *.bmp)"].concat(what === "saver" ? ["Videos (*.mp4 *.webm *.mkv *.mov *.m4v)"] : [])
    onAccepted: {
      var path = decodeURIComponent(String(selectedFile).replace(/^file:\/\//, ""))
      if (what === "saver") { if (Model.localPicture(path)) root.setSaverPicture(path, root.entryFor(root.catalog.theme)); else if (Model.localWallpaper(path)) root.setSaver({ kind: "look", wallpaper: path, album: [], own: Object.assign({}, root.saver.own, { picture: "", tones: "" }) }) }
      else if (what === "background") { if (Model.localPicture(path)) root.setPicture(path, root.entryFor(root.catalog.theme)) }
      else if (Model.localPicture(path)) root.setPart("photo", { path: path })
    }
  }
}
