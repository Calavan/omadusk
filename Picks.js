.pragma library
.import "LookModel.js" as Model
.import "Designs.js" as Designs
// Looks made for one wallpaper each, best first. Only those whose theme and file
// are on this PC are offered. A `spot` is a place in the picture itself, such as
// a moon: its middle and width in shares of the picture, whose size is `size`.
var LIST = [
  {"name": "Eclipse", "theme": "nord", "file": "1-black-moon.jpg", "size": [4096, 2730], "look": {"design": "hush", "dim": 0}, "spot": {"x": 0.5, "y": 0.377, "w": 0.19}, "clock": {"weight": 300}},
  {"name": "Rudolph", "theme": "omaclaus", "file": "1-swirl-rudolph.webp", "size": [5440, 3060], "look": {"design": "cutout"}},
  {"name": "The deep", "theme": "solarized-v2", "file": "2-abyss.webp", "size": [6144, 3456], "look": {"design": "horizon", "scene": "wallpaper", "parts": {"clock": {"color": "white"}, "date": {"color": "white"}}}},
  {"name": "Night shift", "theme": "gruvbox-v2", "file": "3-afterhours.webp", "size": [6144, 3456], "look": {"design": "hush", "dim": 0, "effect": "rain", "strength": 50}, "spot": {"x": 0.523, "y": 0.545, "w": 0.1}, "clock": {"style": "dots", "color": "#c8f0a0"}},
  {"name": "Liftoff", "theme": "tokyo-night", "file": "0-liftoff.webp", "size": [5120, 2880], "look": {"design": "duo"}},
  {"name": "Ink horse", "theme": "jade-horse", "file": "02-ink-horse.webp", "size": [5120, 2882], "look": {"design": "magazine"}},
  {"name": "First draft", "theme": "flexoki-v2", "file": "4-pressroom.webp", "size": [6144, 3456], "look": {"design": "hush", "dim": 0}, "spot": {"x": 0.532, "y": 0.36, "w": 0.13}, "clock": {"color": "#33261a", "font": "Instrument Serif", "shadow": 0}},
  {"name": "New horizons", "theme": "last-horizon", "file": "4-new-horizons.jpg", "size": [3160, 1778], "look": {"design": "hush", "dim": 0}, "spot": {"x": 0.6, "y": 0.43, "w": 0.2}, "clock": {"weight": 300, "color": "white"}},
  {"name": "Cosmos", "theme": "ethereal", "file": "1-cosmic.webp", "size": [5120, 2880], "look": {"design": "cutout"}},
  {"name": "Torii", "theme": "everforest-v2", "file": "1-canopy.webp", "size": [6144, 3456], "look": {"design": "duo", "effect": "fireflies"}},
  {"name": "The great wave", "theme": "kanagawa", "file": "1-kanagawa.jpg", "size": [4335, 2990], "look": {"design": "cutout"}},
  {"name": "Starlight", "theme": "ethereal", "file": "3-roadster-starlight.webp", "size": [5120, 2855], "look": {"design": "duo"}},
  {"name": "Watchman", "theme": "retro-82", "file": "5-zen-boat.webp", "size": [5120, 1692], "look": {"design": "space", "scene": "wallpaper"}},
  {"name": "Ship at sea", "theme": "matte-black", "file": "0-ship-at-sea.jpg", "size": [3840, 2160], "look": {"design": "duo", "effect": "embers", "strength": 35}},
  {"name": "Coast road", "theme": "synthwave-84-v2", "file": "1-causeway.webp", "size": [6144, 3456], "look": {"design": "city", "scene": "wallpaper"}},
  {"name": "Dusk guardian", "theme": "retro-82", "file": "2-dusk-guardian.webp", "size": [5120, 3413], "look": {"design": "tall"}},
  {"name": "Orange moon", "theme": "ristretto", "file": "3-industrial-moon.webp", "size": [2912, 1632], "look": {"design": "hush", "dim": 0}, "spot": {"x": 0.375, "y": 0.41, "w": 0.19}, "clock": {"weight": 500, "color": "#2c1710", "shadow": 0}},
  {"name": "Eagle", "theme": "theme-bluechip", "file": "04-maximum-freedom.webp", "size": [8192, 5120], "look": {"design": "poster"}},
  {"name": "Orbital", "theme": "solarized-v2", "file": "4-orbital.webp", "size": [6144, 3456], "look": {"design": "space", "scene": "wallpaper", "parts": {"clock": {"color": "white"}, "date": {"color": "white"}}}},
  {"name": "Pay phone", "theme": "gruvbox-v2", "file": "5-dialtone.webp", "size": [6144, 3456], "look": {"design": "spoken", "effect": "rain"}},
  {"name": "Winding road", "theme": "tokyo-night", "file": "1-winding-road.webp", "size": [5120, 2880], "look": {"design": "horizon", "scene": "wallpaper"}},
  {"name": "Mesa", "theme": "flexoki-v2", "file": "1-mesa.webp", "size": [6144, 3456], "look": {"design": "duo"}},
  {"name": "Synth sun", "theme": "hackerman", "file": "1-synth-scape.jpg", "size": [5000, 3542], "look": {"design": "hush", "dim": 0}, "spot": {"x": 0.493, "y": 0.425, "w": 0.165}, "clock": {"weight": 600, "color": "#04303c", "shadow": 0}}
]

// The wallpapers that look best behind a clock, for each theme.
var BEST = {
  "anduril-bluechip": ["2-old-glory.jpg"],
  "anime-skyline-palette": ["1920x1080_aesthetic_anime_skyline.jpg"],
  "catppuccin": ["1-totoro.webp", "2-waves.webp"],
  "catppuccin-latte": ["1-color-fade.webp"],
  "ethereal": ["1-cosmic.webp", "2-meadow.webp", "3-roadster-starlight.webp"],
  "everforest": ["1-tree-tops.webp"],
  "everforest-v2": ["1-canopy.webp", "2-cascade.webp", "3-stillwater.webp", "4-overgrown.webp"],
  "flexoki-v2": ["1-mesa.webp", "2-atlas.webp", "4-pressroom.webp"],
  "gruvbox": ["2-flower-basket.webp", "5-leaves.jpg"],
  "gruvbox-v2": ["1-firewatch.webp", "3-afterhours.webp", "4-passage.webp", "5-dialtone.webp"],
  "hackerman": ["1-synth-scape.jpg"],
  "jade-horse": ["01-mountain-horses.webp", "02-ink-horse.webp"],
  "kanagawa": ["1-kanagawa.jpg"],
  "last-horizon": ["2-blink.webp", "4-new-horizons.jpg"],
  "lupine": ["03-pastel-clouds.webp"],
  "matte-black": ["0-ship-at-sea.jpg", "2-dot-hands.webp"],
  "nord": ["0-city-view.webp", "1-black-moon.jpg"],
  "omaclaus": ["0-omaclaus-quattro.webp", "1-swirl-rudolph.webp", "2-santa-climber.webp"],
  "palenight-v2": ["1-bluehour.webp", "2-lavender.webp", "3-lunette.webp"],
  "retro-82": ["0-the-forgotten-boat.webp", "2-dusk-guardian.webp", "5-zen-boat.webp", "7-the-journey.webp"],
  "ristretto": ["1-color-curves.webp", "3-industrial-moon.webp"],
  "solarized-v2": ["1-sirocco.webp", "2-abyss.webp", "4-orbital.webp"],
  "solitude": ["1-on-pole.webp", "4-ether.webp"],
  "starship": ["2-flight14-dawn.webp"],
  "synthwave-84-v2": ["1-causeway.webp", "2-vacancy.webp", "3-cassette.webp"],
  "theme-bluechip": ["04-maximum-freedom.webp", "05-second-shift.webp"],
  "theme-tokyo-liftoff": ["03-golden-liftoff.png"],
  "theme-tokyo-roadster": ["08-tokyo-studio-8k.png"],
  "tokyo-night": ["0-liftoff.webp", "1-winding-road.webp", "2-quattro.webp", "3-swirl-buck.webp", "4-sunset-lake.webp"],
  "tree-01-palette": ["2560x1440_catppuccin_tree.jpg"],
  "vantablack": ["1-twisted-stairs.webp"]
}

// The look for a screen of this size. The clock of a spot moves with the picture.
function look(pick, width, height) {
  var out = Object.assign({ motion: "pan", pace: "slow", mirror: "no", parts: {} }, pick.look), s = pick.spot
  if (!s) return out
  var grow = Math.max(width / pick.size[0], height / pick.size[1]), u = Math.min(height / 100, width / 80)
  function two(v) { return Math.round(v * 100) / 100 }
  // Five characters are about 2.4 times as wide as they are high.
  // Kept whole on a narrow or upright screen, which shows less of the picture.
  var size = s.w * pick.size[0] * grow / u / (pick.clock.style === "dots" ? 3.2 : 2.4)
  var scale = Math.max(0.15, Math.min(3, two(size / 30))), room = Math.max(0, width / u / 2 - scale * 30 * (pick.clock.style === "dots" ? 1.6 : 1.2) - 4)
  out.parts = { clock: Object.assign({ at: "middle-center", x: two(Math.max(-room, Math.min(room, (s.x - 0.5) * pick.size[0] * grow / u))), y: two((s.y - 0.5) * pick.size[1] * grow / u),
    scale: scale, pin: true }, pick.clock) }
  return out
}

// ---- Looks from files that people made (see MAKE-LOOKS.md) ----

// The look of one of them, as catalog.py read it, for a screen of this size.
// Only what this version knows is used. A theme cannot name files
// of the user, or keep the screen on.
function made(entry, fromTheme, width, height) {
  var out = entry.spot ? look({ look: entry.look, spot: entry.spot, size: entry.size, clock: entry.clock }, width, height) : Object.assign({}, entry.look)
  var parts = Object.assign({}, entry.look.parts, out.parts)
  if (!entry.spot && Object.keys(entry.clock).length) parts.clock = Object.assign({}, parts.clock, entry.clock)
  out.parts = parts
  delete out.picture; delete out.tones
  out = Model.clean(out)
  if (fromTheme) {
    if (out.parts && out.parts.photo) delete out.parts.photo.path
    delete out.screenOff
  }
  return out
}
// What in it would do nothing, in words.
function mistakes(entry) {
  var out = Model.mistakes(entry.look, "look")
  if (entry.look.picture !== undefined || entry.look.tones !== undefined) out.push("\"picture\" and \"tones\" belong outside \"look\"; the colors come from the picture's theme")
  if (entry.look.design !== undefined && !Designs.find(entry.look.design)) out.push("there is no design \"" + entry.look.design + "\"")
  return out.concat(Model.mistakes({ parts: { clock: entry.clock } }, "clock").map(function(m) { return m.replace("clock.parts.clock", "clock") }))
}
