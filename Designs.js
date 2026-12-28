.pragma library
// The designs, as plain data. A design lists what is on the screen and where;
// Stage.qml draws it. Nothing in one can run, name a file or see a password.
//
// Sizes and places are in hundredths of the screen's height. `at` is the edge or
// corner a piece holds on to, and x and y how far from there. `span` is the least
// width, in the same measure, that everything needs: a narrower screen shrinks it.

var PLACES = ["top-left", "top-center", "top-right", "middle-left", "middle-center", "middle-right",
              "bottom-left", "bottom-center", "bottom-right"]

// The typefaces that come along. `axes` is what a variable one is set to, `size`
// the size it is cut for (its opsz), `weight` what suits it on a large clock, and
// `grow` evens out how large it looks: a wide one is drawn a little smaller.
var FACES = {
  sans: { family: "Google Sans Flex", axes: { wdth: 100, ROND: 0 }, size: [6, 144], weights: true, weight: 400 },
  round: { family: "Google Sans Flex", axes: { wdth: 100, ROND: 100 }, size: [6, 144], weights: true, weight: 600 },
  tall: { family: "Google Sans Flex", axes: { wdth: 25, ROND: 0 }, size: [6, 144], weights: true, weight: 600, grow: 1.14 },
  wide: { family: "Unbounded", weights: true, weight: 400, grow: 0.8 },
  poster: { family: "Bricolage Grotesque", axes: { wdth: 78 }, size: [12, 96], weights: true, weight: 750 },
  serif: { family: "Instrument Serif", weight: 400 },
  didone: { family: "Bodoni Moda", size: [6, 22], weights: true, weight: 450 },
  soft: { family: "Fraunces", axes: { SOFT: 100, WONK: 0 }, size: [9, 144], weights: true, weight: 350 },
  bold: { family: "Gloock", weight: 400 },
  // For one clock each, and not to choose.
  flap: { family: "Google Sans Flex", axes: { wdth: 62, ROND: 0 }, size: [6, 144], weights: true, weight: 700 },
  neon: { family: "Tilt Neon", weight: 400 }
}
var CHOICES = ["sans", "round", "tall", "wide", "poster", "serif", "didone", "soft", "bold"]
var FONTS = { theme: true, sans: true, round: true, tall: true, wide: true, poster: true, serif: true, didone: true, soft: true, bold: true, flap: true, neon: true }
var BEFORE = { "Outfit": "sans", "Big Shoulders": "tall" }
// A face by its name here ("tall"), as it is saved ("@tall"), or any font of this
// PC by its family. Empty is the theme's own.
function face(name) {
  var id = String(name || "").replace(/^@/, "")
  id = Object.prototype.hasOwnProperty.call(BEFORE, id) ? BEFORE[id] : id
  if (Object.prototype.hasOwnProperty.call(FACES, id)) return FACES[id]
  return { family: id === "theme" ? "" : id, weight: 0 }
}
var FILES = { "Google Sans Flex": "GoogleSansFlex", "Unbounded": "Unbounded", "Bricolage Grotesque": "Bricolage", "Bodoni Moda": "BodoniModa",
  "Fraunces": "Fraunces", "Gloock": "Gloock", "Tilt Neon": "TiltNeon", "Instrument Serif": "InstrumentSerif-Regular" }
// Which of the files a design needs. The rest stay unread, for a quick first frame.
function files(design, font) {
  var out = {}
  design.pieces.concat([{ font: "sans" }]).forEach(function(p) { var file = FILES[face(p.family || font || p.font).family]; if (file) out[file] = true })
  if (out["InstrumentSerif-Regular"]) out["InstrumentSerif-Italic"] = true
  return out
}
// What a variable face is set to for a weight and a size on the screen.
function axes(face, weight, pixels) {
  var out = {}
  for (var k in face.axes || {}) out[k] = face.axes[k]
  if (face.weights) out.wght = Math.max(face.family === "Bodoni Moda" ? 400 : face.family === "Unbounded" || face.family === "Bricolage Grotesque" ? 200 : 100, Math.min(face.family === "Bricolage Grotesque" ? 800 : 900, weight))
  if (face.size) out.opsz = Math.max(face.size[0], Math.min(face.size[1], Math.round(pixels * 0.75)))
  return out
}
var COLORS = ["ink", "accent", "soft", "urgent", "warning", "white", "black", "red", "orange", "yellow", "green", "cyan", "blue", "magenta"]
// The first of the list are the ones to recommend, best first: one strong idea
// each, that leaves the picture its place. Plain and busy ones come after.

var CLOCKS = ["digital", "split", "stacked", "ring", "flip", "analog", "tubes", "neon", "dots", "letters", "binary", "words", "cutout", "liquid", "hours", "minutes"]
var KINDS = {
  glass: { w: [2, 240, 40], h: [2, 100, 20], round: [0, 20, 2.4] },
  // Solid, in the theme's background color; no width or height is all of it.
  panel: { w: [0, 240, 40], h: [0, 100, 20], round: [0, 20, 0], strength: [0, 100, 86] },
  rule: { w: [0.05, 200, 20], h: [0.05, 100, 0.15] },
  clock: { size: [2, 110, 20], style: CLOCKS },
  date: { size: [1, 60, 3], show: ["long", "short", "weekday", "day", "month", "monthday", "numbers", "iso"] },
  greeting: { size: [1, 20, 4] },
  weather: { size: [1, 20, 5] },
  quote: { size: [1, 10, 2.6], w: [10, 120, 60] },
  message: { size: [1, 30, 3], w: [10, 160, 90] },
  photo: { size: [4, 40, 14] },
  music: { size: [1, 12, 2.6] },
  calendar: { size: [1, 8, 2.4] },
  progress: { size: [1, 8, 2.2], w: [10, 160, 60], of: ["day", "week", "month", "year"] }
}
var SCENES = ["wallpaper", "horizon", "city", "space", "sunset", "tide", "grid", "glow", "plain"]
var SHADES = ["none", "left", "right", "bottom", "top"]
var BOXES = ["glass", "pill", "frame", "solid", "underline", "dots", "hidden", "terminal", "stock"]

// Where a piece goes that the design did not have, before it finds a free spot.
var EXTRAS = {
  clock: { kind: "clock", at: "top-center", x: 0, y: 12, size: 20, font: "sans", weight: 500, shadow: 40 },
  date: { kind: "date", show: "long", at: "top-center", x: 0, y: 8, size: 3, font: "sans", shadow: 40 },
  greeting: { kind: "greeting", at: "top-left", x: 8, y: 8, size: 3.6, font: "sans", weight: 500, shadow: 40 },
  weather: { kind: "weather", at: "top-right", x: -8, y: 8, size: 4.4, font: "sans", weight: 500, shadow: 40 },
  quote: { kind: "quote", at: "bottom-center", x: 0, y: -7, w: 70, size: 2.4, font: "sans", shadow: 50 },
  message: { kind: "message", at: "top-center", x: 0, y: 8, size: 3, w: 90, font: "sans", weight: 500, shadow: 40 },
  photo: { kind: "photo", at: "top-center", x: 0, y: 10, size: 16 },
  music: { kind: "music", at: "bottom-left", x: 8, y: -8, size: 2.5, font: "sans", shadow: 40 },
  calendar: { kind: "calendar", at: "middle-left", x: 8, y: 0, size: 2.3, font: "sans", card: true },
  progress: { kind: "progress", at: "bottom-center", x: 0, y: -7, w: 70, size: 2.2, font: "sans", shadow: 40 }
}

var LIST = [
  { id: "cutout", name: "Cutout", about: "The time cut out of a dark sheet, your picture moving behind it",
    scene: "wallpaper", shade: "none", span: 178,
    box: { style: "hidden", at: "bottom-center", x: 0, y: -7, w: 46, h: 7 },
    pieces: [
      { kind: "clock", style: "cutout", at: "middle-center", x: 0, y: -5, size: 84, font: "tall", weight: 700 },
      { kind: "date", show: "long", at: "bottom-center", x: 0, y: -13, size: 3.6, font: "sans", weight: 500 }
    ] },
  { id: "tall", name: "Tall", about: "The hour over the minutes, as tall as the screen allows",
    scene: "wallpaper", shade: "left", span: 120,
    box: { style: "underline", at: "bottom-left", x: 8, y: -9, w: 44, h: 7 },
    pieces: [
      { kind: "clock", style: "stacked", at: "middle-right", x: -8, y: 0, size: 50, font: "tall", weight: 600 },
      { kind: "greeting", at: "bottom-left", x: 8, y: -25, size: 5.4, font: "sans", weight: 500 },
      { kind: "date", show: "long", at: "bottom-left", x: 8, y: -20, size: 3.2, font: "sans", weight: 400, color: "soft" }
    ] },
  { id: "glass", name: "Liquid glass", about: "Large digits of clear glass over your picture",
    scene: "wallpaper", shade: "none", span: 150,
    box: { style: "glass", at: "bottom-center", x: 0, y: -8, w: 44, h: 7, round: 3.5 },
    pieces: [
      { kind: "clock", style: "liquid", at: "top-center", x: 0, y: 14, size: 48, font: "round", weight: 600 },
      { kind: "date", show: "long", at: "top-center", x: 0, y: 7.6, size: 4, font: "sans", weight: 600, shadow: 100 }
    ] },
  { id: "duo", name: "Bookends", about: "The hour on one side, the minutes on the other, your picture between them",
    scene: "wallpaper", shade: "none", span: 150,
    box: { style: "hidden", at: "bottom-center", x: 0, y: -7, w: 46, h: 7 },
    pieces: [
      { kind: "clock", style: "hours", at: "middle-left", x: 8, y: 0, size: 60, font: "tall", weight: 600, shadow: 40 },
      { kind: "clock", style: "minutes", at: "middle-right", x: -8, y: 0, size: 60, font: "tall", weight: 600, shadow: 40 },
      { kind: "date", show: "long", at: "bottom-left", x: 8, y: -9, size: 3.4, font: "sans", weight: 500, shadow: 60 }
    ] },
  { id: "space", name: "Ringed planet", about: "A slow turn around a planet in your theme's colors",
    scene: "space", shade: "none", span: 120,
    box: { style: "underline", at: "bottom-left", x: 9, y: -10, w: 42, h: 7 },
    pieces: [
      { kind: "clock", at: "middle-left", x: 9, y: -8, size: 27, font: "wide", weight: 300 },
      { kind: "date", show: "long", at: "middle-left", x: 9, y: 8, size: 3.4, font: "sans", weight: 400, color: "soft" }
    ] },
  { id: "magazine", name: "Magazine", about: "The day as a headline, with a quote for a story",
    scene: "wallpaper", shade: "bottom", span: 130,
    box: { style: "underline", at: "bottom-right", x: -8, y: -9, w: 40, h: 7 },
    pieces: [
      { kind: "rule", at: "top-left", x: 8, y: 13.5, w: 0, h: 0.15 },
      { kind: "message", text: "{date}", at: "top-left", x: 8, y: 7.5, size: 3.6, w: 90, font: "serif", align: "left" },
      { kind: "clock", at: "top-right", x: -8, y: 6.4, size: 5.4, font: "serif" },
      { kind: "date", show: "weekday", at: "bottom-left", x: 7.4, y: -29, size: 31, font: "serif", italic: true },
      { kind: "quote", at: "bottom-left", x: 8, y: -9, w: 72, size: 3.6, font: "serif", align: "left" }
    ] },
  { id: "city", name: "Night city", about: "Windows come on and go out across the water",
    scene: "city", shade: "none", span: 80,
    box: { style: "glass", at: "bottom-center", x: 0, y: -8, w: 42, h: 6.6 },
    pieces: [
      { kind: "clock", style: "neon", at: "top-center", x: 0, y: 9, size: 27, font: "neon", weight: 400 },
      { kind: "date", show: "long", at: "top-center", x: 0, y: 34, size: 3.2, font: "sans", weight: 500, shadow: 60 }
    ] },
  { id: "sunset", name: "Sunset drive", about: "A striped sun over a glowing road to the horizon",
    scene: "sunset", shade: "none", span: 100,
    box: { style: "glass", at: "bottom-center", x: 0, y: -10, w: 44, h: 6.8 },
    pieces: [
      { kind: "clock", style: "neon", at: "top-center", x: 0, y: 5, size: 19, font: "neon", weight: 400 },
      { kind: "date", show: "long", at: "bottom-center", x: 0, y: -20.5, size: 3, font: "sans", weight: 500, caps: true, spacing: 14, color: "white" }
    ] },
  { id: "horizon", name: "Horizon", about: "Hills under a sun and moon that follow the hour",
    scene: "horizon", shade: "none", span: 145,
    box: { style: "underline", at: "bottom-right", x: -8, y: -10, w: 42, h: 7 },
    pieces: [
      { kind: "clock", at: "bottom-left", x: 8, y: -16, size: 34, font: "sans", weight: 250 },
      { kind: "date", show: "long", at: "bottom-left", x: 8, y: -9, size: 3.4, font: "sans", weight: 450 }
    ] },
  { id: "neon", name: "Neon sign", about: "A glowing sign over your own picture",
    scene: "wallpaper", shade: "none", span: 100,
    box: { style: "glass", at: "middle-center", x: 0, y: 29, w: 44, h: 6.8 },
    pieces: [
      { kind: "clock", style: "neon", at: "middle-center", x: 0, y: -8, size: 46, font: "neon", weight: 400 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 16, size: 3.6, font: "sans", weight: 500, shadow: 60 }
    ] },
  { id: "tubes", name: "Tubes", about: "Digits glowing inside glass tubes",
    scene: "glow", shade: "none", span: 100,
    box: { style: "hidden", at: "middle-center", x: 0, y: 30, w: 50, h: 7 },
    pieces: [
      { kind: "clock", style: "tubes", at: "middle-center", x: 0, y: -8, size: 31, font: "sans", weight: 300 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 22, size: 3.2, font: "sans", weight: 400, color: "soft" }
    ] },
  { id: "poster", name: "Day poster", about: "Today's number, as large as it goes",
    scene: "wallpaper", shade: "left", span: 130,
    box: { style: "underline", at: "bottom-right", x: -8, y: -9, w: 40, h: 7 },
    pieces: [
      { kind: "date", show: "day", at: "middle-left", x: 7.4, y: -7, size: 60, font: "tall", weight: 650 },
      { kind: "date", show: "weekday", at: "bottom-left", x: 8, y: -9, size: 7, font: "tall", weight: 700, caps: true, color: "accent" },
      { kind: "clock", at: "top-right", x: -8, y: 8, size: 9, font: "tall", weight: 500, shadow: 40 }
    ] },
  { id: "glide", name: "Corner", about: "Small and quiet, so the picture is the point",
    scene: "wallpaper", shade: "bottom", span: 100,
    box: { style: "hidden", at: "bottom-center", x: 0, y: -8, w: 42, h: 7 },
    pieces: [
      { kind: "clock", at: "bottom-left", x: 6, y: -14, size: 21, font: "sans", weight: 500, shadow: 40 },
      { kind: "date", show: "long", at: "bottom-left", x: 6, y: -8, size: 3.4, font: "sans", weight: 500, shadow: 40 }
    ] },
  { id: "flip", name: "Flip clock", about: "Station cards that turn over each minute",
    scene: "wallpaper", shade: "none", span: 130,
    box: { style: "pill", at: "middle-center", x: 0, y: 34, w: 44, h: 7 },
    pieces: [
      { kind: "clock", style: "flip", at: "middle-center", x: 0, y: -8, size: 38, font: "flap", weight: 600 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 21, size: 3.4, font: "sans", weight: 500, shadow: 70 }
    ] },
  { id: "spoken", name: "Spoken", about: "The time as you would say it",
    scene: "wallpaper", shade: "left", span: 130,
    box: { style: "underline", at: "bottom-left", x: 8, y: -9, w: 42, h: 7 },
    pieces: [
      { kind: "clock", style: "words", at: "middle-left", x: 8, y: -6, size: 50, font: "serif" },
      { kind: "date", show: "long", at: "top-left", x: 8, y: 8, size: 3.6, font: "serif", shadow: 40 }
    ] },
  { id: "cinema", name: "Cinema", about: "Black bars, a subtitle, and your picture as the film", old: true,
    scene: "wallpaper", shade: "none", span: 120,
    box: { style: "hidden", at: "bottom-right", x: -8, y: -3.4, w: 38, h: 6, ink: "white" },
    pieces: [
      { kind: "panel", part: "cards", at: "top-left", x: 0, y: 0, w: 0, h: 13, strength: 100, color: "black" },
      { kind: "panel", part: "cards", at: "bottom-left", x: 0, y: 0, w: 0, h: 13, strength: 100, color: "black" },
      { kind: "clock", at: "bottom-left", x: 8, y: -4, size: 6.4, font: "sans", weight: 500, color: "white" },
      { kind: "date", show: "long", at: "top-left", x: 8, y: 5, size: 3, font: "sans", color: "white" },
      { kind: "quote", at: "bottom-center", x: 0, y: -16, w: 84, size: 3, font: "sans", weight: 600, color: "white", shadow: 90 }
    ] },
  { id: "halo", name: "Halo", about: "A ring around the time that turns as you type", old: true,
    scene: "wallpaper", shade: "none", span: 80,
    box: { style: "hidden", at: "middle-center", x: 0, y: 35, w: 50, h: 7 },
    pieces: [
      { kind: "clock", style: "ring", at: "middle-center", x: 0, y: -8, size: 17, font: "sans", weight: 400 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 8, size: 2.9, font: "sans", weight: 400, color: "soft" }
    ] },
  { id: "letters", name: "Word grid", about: "The time spelled out in a grid of letters", old: true,
    scene: "wallpaper", shade: "none", span: 90,
    box: { style: "hidden", at: "bottom-center", x: 0, y: -6, w: 44, h: 7 },
    pieces: [
      { kind: "clock", style: "letters", at: "middle-center", x: 0, y: -2, size: 29, font: "sans", weight: 500 }
    ] },
  { id: "side", name: "Side panel", about: "A glass panel at one side, the picture clear beside it",
    scene: "wallpaper", shade: "none", span: 100,
    box: { style: "pill", at: "middle-right", x: -9, y: 20, w: 40, h: 7 },
    pieces: [
      { kind: "glass", part: "cards", at: "middle-right", x: -3, y: 0, w: 52, h: 94, round: 3 },
      { kind: "photo", mid: true, at: "middle-right", x: -29, y: -27, size: 15 },
      { kind: "clock", mid: true, at: "middle-right", x: -29, y: -7, size: 16, font: "sans", weight: 500 },
      { kind: "date", show: "long", mid: true, at: "middle-right", x: -29, y: 4.5, size: 3, font: "sans", color: "soft" },
      { kind: "weather", mid: true, at: "middle-right", x: -29, y: 37, size: 3.4, font: "sans", weight: 500 }
    ] },
  { id: "hush", name: "Hush", about: "Nothing but the time until you type",
    scene: "wallpaper", shade: "none", span: 80,
    box: { style: "hidden", at: "bottom-center", x: 0, y: -9, w: 46, h: 7 },
    pieces: [
      { kind: "clock", at: "middle-center", x: 0, y: -4, size: 31, font: "sans", weight: 300, shadow: 40 }
    ] },

  // ---- More ----

  { id: "blueprint", name: "Blueprint", about: "Drawn on graph paper in fine lines", old: true,
    scene: "grid", shade: "none", span: 120,
    box: { style: "frame", at: "bottom-left", x: 10, y: -12, w: 44, h: 7 },
    pieces: [
      { kind: "clock", at: "middle-left", x: 10, y: -6, size: 32, font: "tall", weight: 200 },
      { kind: "date", show: "iso", at: "top-left", x: 10, y: 11, size: 2.6, spacing: 16, color: "accent" },
      { kind: "message", text: "FIG. 1 — THE PRESENT MOMENT", at: "top-right", x: -10, y: 11, size: 2, w: 70, align: "right", spacing: 12, color: "soft" }
    ] },
  { id: "terminal", name: "Terminal", about: "A console login, for those who live in one", old: true,
    scene: "plain", shade: "none", span: 120,
    box: { style: "terminal", at: "top-left", x: 24.5, y: 24.2, w: 60, h: 5 },
    pieces: [
      { kind: "message", text: "Omarchy Linux · {date} · {time}", at: "top-left", x: 7, y: 8, size: 2.5, w: 150, align: "left", color: "soft" },
      { kind: "rule", at: "top-left", x: 7, y: 14, w: 0, h: 0.12 },
      { kind: "message", part: "login", text: "login: {user}", at: "top-left", x: 7, y: 19, size: 2.5, w: 100, align: "left" },
      { kind: "message", part: "login", text: "password:", at: "top-left", x: 7, y: 25, size: 2.5, w: 30, align: "left" },
      { kind: "clock", style: "dots", at: "bottom-right", x: -7, y: -8, size: 9 }
    ] },
  { id: "dots", name: "Dot board", about: "The time in lights, like a departure board", old: true,
    scene: "plain", shade: "none", span: 120,
    box: { style: "frame", at: "middle-center", x: 0, y: 30, w: 44, h: 6.8 },
    pieces: [
      { kind: "clock", style: "dots", at: "middle-center", x: 0, y: -7, size: 30 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 17, size: 2.7, caps: true, spacing: 18, color: "soft" }
    ] },

  // ---- No longer offered; a look saved with one still works ----

  { id: "dial", name: "Watch face", about: "A large dial with plain hands", old: true,
    scene: "wallpaper", shade: "none", span: 90,
    box: { style: "pill", at: "bottom-center", x: 0, y: -8, w: 42, h: 6.8 },
    pieces: [
      { kind: "clock", style: "analog", at: "middle-center", x: 0, y: -10, size: 40 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 29, size: 3.2, font: "sans", weight: 500, shadow: 70 }
    ] },
  { id: "tiles", name: "Tiles", about: "Time, date, weather and a quote on frosted glass", old: true,
    scene: "wallpaper", shade: "none", span: 108,
    box: { style: "glass", at: "middle-center", x: 0, y: 28, w: 94, h: 8 },
    pieces: [
      { kind: "glass", part: "clock", at: "middle-center", x: -17, y: -16, w: 60, h: 32 },
      { kind: "clock", at: "middle-center", x: -17, y: -16, size: 20.5, font: "sans", weight: 500 },
      { kind: "glass", part: "date", at: "middle-center", x: 31, y: -16, w: 32, h: 32 },
      { kind: "date", show: "weekday", at: "middle-center", x: 31, y: -26, size: 3.2, font: "sans", weight: 500, color: "accent" },
      { kind: "date", show: "day", at: "middle-center", x: 31, y: -15.5, size: 16, font: "sans", weight: 500 },
      { kind: "date", show: "month", at: "middle-center", x: 31, y: -5, size: 3.2, font: "sans", weight: 400, color: "soft" },
      { kind: "glass", part: "weather", at: "middle-center", x: -34, y: 12, w: 26, h: 20 },
      { kind: "weather", at: "middle-center", x: -34, y: 12, size: 6, font: "sans", weight: 500 },
      { kind: "glass", part: "quote", at: "middle-center", x: 14, y: 12, w: 66, h: 20 },
      { kind: "quote", at: "middle-center", x: 14, y: 12, w: 58, size: 2.7, font: "sans", weight: 400 }
    ] },
  { id: "postcard", name: "Postcard", about: "Your photo, the time and a hello on one glass card", old: true,
    scene: "wallpaper", shade: "none", span: 70,
    box: { style: "pill", at: "middle-center", x: 0, y: 25, w: 42, h: 6.8 },
    pieces: [
      { kind: "glass", part: "cards", at: "middle-center", x: 0, y: 0, w: 58, h: 76, round: 4 },
      { kind: "photo", at: "middle-center", x: 0, y: -23, size: 17 },
      { kind: "clock", at: "middle-center", x: 0, y: -4, size: 15, font: "sans", weight: 500 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 6.5, size: 2.9, font: "sans", color: "soft" },
      { kind: "greeting", at: "middle-center", x: 0, y: 14.5, size: 3, font: "sans", weight: 500 }
    ] },
  { id: "planner", name: "Planner", about: "The month beside the time, with today marked", old: true,
    scene: "wallpaper", shade: "none", span: 125,
    box: { style: "pill", at: "middle-center", x: 28, y: 19, w: 50, h: 7 },
    pieces: [
      { kind: "calendar", at: "middle-center", x: -31, y: 0, size: 2.7, font: "sans", weight: 500, card: true },
      { kind: "clock", at: "middle-center", x: 28, y: -13, size: 22, font: "sans", weight: 500, shadow: 40 },
      { kind: "date", show: "weekday", at: "middle-center", x: 28, y: 4.5, size: 4.2, font: "sans", weight: 500, shadow: 40 }
    ] },
  { id: "tide", name: "Tide", about: "Slow waves in your theme's colors", old: true,
    scene: "tide", shade: "none", span: 90,
    box: { style: "pill", at: "middle-center", x: 0, y: 12, w: 42, h: 6.8 },
    pieces: [
      { kind: "clock", at: "middle-center", x: 0, y: -20, size: 27, font: "sans", weight: 300 },
      { kind: "greeting", at: "middle-center", x: 0, y: -37, size: 3.6, font: "sans", color: "soft" }
    ] },
  { id: "island", name: "Island", about: "One small pill at the top, the picture untouched", old: true,
    scene: "wallpaper", shade: "none", span: 120,
    box: { style: "glass", at: "bottom-center", x: 0, y: -6, w: 44, h: 7, round: 3.5 },
    pieces: [
      { kind: "glass", part: "clock", at: "top-center", x: 0, y: 4, w: 74, h: 8, round: 4 },
      { kind: "date", show: "long", part: "clock", at: "top-center", x: 11, y: 6.4, size: 2.5, font: "sans" },
      { kind: "clock", at: "top-center", x: -25, y: 6, size: 4.2, font: "sans", weight: 600 }
    ] },
  { id: "studio", name: "Listening", about: "What is playing, and the time", old: true,
    scene: "wallpaper", shade: "none", span: 100,
    box: { style: "pill", at: "bottom-center", x: 0, y: -9, w: 42, h: 6.8 },
    pieces: [
      { kind: "clock", at: "top-center", x: 0, y: 14, size: 22, font: "sans", weight: 300, shadow: 40 },
      { kind: "date", show: "long", at: "top-center", x: 0, y: 37, size: 2.8, font: "sans", color: "soft", shadow: 40 },
      { kind: "music", at: "middle-center", x: 0, y: 11, size: 4.4, font: "sans", weight: 500, shadow: 40 }
    ] },
  { id: "dayline", name: "Day line", about: "How much of today has passed", old: true,
    scene: "wallpaper", shade: "none", span: 125,
    box: { style: "hidden", at: "middle-center", x: 0, y: 26, w: 50, h: 7 },
    pieces: [
      { kind: "clock", style: "split", at: "middle-center", x: 0, y: -14, size: 27, font: "tall", weight: 700, shadow: 40 },
      { kind: "progress", of: "day", at: "middle-center", x: 0, y: 10, w: 110, size: 2.4, font: "sans", weight: 500, shadow: 40 }
    ] },
  { id: "binary", name: "Binary", about: "Hours and minutes as columns of lit dots", old: true,
    scene: "plain", shade: "none", span: 80,
    box: { style: "frame", at: "middle-center", x: 0, y: 32, w: 42, h: 6.8 },
    pieces: [
      { kind: "clock", style: "binary", at: "middle-center", x: 0, y: -8, size: 26 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 18, size: 2.5, color: "soft" }
    ] },
  { id: "big", name: "Big Clock", about: "A big clock, with the password below", old: true,
    scene: "wallpaper", shade: "none", span: 110,
    box: { style: "stock", at: "middle-center", x: 0, y: 16, w: 35, h: 6.2 },
    pieces: [
      { kind: "clock", at: "middle-center", x: 0, y: -13, size: 27, weight: 600, shadow: 70 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: 5.5, size: 2.2, shadow: 70 },
      { kind: "quote", at: "bottom-center", x: 0, y: -8, w: 83, size: 1.9, italic: true, shadow: 70 }
    ] },
  { id: "classic", name: "Classic", about: "Clock, password and quote, in the middle", old: true,
    scene: "wallpaper", shade: "none", span: 80,
    box: { style: "stock", at: "middle-center", x: 0, y: 6, w: 35, h: 6.2 },
    pieces: [
      { kind: "clock", at: "middle-center", x: 0, y: -12, size: 10, weight: 600, shadow: 70 },
      { kind: "date", show: "long", at: "middle-center", x: 0, y: -3.5, size: 2.1, shadow: 70 },
      { kind: "quote", at: "middle-center", x: 0, y: 17, w: 64, size: 1.8, italic: true, shadow: 70 }
    ] },
  { id: "minimal", name: "Minimal", about: "One line of time and date under the password", old: true,
    scene: "wallpaper", shade: "bottom", span: 80,
    box: { style: "stock", at: "bottom-center", x: 0, y: -13, w: 35, h: 6.2 },
    pieces: [
      { kind: "clock", at: "bottom-center", x: -13, y: -8.2, size: 2.4, weight: 700, color: "accent" },
      { kind: "date", show: "long", at: "bottom-center", x: 5, y: -8, size: 2.1 }
    ] },
  { id: "frame", name: "Frame", about: "The picture in a mat, the details beneath it", old: true,
    scene: "wallpaper", shade: "none", span: 160,
    box: { style: "stock", at: "bottom-center", x: 0, y: -5.4, w: 35, h: 6.2 },
    pieces: [
      { kind: "panel", part: "cards", at: "top-left", x: 0, y: 0, w: 0, h: 3.2, strength: 100 },
      { kind: "panel", part: "cards", at: "top-left", x: 0, y: 0, w: 3.2, h: 0, strength: 100 },
      { kind: "panel", part: "cards", at: "top-right", x: 0, y: 0, w: 3.2, h: 0, strength: 100 },
      { kind: "panel", part: "cards", at: "bottom-left", x: 0, y: 0, w: 0, h: 17, strength: 100 },
      { kind: "clock", at: "bottom-left", x: 5, y: -5.4, size: 8, weight: 600 },
      { kind: "date", show: "long", at: "bottom-left", x: 33, y: -7.4, size: 1.9, color: "soft" },
      { kind: "quote", at: "bottom-right", x: -5, y: -5, w: 46, size: 1.6, italic: true, align: "right" }
    ] },
  { id: "dock", name: "Dock", about: "Everything in one bar along the bottom", old: true,
    scene: "wallpaper", shade: "none", span: 150,
    box: { style: "stock", at: "bottom-center", x: 0, y: -1.8, w: 35, h: 6.2 },
    pieces: [
      { kind: "panel", part: "cards", at: "bottom-left", x: 0, y: 0, w: 0, h: 9.8 },
      { kind: "clock", at: "bottom-left", x: 3, y: -2.2, size: 5.8, weight: 600 },
      { kind: "date", show: "long", at: "bottom-left", x: 24, y: -3.8, size: 1.8 },
      { kind: "quote", at: "bottom-right", x: -3, y: -2, w: 44, size: 1.4, italic: true, align: "right" }
    ] }
]

function object(v) { return !!v && typeof v === "object" && !Array.isArray(v) }
function number(v, range) { return typeof v === "number" && isFinite(v) ? Math.max(range[0], Math.min(range[1], v)) : range[2] }
function among(v, list) { return list.indexOf(v) !== -1 ? v : list[0] }
function words(v, most) {
  return typeof v === "string" ? v.replace(/[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028-\u202e\u2066-\u2069<>&]/g, "").trim().slice(0, most) : ""
}

// A design from a file, with everything unknown dropped and every number kept
// within bounds. Null when it is not a design at all.
function clean(raw) {
  if (!object(raw) || !/^[a-z0-9][a-z0-9-]{0,40}$/.test(String(raw.id)) || !Array.isArray(raw.pieces) || !object(raw.box)) return null
  function placed(from, out) {
    out.at = PLACES.indexOf(from.at) !== -1 ? from.at : "middle-center"
    out.x = number(from.x, [-200, 200, 0])
    out.y = number(from.y, [-100, 100, 0])
    return out
  }
  var out = { id: String(raw.id), name: words(raw.name, 24) || "Untitled", about: words(raw.about, 80),
    tags: (Array.isArray(raw.tags) ? raw.tags : []).map(function(t) { return words(t, 16) }).filter(Boolean).slice(0, 6),
    scene: among(raw.scene, SCENES), shade: among(raw.shade, SHADES), span: number(raw.span, [40, 240, 100]),
    box: placed(raw.box, { style: among(raw.box.style, BOXES), w: number(raw.box.w, [24, 120, 42]), h: number(raw.box.h, [5, 12, 7]), round: number(raw.box.round, [0, 6, -1]), ink: among(raw.box.ink, COLORS) }), pieces: [] }
  raw.pieces.slice(0, 40).forEach(function(p) {
    if (!object(p) || !Object.prototype.hasOwnProperty.call(KINDS, p.kind)) return
    var piece = placed(p, { kind: p.kind }), kind = KINDS[p.kind]
    for (var key in kind) piece[key] = typeof kind[key][0] === "number" ? number(p[key], kind[key]) : among(p[key], kind[key])
    // A rule or panel of no width runs from side to side.
    if (p.kind === "rule" && p.w === 0) piece.w = 0
    // Pieces of one part move together, and answer to the same choices.
    piece.part = /^[a-z]{2,12}$/.test(String(p.part || "")) ? String(p.part) : p.kind === "glass" || p.kind === "panel" ? "cards" : p.kind
    if (p.kind === "message") piece.text = words(p.text, 120)
    if (p.kind === "calendar") piece.card = p.card === true
    piece.font = Object.prototype.hasOwnProperty.call(FONTS, p.font) ? p.font : "theme"
    piece.weight = Math.round(number(p.weight, [100, 900, 400]))
    piece.italic = p.italic === true
    piece.color = among(p.color, COLORS)
    piece.painted = COLORS.indexOf(p.color) !== -1
    piece.caps = p.caps === true
    // Measured to its middle rather than its edge.
    piece.mid = p.mid === true
    piece.spacing = number(p.spacing, [-10, 50, 0])
    piece.shadow = number(p.shadow, [0, 100, 0])
    piece.opacity = number(p.opacity, [10, 100, 100])
    piece.align = p.align === "left" || p.align === "right" ? p.align : "center"
    out.pieces.push(piece)
  })
  return out
}

function find(id) {
  for (var i = 0; i < LIST.length; i++) if (LIST[i].id === id) return clean(LIST[i])
  return null
}

// One press that changes how the whole thing feels, whatever the design.
var MOODS = [
  { id: "clean", look: { strength: 100, effect: "none", vivid: 100, contrast: 100, tint: 0, vignette: 0 } },
  { id: "vivid", look: { strength: 100, effect: "none", vivid: 145, contrast: 112, tint: 0, vignette: 25 } },
  { id: "mono", look: { strength: 100, effect: "none", vivid: 0, contrast: 115, tint: 0, vignette: 35 } },
  { id: "winter", look: { strength: 100, effect: "snow", vivid: 80, contrast: 104, tint: 0, vignette: 30 } },
  { id: "dream", look: { strength: 100, effect: "fog", vivid: 110, contrast: 96, tint: 10, vignette: 20 } },
  { id: "midnight", look: { strength: 100, effect: "fireflies", vivid: 65, contrast: 108, tint: 0, vignette: 90 } }
]
function moodOf(values) {
  for (var i = 0; i < MOODS.length; i++) if (Object.keys(MOODS[i].look).every(function(k) { return MOODS[i].look[k] === values[k] })) return MOODS[i].id
  return ""
}

// How large each clock is by itself, the font it was drawn for, and how high it
// is for its size. A design that gets another clock makes room for it.
var FITS = {
  digital: [28, "sans", 400, 0.76], split: [30, "tall", 700, 0.76], stacked: [40, "tall", 600, 1.66], ring: [13, "sans", 400, 3.5], flip: [32, "flap", 600, 1.35],
  tubes: [26, "sans", 300, 1.45], neon: [36, "neon", 400, 0.76], dots: [28, "theme", 400, 1], letters: [21, "sans", 500, 2.6], words: [38, "serif", 400, 1.25],
  liquid: [44, "round", 600, 0.76], cutout: [84, "tall", 700, 0.76], hours: [60, "tall", 600, 0.76], minutes: [60, "tall", 600, 0.76], analog: [34, "sans", 400, 1.4], binary: [26, "theme", 400, 1]
}
function refit(out, style) {
  var clocks = out.pieces.filter(function(p) { return p.kind === "clock" }), c = clocks[0], fit = FITS[style]
  if (!c || c.style === style || !fit) return
  var paired = c.style === "hours", small = c.size < 12, was = c.size * FITS[c.style][3]
  // The word grid is a block of its own; beside a headline a clock stays small.
  if (small && style !== "cutout") return
  if (paired) out.pieces = out.pieces.filter(function(p) { return p !== clocks[1] })
  c.size = fit[0]; c.font = fit[1]; c.weight = fit[2]
  var more = c.size * fit[3] - (paired ? c.size * fit[3] : was), row = c.at.split("-")[0]
  if (style === "cutout" || paired) { c.at = "middle-center"; c.x = 0; c.y = -5 }
  if (style === "cutout") {
    // It takes the whole screen: one line of date and the password go below.
    var line = out.pieces.find(function(p) { return p.kind === "date" })
    out.pieces = out.pieces.filter(function(p) { return p === c || p === line })
    if (line) { line.show = "long"; line.at = "bottom-center"; line.x = 0; line.y = -13; line.size = 3.6; line.font = "sans"; line.weight = 500; line.italic = line.caps = false; line.color = "ink" }
    out.box.at = "bottom-center"; out.box.x = 0; out.box.y = -6
    out.shade = "none"
    out.span = Math.max(out.span, 178)
    return
  }
  // What stood above or below it in the same column still does.
  out.pieces.concat([out.box]).forEach(function(p) {
    if (p === c || p.at !== c.at || paired) return
    if (row === "top" && p.y > c.y) p.y += more
    else if (row === "bottom" && p.y < c.y) p.y -= more
    else if (row === "middle") p.y = p.y > c.y ? Math.min(42, p.y + more / 2) : Math.max(-46, p.y - more / 2)
  })
}

// The piece that is the design's one strong idea, as a place in hundredths of
// the screen's height. Null for one in the middle, which has no other side.
var WIDE = { digital: 2.3, split: 1.7, stacked: 0.93, ring: 3.5, flip: 2.9, tubes: 3, neon: 1.8, dots: 3, letters: 2.6, words: 2.1, liquid: 2.3, analog: 1.4, binary: 3 }
function headline(design) {
  var best = null, most = 0
  design.pieces.forEach(function(p) {
    if (p.kind !== "clock" && p.kind !== "date") return
    var clock = p.kind === "clock", h = p.size * (clock ? FITS[p.style][3] : 1)
    var w = p.size * (clock ? WIDE[p.style] || 2 : { weekday: 3, day: 1, month: 3 }[p.show] || 8)
    if (p.size >= 12 && w * h > most) { most = w * h; best = { at: p.at, x: p.x, y: p.y, w: w, h: h } }
  })
  return best && /left|right/.test(best.at) && !design.pieces.some(function(p) { return p.style === "hours" || p.style === "minutes" }) ? best : null
}
function side(design) { var h = headline(design); return h ? h.at.split("-")[1] : "" }
// Whether something was put on a spot of its own, which a mirror would not follow.
function moved(values) { var p = values.parts || {}; return Object.keys(p).some(function(k) { return !!p[k].at }) }
var OTHER = { left: "right", right: "left" }
function other(at) { return at.replace(/left|right/, function(s) { return OTHER[s] }) }
function turn(out) {
  out.pieces.concat([out.box]).forEach(function(p) {
    p.at = other(p.at)
    p.x = -p.x
    if (OTHER[p.align]) p.align = OTHER[p.align]
  })
  if (OTHER[out.shade]) out.shade = OTHER[out.shade]
}

// The design as changed by a look: LookModel.js has checked every value of it.
function compose(values, turned) {
  var out = find(values.design) || find("tall"), parts = values.parts || {}
  if (values.scene && values.scene !== "auto") out.scene = values.scene
  if (parts.clock && parts.clock.style) refit(out, parts.clock.style)
  if (turned) turn(out)
  if (values.shade && values.shade !== "auto") out.shade = values.shade
  var box = parts.box || {}
  out.box.look = box
  out.box.placed = place(box)
  out.box.style = box.style || out.box.style
  var cards = parts.cards || {}, list = [], there = {}
  var dates = Math.max(1, out.pieces.filter(function(p) { return p.kind === "date" }).length)
  function add(piece) {
    var o = parts[piece.part] || {}, k
    there[piece.part] = true
    if (o.show === false) return
    // The words of a login belong to the password's own spot and style.
    if (piece.part === "login" && (box.at || out.box.style !== "terminal")) return
    piece.placed = place(o)
    piece.scale = o.scale || 1
    if (piece.kind === "glass" || piece.kind === "panel") {
      if (cards.show === false) return
      piece.look = cards
      list.push(piece)
      return
    }
    piece.look = o
    for (k in { weight: 1, italic: 1, caps: 1, spacing: 1, shadow: 1, opacity: 1, align: 1, style: 1, text: 1, of: 1, card: 1 })
      if (o[k] !== undefined && (k !== "text" || o[k] !== "")) piece[k] = o[k]
    // A date of several lines keeps its own color for each, unless asked.
    if (o.color) piece.color = o.color
    if (o.font) {
      piece.family = o.font
      if (o.weight === undefined && face(o.font).weight) piece.weight = face(o.font).weight
    }
    // Several dates in one design are its lines, each with its own form.
    if (o.format && piece.kind === "date" && dates === 1) piece.show = o.format
    if (o.wide && piece.w) piece.w *= o.wide
    list.push(piece)
  }
  out.pieces.forEach(add)
  for (var name in EXTRAS) if (!there[name] && parts[name] && parts[name].show === true) {
    var extra = clean({ id: "x", box: {}, pieces: [EXTRAS[name]] }).pieces[0]
    extra.extra = true
    add(extra)
  }
  // A sheet with the time cut out of it lies under everything else.
  list.forEach(function(p) { if (p.style === "cutout") p.shadow = 0 })
  out.pieces = list.filter(function(p) { return p.style === "cutout" }).concat(list.filter(function(p) { return p.style !== "cutout" }))
  return out
}
function place(o) { return o.at ? { at: o.at, x: o.x || 0, y: o.y || 0 } : null }

// Which parts a look shows, for the settings window.
function shown(design) {
  var out = {}
  design.pieces.forEach(function(p) { out[p.kind === "glass" || p.kind === "panel" ? "cards" : p.part] = true })
  return out
}
