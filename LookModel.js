.pragma library
// The plain-data half of the lock's look: which options exist, which values
// are allowed, and how wallpaper, theme and general settings combine. Nothing
// here draws, reads files or knows about passwords, so it can be tested alone.

var LAYOUTS = ["classic", "big", "side", "minimal", "frame", "dock"]
var POSITIONS = ["auto", "top-left", "top-center", "top-right", "middle-left", "middle-center", "middle-right",
                 "bottom-left", "bottom-center", "bottom-right"]
var ACCENTS = ["accent", "foreground", "urgent", "warning"]
// The palette every Omarchy theme has. Saved by name, so that a look follows
// the theme: its blue, whichever blue that is.
var HUES = ["red", "orange", "yellow", "green", "cyan", "blue", "magenta"]
function hues(toml) {
  var out = {}
  HUES.forEach(function(name) {
    var found = String(toml || "").slice(0, 20000).match(new RegExp("^" + name + "\\s*=\\s*[\"'](#[0-9a-fA-F]{6})[\"']", "m"))
    if (found) out[name] = found[1].toLowerCase()
  })
  return out
}
var MAX_FILE = 262144

// kind: an array lists the allowed values, [min, max] is a number range.
var OPTIONS = {
  // One of Designs.js, or empty for the layouts below.
  design: { values: ["", "cutout", "tall", "glass", "duo", "space", "magazine", "city", "sunset", "horizon", "neon", "tubes", "poster",
    "glide", "flip", "spoken", "cinema", "halo", "letters", "side",
    "hush", "blueprint", "terminal", "dots", "dial", "tiles", "postcard", "planner", "tide", "island", "studio", "dayline", "binary", "big", "classic", "minimal", "frame", "dock"], fallback: "" },
  // What was changed about its pieces: see PARTS.
  parts: { parts: true, fallback: {} },
  // What is behind them; auto is the design's own.
  scene: { values: ["auto", "wallpaper", "horizon", "city", "space", "sunset", "tide", "grid", "glow", "plain"], fallback: "auto" },
  shade: { values: ["auto", "none", "left", "right", "bottom", "top"], fallback: "auto" },
  // The design as in a mirror; auto when that leaves the picture's subject free.
  mirror: { values: ["auto", "no", "yes"], fallback: "auto" },
  vivid: { range: [0, 200], fallback: 100 },
  contrast: { range: [50, 150], fallback: 100 },
  tint: { range: [0, 80], fallback: 0 },
  vignette: { range: [0, 100], fallback: 0 },
  strength: { range: [10, 100], fallback: 100 },
  effectSpeed: { range: [25, 200], fallback: 100 },
  // A picture of the lock's own, with its theme's colors; empty is the desktop's.
  picture: { picture: true, fallback: "" },
  tones: { tones: true, fallback: "" },
  // How the background moves, and how fast.
  motion: { values: ["still", "pan", "zoom", "clip"], fallback: "still" },
  pace: { values: ["slow", "normal", "fast"], fallback: "normal" },
  layout: { values: LAYOUTS, fallback: "classic" },
  position: { values: POSITIONS, fallback: "auto" },
  clock: { values: ["digital", "stacked", "flip", "words", "analog", "off"], fallback: "digital" },
  hours: { values: ["12", "24"], fallback: "12" },
  date: { values: ["long", "short", "off"], fallback: "long" },
  font: { text: 100, fallback: "" },
  accent: { color: true, fallback: "accent" },
  blur: { range: [0, 100], fallback: 60 },
  dim: { range: [0, 90], fallback: 45 },
  avatar: { flag: true, fallback: false },
  avatarPath: { text: 1024, fallback: "" },
  // Seconds without input before the display turns off. Never more than five
  // minutes, for the sake of OLED screens; clean() turns older, longer ones into that.
  screenOff: { values: [5, 15, 30, 60, 300], fallback: 5 },
  quotes: { values: ["daily", "lock", "off"], fallback: "daily" },
  weather: { flag: true, fallback: true },
  nowPlaying: { values: ["off", "hidden", "full"], fallback: "off" },
  effect: { values: ["none", "rain", "storm", "water", "snow", "stars", "fireflies", "embers", "aurora", "fog", "waves", "warp", "bokeh"], fallback: "none" },
  ring: { flag: true, fallback: false },
  typing: { values: ["none", "ripples", "sparks"], fallback: "none" },
  unlock: { values: ["none", "fade", "lightning"], fallback: "none" },
  video: { flag: true, fallback: false },
  // The picture's own animation: up to the picture or back from it, how many
  // seconds it takes, and what follows it.
  course: { values: ["up", "down"], fallback: "up" },
  wake: { flag: true, fallback: true },   // the lock winds it back up when someone types
  play: { values: [15, 30, 60], fallback: 30 },
  after: { values: ["pan", "zoom", "still"], fallback: "pan" }
}

// ---- The pieces of a design, and what may be changed about each ----

var COLORS = ["ink", "accent", "soft", "urgent", "warning", "white", "black"].concat(HUES)
var LOOKS = {
  show: { flag: true },
  // A place on the screen and the distance from it, in hundredths of its height.
  at: { values: POSITIONS.slice(1) }, x: { range: [-200, 200] }, y: { range: [-100, 100] },
  scale: { range: [0.15, 3] }, opacity: { range: [10, 100] }, shadow: { range: [0, 100] },
  color: { paint: true },
  // Stays on its spot in the picture, and moves with it.
  pin: { flag: true }
}
var WRITING = { font: { text: 100 }, weight: { range: [100, 900] }, italic: { flag: true }, caps: { flag: true }, spacing: { range: [-10, 50] } }
var ALIGN = { values: ["left", "center", "right"] }
var PARTS = {
  clock: merge([LOOKS, WRITING, { style: { values: ["digital", "split", "stacked", "ring", "flip", "analog", "tubes", "neon", "dots", "letters", "binary", "words", "cutout", "liquid"] },
    seconds: { flag: true }, second: { paint: true } }]),
  date: merge([LOOKS, WRITING, { format: { values: ["long", "short", "weekday", "monthday", "numbers", "iso"] } }]),
  box: merge([LOOKS, { style: { values: ["glass", "pill", "frame", "solid", "underline", "dots", "hidden", "terminal", "stock"] },
    mark: { values: ["●", "•", "■", "◆", "*", "–", "none"] }, words: { text: 40 }, align: ALIGN, wide: { range: [0.6, 2] },
    round: { range: [0, 50] }, fill: { range: [0, 100] }, line: { range: [0, 10] } }]),
  greeting: merge([LOOKS, WRITING]),
  weather: merge([LOOKS, WRITING]),
  quote: merge([LOOKS, WRITING, { align: ALIGN, wide: { range: [0.4, 2] } }]),
  message: merge([LOOKS, WRITING, { align: ALIGN, text: { text: 120 } }]),
  photo: merge([LOOKS, { path: { picture: true }, shape: { values: ["round", "soft", "square"] }, ring: { flag: true } }]),
  music: merge([LOOKS, WRITING, { detail: { values: ["full", "hidden"] } }]),
  calendar: merge([LOOKS, WRITING, { card: { flag: true } }]),
  progress: merge([LOOKS, WRITING, { of: { values: ["day", "week", "month", "year"] } }]),
  cards: { show: { flag: true }, opacity: { range: [0, 100] }, round: { range: [0, 12] }, color: { paint: true } }
}

// What the app offers. The rest is still drawn for a look saved with it.
var OFFERED = {
  effect: ["none", "snow", "fog", "fireflies", "aurora", "embers", "rain", "storm", "water"],
  clock: ["digital", "stacked", "cutout", "liquid", "neon", "flip", "words"],
  box: ["hidden", "underline", "pill", "glass", "frame", "terminal"],
  scene: ["wallpaper", "city", "space", "sunset", "horizon", "glow"]
}
function offered(kind, current) { return OFFERED[kind].indexOf(current) !== -1 || !current ? OFFERED[kind] : OFFERED[kind].concat([current]) }

function validPart(option, value) {
  if (option.values) return option.values.indexOf(value) !== -1
  if (option.flag) return typeof value === "boolean"
  if (option.range) return typeof value === "number" && isFinite(value) && value >= option.range[0] && value <= option.range[1]
  if (option.paint) return COLORS.indexOf(value) !== -1 || (typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value))
  if (option.picture) return value === "" || (typeof value === "string" && localPicture(value) === value)
  return typeof value === "string" && value.length <= option.text && !/[\u0000-\u001f\u2028-\u202e\u2066-\u2069]/.test(value)
}

// Always in the same order, so that two equal sets are equal as text.
function cleanParts(raw) {
  var out = {}
  for (var name in PARTS) {
    if (!own(raw, name) || !isObject(raw[name])) continue
    var part = {}
    for (var key in PARTS[name]) if (own(raw[name], key) && validPart(PARTS[name][key], raw[name][key])) part[key] = raw[name][key]
    if (Object.keys(part).length) out[name] = part
  }
  return out
}

// Before designs could be changed piece by piece there were six layouts and a
// few switches. Those looks keep working, as the same things said in parts.
var LEGACY = ["layout", "position", "clock", "date", "avatar", "avatarPath", "nowPlaying", "ring", "weather", "video"]
function legacyParts(saved) {
  var p = {}
  if (saved.weather === false) p.weather = { show: false }
  if (saved.quotes === "off") p.quote = { show: false }
  if (!saved.design) {
    if (saved.clock === "off") p.clock = { show: false }
    else if (saved.clock && saved.clock !== "digital") p.clock = { style: saved.clock }
    if (saved.date === "off") p.date = { show: false }
    else if (saved.date === "short") p.date = { format: "short" }
    if (saved.avatar || saved.ring) p.photo = { show: true, path: saved.avatarPath || "", ring: saved.ring === true }
    if (saved.nowPlaying && saved.nowPlaying !== "off") p.music = { show: true, detail: saved.nowPlaying }
  }
  return cleanParts(p)
}

// The screensaver's own choices, apart from every lock look: one set, whatever
// the theme and wallpaper.
// saver/bin/omarchy-launch-screensaver reads kind and stockEffect by itself.
var SAVER = {
  kind: { values: ["stock", "look", "none"], fallback: "stock" },
  brightness: { values: [60, 80, 100], fallback: 100 },
  // Minutes between effects; 0 keeps the look's own.
  vary: { values: [0, 2, 5, 10], fallback: 0 },
  // Seconds for each picture of a tour.
  each: { values: [45, 90, 180, 300], fallback: 45 }
}
var MOST_PICTURES = 40
// What only a lock has a use for.
var SAVER_NOT = ["typing", "unlock", "screenOff"]
var DEFAULT_TIMES = { start: 150, lock: 300 }
var STOCK_EFFECTS = ["beams", "binarypath", "blackhole", "bouncyballs", "bubbles", "burn", "colorshift", "crumble", "decrypt",
  "errorcorrect", "expand", "fireworks", "highlight", "laseretch", "matrix", "middleout", "orbittingvolley", "overflow", "pour",
  "print", "rain", "randomsequence", "rings", "scattered", "slice", "slide", "smoke", "spotlights", "spray", "swarm", "sweep",
  "synthgrid", "thunderstorm", "unstable", "vhstape", "waves", "wipe"]
// Seconds without input: Omarchy's own idle settings.
var STARTS = [60, 150, 300, 600, 900, 1800]
var LOCKS = [120, 300, 600, 900, 1800, 3600]

// A layout suggests how much to soften the wallpaper; a saved value wins.
var LAYOUT_DEFAULTS = {
  classic: { blur: 60, dim: 45 },
  big: { blur: 30, dim: 45 },
  side: { blur: 0, dim: 0 },
  minimal: { blur: 0, dim: 20 },
  frame: { blur: 0, dim: 0 },
  dock: { blur: 0, dim: 0 }
}

var DESIGN_DEFAULTS = {
  tall: { blur: 0, dim: 8 }, magazine: { blur: 0, dim: 8 }, halo: { blur: 12, dim: 50 }, postcard: { blur: 45, dim: 15 }, cinema: { blur: 0, dim: 5 },
  flip: { blur: 0, dim: 30 }, planner: { blur: 12, dim: 25 }, dots: { blur: 0, dim: 0 }, letters: { blur: 30, dim: 66 }, dial: { blur: 0, dim: 30 },
  hush: { blur: 0, dim: 25 }, poster: { blur: 0, dim: 10 }, spoken: { blur: 0, dim: 20 }, dayline: { blur: 20, dim: 30 }, studio: { blur: 50, dim: 35 },
  neon: { blur: 0, dim: 55 }, big: LAYOUT_DEFAULTS.big, classic: LAYOUT_DEFAULTS.classic, minimal: LAYOUT_DEFAULTS.minimal
}

// For the lock's timer. Anything unexpected is Omarchy's own 5 seconds.
function idleMs(values) {
  var seconds = values ? values.screenOff : 5
  if (OPTIONS.screenOff.values.indexOf(seconds) === -1) return 5000
  return seconds * 1000
}

// How fast a video wallpaper plays, which is a video to begin with.
function clipOrder(values) { return values.play + (values.course === "down" ? "back" : "") }
function videoRate(values) { return ({ 15: 1, 30: 0.6, 60: 0.4 })[values.play] || 1 }

// Where the picture is at a moment: how much larger than the screen, and how far
// from its middle, in shares of the room that leaves (-1 to 1). The pan is the
// screensaver's. Never an edge in sight. It begins as the desktop frames it and
// comes closer no faster than it goes on moving afterwards: one pace throughout.
var PACES = { slow: 0.5, normal: 1, fast: 1.8 }
function pose(motion, seconds, most) {
  var reach = 1 - Math.exp(-seconds / (motion === "zoom" ? 15 : 25))
  if (motion === "zoom") {
    var near = 0.5 + 0.5 * Math.sin(seconds / 10)
    return { zoom: 1 + (most - 1) * reach * near, x: 0.35, y: -0.3 }
  }
  if (motion !== "pan") return { zoom: 1, x: 0, y: 0 }
  return { zoom: 1 + (most - 1) * reach * (0.8 + 0.2 * Math.sin(seconds / 23)), x: 0.98 * Math.sin(seconds / 19), y: 0.98 * Math.sin(seconds / 13) }
}

// How large a picture may be drawn before it looks soft: its spare pixels, and
// a little more, but always enough to see it move.
function mostZoom(have, need) {
  if (!(have > 0) || !(need > 0)) return 1.12
  return Math.max(1.12, Math.min(1.28, have / need * 1.08))
}

// The time as people say it, to the nearest five minutes: "five past", "nine".
function spoken(hours, minutes) {
  var near = Math.round(minutes / 5) * 5
  var hour = hours + (near > 30 ? 1 : 0)
  return { part: near % 60, hour: hour % 12 || 12 }
}

function own(object, key) {
  return !!object && typeof object === "object" && Object.prototype.hasOwnProperty.call(object, key)
}

function valid(key, value) {
  if (!own(OPTIONS, key)) return false
  var option = OPTIONS[key]
  if (option.values) return option.values.indexOf(value) !== -1
  if (option.flag) return typeof value === "boolean"
  if (option.range) return typeof value === "number" && isFinite(value) && value >= option.range[0] && value <= option.range[1]
  if (option.parts) return isObject(value)
  if (option.picture) return value === "" || (typeof value === "string" && localPicture(value) === value)
  if (option.tones) return value === "" || (typeof value === "string" && /^#[0-9a-f]{8}( #[0-9a-f]{8}){11}(( #[0-9a-f]{8}){7})?$/.test(value))
  if (option.color) return ACCENTS.indexOf(value) !== -1 || HUES.indexOf(value) !== -1 || (typeof value === "string" && /^#[0-9a-fA-F]{6}$/.test(value))
  return typeof value === "string" && value.length <= option.text && !/[\u0000-\u001f]/.test(value)
}

// Only known options with allowed values survive; the rest is dropped.
function clean(overrides) {
  var out = {}
  if (own(overrides, "screenOff") && [0, 900, 1800].indexOf(overrides.screenOff) !== -1) overrides = Object.assign({}, overrides, { screenOff: 300 })
  for (var key in OPTIONS)
    if (own(overrides, key) && valid(key, overrides[key])) out[key] = key === "parts" ? cleanParts(overrides[key]) : overrides[key]
  return out
}

// What clean() would leave out, and what would be allowed instead, in words.
function mistakes(look, where) {
  var out = []
  function allowed(option) {
    if (option.values) return "one of " + option.values.map(function(v) { return JSON.stringify(v) }).join(", ")
    if (option.flag) return "true or false"
    if (option.range) return "a number from " + option.range[0] + " to " + option.range[1]
    if (option.paint || option.color) return "a color such as \"#ffcc00\", or one of " + (option.paint ? COLORS : ACCENTS.concat(HUES)).join(", ")
    if (option.picture) return "a path to a picture"
    return "a text" + (option.text ? " of at most " + option.text + " characters" : "")
  }
  function told(at, option, value) { out.push(at + " cannot be " + JSON.stringify(value) + "; it has to be " + allowed(option)) }
  for (var key in look) {
    var at = where + "." + key
    if (!own(OPTIONS, key)) { out.push(at + " is not known"); continue }
    if (!OPTIONS[key].parts) { if (!valid(key, look[key])) told(at, OPTIONS[key], look[key]); continue }
    if (!isObject(look.parts)) { out.push(at + " has to be an object"); continue }
    for (var name in look.parts) {
      if (!own(PARTS, name)) { out.push(at + "." + name + " is not known; there are " + Object.keys(PARTS).join(", ")); continue }
      if (!isObject(look.parts[name])) { out.push(at + "." + name + " has to be an object"); continue }
      for (var k in look.parts[name]) {
        if (!own(PARTS[name], k)) out.push(at + "." + name + "." + k + " is not known; there are " + Object.keys(PARTS[name]).join(", "))
        else if (!validPart(PARTS[name][k], look.parts[name][k])) told(at + "." + name + "." + k, PARTS[name][k], look.parts[name][k])
      }
    }
  }
  return out
}

function cleanTable(table) {
  var out = {}
  if (!table || typeof table !== "object" || Array.isArray(table)) return out
  Object.keys(table).slice(0, 2000).forEach(function(name) {
    if (name === "__proto__" || name.length > 300) return
    var look = clean(table[name])
    if (Object.keys(look).length) out[name] = look
  })
  return out
}

function parseSettings(text) {
  var raw = null
  try {
    if (text && text.length <= MAX_FILE) raw = JSON.parse(text)
  } catch (e) {}
  if (!raw || typeof raw !== "object") raw = {}
  var out = { version: 1, everywhere: clean(raw.everywhere), themes: cleanTable(raw.themes), wallpapers: cleanTable(raw.wallpapers) }
  if (isObject(raw.saver)) out.saver = cleanSaver(raw.saver)
  else {
    // Before the screensaver had its own choices, each look had a switch.
    var old = { everywhere: raw.everywhere, themes: raw.themes, wallpapers: raw.wallpapers }
    if (JSON.stringify(old).indexOf('"saver":true') !== -1) out.oldSaver = old
  }
  return out
}

function isObject(value) {
  return !!value && typeof value === "object" && !Array.isArray(value)
}

function cleanSaver(raw) {
  var out = {}
  for (var key in SAVER) {
    var option = SAVER[key]
    var value = own(raw, key) ? raw[key] : undefined
    out[key] = (option.flag ? typeof value === "boolean" : option.values.indexOf(value) !== -1) ? value : option.fallback
  }
  // Which one of Savers.js it began as; empty for one of nobody's.
  out.id = own(raw, "id") && /^[a-z0-9-]{1,40}$/.test(raw.id) ? raw.id : ""
  // For a short time it could borrow the lock's look, with parts left out.
  if (own(raw, "source") && raw.source === "lock") { out.source = "lock"; out.own = {} }
  else {
    var look = clean(own(raw, "own") ? raw.own : {})
    if (raw.clock === false) look.clock = "off"
    if (raw.date === false) look.date = "off"
    if (raw.quote === false) look.quotes = "off"
    if (!look.design) out.id = look.clock === "off" && look.date === "off" && look.quotes === "off" ? "picture" : "corner"
    out.own = saverLook(look)
  }
  // The pictures of a tour, each with its theme's colors.
  out.album = (own(raw, "album") && Array.isArray(raw.album) ? raw.album : []).filter(function(p) { return isObject(p) && p.picture && valid("picture", p.picture) }).slice(0, MOST_PICTURES)
    .map(function(p) { return { picture: p.picture, tones: valid("tones", p.tones) ? p.tones : "" } })
  var ticked = own(raw, "effects") && Array.isArray(raw.effects) ? raw.effects : []
  out.effects = OPTIONS.effect.values.filter(function(e) { return e !== "none" && ticked.indexOf(e) !== -1 })
  out.stockEffect = own(raw, "stockEffect") && STOCK_EFFECTS.indexOf(raw.stockEffect) !== -1 ? raw.stockEffect : ""
  // Empty is the desktop's wallpaper.
  out.wallpaper = own(raw, "wallpaper") ? localWallpaper(raw.wallpaper) : ""
  return out
}

// A look as the screensaver keeps it. Before it had designs it was a picture
// with the time, the date and a quote, each of which could be left out.
function saverLook(raw) {
  var look = clean(raw)
  if (!look.design) {
    var clock = look.clock || "digital", date = look.date || "long", parts = {}
    if (clock !== "digital") parts.clock = clock === "off" ? { show: false } : { style: clock }
    if (date !== "long") parts.date = date === "off" ? { show: false } : { format: "short" }
    if (look.quotes !== "off") parts.quote = { show: true }
    look.parts = cleanParts(parts)
    look.design = "glide"
    look.motion = look.video ? "clip" : "pan"
    look.pace = "slow"
    if (clock === "off" && date === "off") look.shade = "none"
  }
  LEGACY.forEach(function(key) { delete look[key] })
  SAVER_NOT.forEach(function(key) { delete look[key] })
  return clean(look)
}

// The screensaver's choices, complete. Until they are first saved, the look is
// the lock's, and an older switch in each look says whether it is used.
function saverOptions(settings, theme, wallpaper) {
  var saved = settings.saver
  if (!saved) {
    var old = settings.oldSaver
    var on = false
    if (old) [old.everywhere, own(old.themes, theme) ? old.themes[theme] : null, own(old.wallpapers, wallpaper) ? old.wallpapers[wallpaper] : null]
      .forEach(function(look) { if (own(look, "saver") && look.saver !== null) on = look.saver === true })
    saved = cleanSaver({ kind: on ? "look" : "stock", source: "lock" })
  }
  var out = merge([saved])
  if (saved.source === "lock") out.own = saverLook(resolve(settings, theme, wallpaper))
  delete out.source
  return out
}

function saverDefaults() {
  return cleanSaver({})
}

// Saving the screensaver's choices leaves every look alone.
function saveSaver(settings, options) {
  var next = parseSettings(JSON.stringify(settings))
  delete next.oldSaver
  next.saver = cleanSaver(options)
  return next
}

// Everything the drawing code expects, with what only a lock shows left out.
// `slide` is the picture of a tour, `effect` the one whose turn it is.
function saverValues(options, slide, effect) {
  var parts = merge([options.own.parts || {}, { box: { style: "hidden" } }]), one = options.album && options.album[slide || 0]
  var out = fill(merge([{ pace: "slow" }, options.own, { parts: parts }, one || {}]))
  if (effect) out.effect = effect
  // It ends while its picture is still there.
  if (options.album && options.album.length > 1 && options.each < 60) out.play = Math.min(out.play, 30)
  return out
}

// What "Go back one save" returns to: the lock's looks and the screensaver's
// choices are kept, and brought back, apart from each other.
function lockPart(settings) {
  return { everywhere: settings.everywhere, themes: settings.themes, wallpapers: settings.wallpapers }
}

function withLockPart(settings, part) {
  var next = parseSettings(JSON.stringify(part))
  delete next.oldSaver
  if (settings.saver) next.saver = settings.saver
  return next
}

function parsePrevious(text) {
  var raw = null
  try { if (text && text.length <= MAX_FILE * 2) raw = JSON.parse(text) } catch (e) {}
  var out = {}
  if (isObject(raw) && isObject(raw.lock)) out.lock = lockPart(parseSettings(JSON.stringify(raw.lock)))
  if (out.lock && (raw.lockKind === "stock" || raw.lockKind === "own")) out.lockKind = raw.lockKind
  if (isObject(raw) && isObject(raw.saver) && isObject(raw.times)) {
    out.saver = saverOptions({ saver: cleanSaver(raw.saver) }, "", "")
    out.times = parseTiming(JSON.stringify({ idle: { screensaver: raw.times.start, lock: raw.times.lock } }))
  }
  return out
}

// Omarchy's two times, with the lock always after the screensaver. A lock that
// is already switched off (0) stays as it was; nothing here switches it off.
function timing(start, lock) {
  if (lock > 0 && lock <= start) lock = LOCKS.find(function(seconds) { return seconds > start })
  return { start: start, lock: lock }
}

// As Omarchy's idle service reads them.
function parseTiming(text) {
  var idle = null
  try { idle = JSON.parse(text).idle } catch (e) {}
  function seconds(value, fallback) {
    var n = Number(value)
    return isFinite(n) && n >= 0 ? Math.floor(n) : fallback
  }
  return isObject(idle) ? { start: seconds(idle.screensaver, 150), lock: seconds(idle.lock, 300) } : { start: 150, lock: 300 }
}

// Which lock Omarchy uses, from its settings: this one only while it is switched on.
function lockKind(text) {
  var plugins = null
  try { plugins = JSON.parse(text).plugins } catch (e) {}
  return Array.isArray(plugins) && plugins.some(function(p) { return isObject(p) && p.id === "io.github.calavan.omadusk" }) ? "own" : "stock"
}

function wallpaperKey(theme, path) {
  var name = String(path || "").split("/").pop()
  return theme && name ? theme + "/" + name : ""
}

function chain(settings, theme, wallpaper) {
  return [settings.everywhere,
          own(settings.themes, theme) ? settings.themes[theme] : {},
          own(settings.wallpapers, wallpaper) ? settings.wallpapers[wallpaper] : {}]
}

function merge(parts) {
  var out = {}
  parts.forEach(function(part) { for (var key in part) if (own(part, key)) out[key] = part[key] })
  return out
}

// A full set of values: what is saved, then what the layout suggests, then defaults.
function fill(overrides) {
  var saved = clean(overrides)
  var out = {}
  for (var key in OPTIONS) out[key] = OPTIONS[key].fallback
  var design = saved.design || saved.layout || "classic"
  var suggested = merge([{ blur: 0, dim: 0 }, DESIGN_DEFAULTS[design]])
  for (var s in suggested) out[s] = suggested[s]
  for (var k in saved) out[k] = saved[k]
  if (!own(saved, "parts")) out.parts = legacyParts(saved)
  out.design = design
  // Before there was a choice of movement there was a switch, for the clip.
  if (!own(saved, "motion")) out.motion = saved.video ? "clip" : saved.design ? "pan" : "still"
  out.video = out.motion === "clip"
  return out
}

function resolve(settings, theme, wallpaper) {
  return fill(merge(chain(settings, theme, wallpaper)))
}

// Which level the look shown for this wallpaper comes from.
function scopeOf(settings, theme, wallpaper) {
  return own(settings.wallpapers, wallpaper) ? "wallpaper" : own(settings.themes, theme) ? "theme" : "everywhere"
}

// Saved looks elsewhere that a save at this level leaves in charge.
function others(settings, scope, theme, wallpaper) {
  var out = []
  if (scope === "everywhere")
    Object.keys(settings.themes).forEach(function(name) { if (name !== theme) out.push({ table: "themes", name: name }) })
  if (scope !== "wallpaper")
    Object.keys(settings.wallpapers).forEach(function(name) {
      if (name !== wallpaper && (scope === "everywhere" || name.indexOf(theme + "/") === 0)) out.push({ table: "wallpapers", name: name })
    })
  return out
}

// Save the look being edited at one level, keeping only what differs from the
// levels below it. The narrower levels for this wallpaper and theme are
// cleared, or they would hide what was just saved.
function save(settings, scope, theme, wallpaper, draft, replace) {
  var next = parseSettings(JSON.stringify(settings))
  if (replace) others(next, scope, theme, wallpaper).forEach(function(o) { delete next[o.table][o.name] })
  var parents = scope === "everywhere" ? [] : scope === "theme" ? [next.everywhere]
    : chain(next, theme, "").slice(0, 2)
  var inherited = merge(parents)
  var wanted = fill(draft)
  var base = fill(merge([inherited, { design: wanted.design }]))
  var look = { design: wanted.design }
  for (var key in OPTIONS)
    if (key !== "design" && LEGACY.indexOf(key) === -1 && JSON.stringify(wanted[key]) !== JSON.stringify(base[key])) look[key] = wanted[key]
  // Nothing of its own, compared with the level below.
  function said(values) { return JSON.stringify(Object.keys(OPTIONS).map(function(k) { return LEGACY.indexOf(k) === -1 ? values[k] : 0 })) }
  if (scope !== "everywhere" && said(wanted) === said(fill(inherited))) look = {}

  if (scope === "everywhere") next.everywhere = look
  if (scope === "theme" || scope === "everywhere") {
    delete next.wallpapers[wallpaper]
    delete next.themes[theme]
  }
  if (scope === "theme" && theme && Object.keys(look).length) next.themes[theme] = look
  if (scope === "wallpaper" && wallpaper) {
    delete next.wallpapers[wallpaper]
    if (Object.keys(look).length) next.wallpapers[wallpaper] = look
  }
  return next
}

// "Words — Who", one per line.
function parseQuotes(text) {
  if (!text || text.length > MAX_FILE * 2) return []
  var out = []
  text.split("\n").forEach(function(line) {
    line = line.trim()
    if (!line || line.charAt(0) === "#" || line.length > 340 || out.length >= 5000) return
    var cut = line.lastIndexOf(" — ")
    out.push(cut > 0 ? { text: line.slice(0, cut).trim(), author: line.slice(cut + 3).trim() } : { text: line, author: "" })
  })
  return out
}

// Steps through the list in a mixed order, so neighbours in the file, often by
// one author, do not follow each other and nothing repeats until all were shown.
function quoteAt(quotes, number) {
  if (!quotes.length) return null
  var count = quotes.length
  var step = Math.max(1, Math.round(count * 0.382))
  function gcd(a, b) { return b ? gcd(b, a % b) : a }
  while (gcd(step, count) !== 1) step += 1
  var turn = ((Math.floor(number) % count) + count) % count
  return quotes[(turn * step) % count]
}

function dayNumber(date) {
  return Math.floor(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 86400000)
}

// World Meteorological Organization weather codes, as the forecast uses.
function condition(code) {
  if (code === 0 || code === 1) return "clear"
  if (code === 2) return "partly"
  if (code === 3) return "cloudy"
  if (code === 45 || code === 48) return "fog"
  if (code >= 51 && code <= 67) return "rain"
  if (code >= 71 && code <= 77 || code === 85 || code === 86) return "snow"
  if (code >= 80 && code <= 82) return "showers"
  if (code >= 95 && code <= 99) return "storm"
  return ""
}

var GLYPHS = { clear: "󰖙", night: "󰖔", partly: "󰖕", cloudy: "󰖐", fog: "󰖑", rain: "󰖗", showers: "󰖖", snow: "󰖘", storm: "󰖓" }

function parseWeather(text, nowMs) {
  var raw = null
  try { if (text && text.length < 2000) raw = JSON.parse(text) } catch (e) {}
  if (!raw || typeof raw.temperature !== "number" || !isFinite(raw.temperature) || Math.abs(raw.temperature) > 150) return null
  if (typeof raw.at !== "number" || nowMs / 1000 - raw.at > 3 * 3600 || raw.at - nowMs / 1000 > 600) return null
  var name = condition(raw.code)
  if (!name) return null
  return { temperature: Math.round(raw.temperature), unit: raw.unit === "C" ? "C" : "F", condition: name,
           glyph: GLYPHS[name === "clear" && raw.night === true ? "night" : name] }
}

function cap(text, length) {
  var clean = String(text || "").replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2066-\u2069]/g, " ").trim()
  return clean.length > length ? clean.slice(0, length - 1) + "…" : clean
}

// Covers are shown only from files already on this computer.
function localArt(url) {
  var text = String(url || "")
  return text.length < 1024 && /^file:\/\/\/(tmp|home|run\/user|var\/tmp)\//.test(text) && text.indexOf("..") === -1 ? text : ""
}

function localPicture(path) {
  var text = String(path || "")
  return /^\/.+\.(png|jpe?g|webp|bmp)$/i.test(text) ? text : ""
}

function localWallpaper(path) {
  var text = String(path || "")
  return text.length <= 1024 && /^\/[^\u0000-\u001f]+\.(png|jpe?g|webp|bmp|gif|mp4|m4v|mov|webm|mkv|avi)$/i.test(text) ? text : ""
}

// The password field must always be whole and on screen, whatever a layout asks.
function place(wanted, size, room, fallback) {
  var spot = typeof wanted === "number" && isFinite(wanted) ? wanted : fallback
  return Math.round(Math.max(0, Math.min(room - size, spot)))
}

// ---- Looks the user keeps: names and looks, nothing else ----

function parseMine(text) {
  var raw = null
  try { if (text && text.length <= MAX_FILE * 2) raw = JSON.parse(text) } catch (e) {}
  if (!isObject(raw) || !Array.isArray(raw.looks)) return []
  return raw.looks.filter(function(m) { return isObject(m) && typeof m.name === "string" && isObject(m.look) }).slice(0, 200)
    .map(function(m) { return { name: cap(m.name.replace(/[\u0000-\u001f]/g, ""), 40), look: clean(m.look) } })
}
// Screensavers kept under a name, in the same file.
function parseMineSavers(text) {
  var raw = null
  try { if (text && text.length <= MAX_FILE * 2) raw = JSON.parse(text) } catch (e) {}
  if (!isObject(raw) || !Array.isArray(raw.savers)) return []
  return raw.savers.filter(function(m) { return isObject(m) && typeof m.name === "string" && isObject(m.saver) }).slice(0, 200)
    .map(function(m) { return { name: cap(m.name.replace(/[\u0000-\u001f]/g, ""), 40), saver: cleanSaver(m.saver) } })
}

// How much of the day, week, month or year is over, from 0 to 1.
function passed(what, now, firstDay) {
  var y = now.getFullYear(), m = now.getMonth(), d = now.getDate()
  if (what === "week") d -= (now.getDay() - firstDay + 7) % 7
  var from = what === "year" ? new Date(y, 0, 1) : what === "month" ? new Date(y, m, 1) : new Date(y, m, d)
  var to = what === "year" ? new Date(y + 1, 0, 1) : what === "month" ? new Date(y, m + 1, 1) : new Date(y, m, d + (what === "week" ? 7 : 1))
  return Math.max(0, Math.min(1, (now - from) / (to - from)))
}

// Eleven letters to a row, ten rows. Each word is where it starts, and its length.
var LETTERS = "ITLISASTIMEACQUARTERDCTWENTYFIVEXHALFBTENFTOPASTERUNINEONESIXTHREEFOURFIVETWOEIGHTELEVENSEVENTWELVETENSEOCLOCK"
var MINUTE_WORDS = { a: [11, 1], quarter: [13, 7], twenty: [22, 6], five: [28, 4], half: [33, 4], ten: [38, 3], to: [42, 2], past: [44, 4] }
var HOUR_WORDS = { 1: [55, 3], 2: [74, 3], 3: [61, 5], 4: [66, 4], 5: [70, 4], 6: [58, 3], 7: [88, 5], 8: [77, 5], 9: [51, 4], 10: [99, 3], 11: [82, 6], 12: [93, 6] }
function lettersLit(part, hour) {
  var out = {}
  function light(word, how) { for (var i = 0; i < word[1]; i++) out[word[0] + i] = how }
  light([0, 2], 1); light([3, 2], 1)
  ;({ 0: [], 5: ["five", "past"], 10: ["ten", "past"], 15: ["a", "quarter", "past"], 20: ["twenty", "past"], 25: ["twenty", "five", "past"], 30: ["half", "past"],
     35: ["twenty", "five", "to"], 40: ["twenty", "to"], 45: ["a", "quarter", "to"], 50: ["ten", "to"], 55: ["five", "to"] })[part].forEach(function(w) { light(MINUTE_WORDS[w], 1) })
  light(HOUR_WORDS[hour], 2)
  if (part === 0) light([104, 6], 1)
  return out
}
