.pragma library
// Words that stay readable on any wallpaper, and a clock that leaves its subject
// alone. Works on the small copy of the picture that backdrop.py makes, and is
// plain arithmetic: nothing here draws or reads files, so it can be tested alone.

var WIDE = 64, HIGH = 36

function parse(line) {
  try { var raw = JSON.parse(line) } catch (e) { return null }
  if (!raw || typeof raw.cells !== "string" || !/^[0-9a-f]+$/.test(raw.cells) || raw.cells.length !== WIDE * HIGH * 6) return null
  if (!Array.isArray(raw.size) || !(raw.size[0] > 0) || !(raw.size[1] > 0)) return null
  var cells = []
  for (var i = 0; i < raw.cells.length; i += 6) cells.push([0, 2, 4].map(function(k) { return parseInt(raw.cells.substr(i + k, 2), 16) / 255 }))
  return { path: String(raw.path || ""), size: raw.size, cells: cells }
}

// ---- Colors, as [red, green, blue] from 0 to 1 ----

function linear(v) { return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) }
function light(c) { return 0.2126 * linear(c[0]) + 0.7152 * linear(c[1]) + 0.0722 * linear(c[2]) }
function contrast(a, b) { var x = light(a), y = light(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05) }
// Oklab: lightness, and two axes of color, in steps that look equal.
function lab(c) {
  var r = linear(c[0]), g = linear(c[1]), b = linear(c[2])
  var l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b)
  var m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b)
  var s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b)
  return [0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s]
}
function rgb(c) {
  var l = Math.pow(c[0] + 0.3963377774 * c[1] + 0.2158037573 * c[2], 3)
  var m = Math.pow(c[0] - 0.1055613458 * c[1] - 0.0638541728 * c[2], 3)
  var s = Math.pow(c[0] - 0.0894841775 * c[1] - 1.291485548 * c[2], 3)
  return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s]
    .map(function(v) { return v <= 0.0031308 ? 12.92 * v : 1.055 * Math.pow(v, 1 / 2.4) - 0.055 })
}
function fits(c) { return c.every(function(v) { return v > -0.002 && v < 1.002 }) }
// The same hue, lighter or darker, as colorful as the screen can show it.
function shade(from, lightness) {
  var part = 1, out = rgb([lightness, from[1], from[2]])
  while (!fits(out) && part > 0) { part = Math.max(0, part - 0.06); out = rgb([lightness, from[1] * part, from[2] * part]) }
  return out.map(function(v) { return Math.min(1, Math.max(0, v)) })
}
// A theme's text color, light or dark, as a clean ink for a picture: nearly white
// or nearly black, leaning a little to the hue there is most of in these cells.
function ink(color, cells) {
  var pale = lab(color)[0] > 0.55, a = 0, b = 0
  cells.forEach(function(c) { var v = lab(c); a += v[1]; b += v[2] })
  var much = cells.length ? Math.sqrt(a * a + b * b) / cells.length : 0
  if (much < 0.012) return pale ? [0.97, 0.97, 0.97] : [0.09, 0.09, 0.09]
  var k = (pale ? 0.017 : 0.03) / (much * cells.length)
  return shade([0, a * k, b * k], pale ? 0.972 : 0.2)
}
function mix(a, b, much) { return [0, 1, 2].map(function(i) { return a[i] + (b[i] - a[i]) * much }) }

// ---- What is behind a place on the screen ----

// The colors behind a rectangle, for a picture that fills the screen.
function behind(map, width, height, x, y, w, h) {
  var grow = Math.max(width / map.size[0], height / map.size[1])
  var wide = map.size[0] * grow, high = map.size[1] * grow, left = (width - wide) / 2, top = (height - high) / 2, out = []
  function cell(v, start, whole, many) { return Math.min(many - 1, Math.max(0, Math.floor((v - start) / whole * many))) }
  var x0 = cell(x, left, wide, WIDE), x1 = cell(x + w - 0.01, left, wide, WIDE), y0 = cell(y, top, high, HIGH), y1 = cell(y + h - 0.01, top, high, HIGH)
  for (var row = y0; row <= y1; row++) for (var col = x0; col <= x1; col++) out.push(map.cells[row * WIDE + col])
  return { cells: out, columns: x1 - x0 + 1 }
}

// How much of a color is lost on what is behind it, from 0 to 1. Large digits
// also stand out by their hue; small words need light against dark.
function lost(color, cells, small) {
  if (!cells.length) return 0
  var me = lab(color), sum = 0
  cells.forEach(function(c) {
    if (small) { if (contrast(color, c) < 3) sum += 1; return }
    var it = lab(c), l = (me[0] - it[0]) * 1.25, a = me[1] - it[1], b = me[2] - it[2]
    if (Math.sqrt(l * l + a * a + b * b) < 0.27 || contrast(color, c) < 1.35) sum += 1
  })
  return sum / cells.length
}

// Up to here a soft shadow is enough, and the theme keeps its own color.
var BEAR = { small: 0.3, large: 0.6 }, GOOD = { small: 0.12, large: 0.22 }
function bears(color, cells, small) { return lost(color, cells, small) <= BEAR[small ? "small" : "large"] }
// Lighter or darker: whichever shows better behind all of these, 1 or -1. The
// theme's own way unless the other is clearly better.
function way(color, cells, small) {
  var up = lost([1, 1, 1], cells, small), down = lost([0.05, 0.05, 0.05], cells, small), pale = lab(color)[0] > 0.55
  return pale ? (down < up - 0.15 ? -1 : 1) : (up < down - 0.15 ? 1 : -1)
}
// The nearest shade of a color that can be read there, that way.
function readable(color, cells, small, to) {
  var good = GOOD[small ? "small" : "large"], best = color, least = lost(color, cells, small), from = lab(color)
  if (least <= good) return color
  for (var i = 1; i <= 16; i++) {
    var next = from[0] + to * i * 0.05
    if (next < 0.16 || next > 1) break
    var one = shade(from, next), gone = lost(one, cells, small)
    if (gone <= good) return one
    // Further away has to be clearly better.
    if (gone < least - 0.03) { least = gone; best = one }
  }
  // Small words on something restless: all the way, for the shadow to work with.
  return small ? shade(from, to > 0 ? 0.98 : 0.18) : best
}

// ---- Where the picture is quiet ----

// How much there is to see in a place, and so how much a clock there would hide.
function busy(map, width, height, x, y, w, h) {
  var all = behind(map, width, height, 0, 0, width, height).cells.map(lab), mean = [0, 1, 2].map(function(i) { return all.reduce(function(s, c) { return s + c[i] }, 0) / all.length })
  var spot = behind(map, width, height, x, y, w, h), cells = spot.cells.map(lab), edges = 0, odd = 0, n = spot.columns
  function far(a, b) { return Math.sqrt(Math.pow(a[0] - b[0], 2) + Math.pow(a[1] - b[1], 2) + Math.pow(a[2] - b[2], 2)) }
  cells.forEach(function(c, i) {
    if ((i + 1) % n) edges += far(c, cells[i + 1] || c)
    if (cells[i + n]) edges += far(c, cells[i + n])
    odd += far(c, mean)
  })
  return edges / cells.length * 3 + odd / cells.length * 0.5
}
