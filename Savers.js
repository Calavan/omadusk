.pragma library
// The screensavers to choose from, as plain data. Each is a look of the lock's
// kind (see LookModel.js), without a password field. The pictures belong to
// Omarchy's themes; only those that are on this PC are offered.

// Journeys through several pictures, one after another.
var TOURS = [
  { id: "tour-golden", name: "Golden hour", about: "Coasts, canyons and lakes as the sun goes down",
    pictures: ["horizon-v2/1-hightide.webp", "tokyo-night/1-winding-road.webp", "horizon-v2/4-badlands.webp", "rose-pine-v2/3-lowtide.webp", "synthwave-84-v2/1-causeway.webp", "horizon-v2/2-cablecar.webp",
      "tokyo-night/4-sunset-lake.webp", "horizon-v2/3-flamingos.webp", "solarized-v2/1-sirocco.webp", "catppuccin-v2/1-alpenglow.webp", "gruvbox-v2/1-firewatch.webp", "catppuccin-v2/3-tides.webp"] },
  { id: "tour-city", name: "City nights", about: "Streets, canals and towers after dark",
    pictures: ["tokyo-night-v3/6-fujimi.webp", "tokyo-night-v3/5-hanami.webp", "palenight-v2/1-bluehour.webp", "tokyo-night-v3/1-arterial.webp", "synthwave-84-v2/3-cassette.webp", "tokyo-night-v3/2-lastorder.webp",
      "rose-pine-v2/1-dusk.webp", "tokyo-night-v3/4-firstsnow.webp", "synthwave-84-v2/2-vacancy.webp", "tokyo-night-v3/3-scramble.webp"] },
  { id: "tour-sea", name: "The deep", about: "Down past the kelp to where the whale swims",
    look: { effect: "water" },
    pictures: ["solarized-v2/2-abyss.webp", "material-ocean-v2/1-kelpforest.webp", "material-ocean-v2/4-trench.webp", "github-dark-v2/2-fathom.webp"] },
  { id: "tour-woods", name: "Old forests", about: "Moss, mist and still water under tall trees",
    pictures: ["everforest-v2/1-canopy.webp", "everforest-v2/3-stillwater.webp", "evergreen-dark-v2/2-bivouac.webp", "everforest-v2/2-cascade.webp", "evergreen-dark-v2/4-hart.webp", "everforest-v2/4-overgrown.webp",
      "rose-pine-v2/5-boathouse.webp", "evergreen-dark-v2/1-oldgrowth.webp", "gruvbox-v2/4-passage.webp", "evergreen-dark-v2/3-blackwater.webp"] },
  { id: "tour-north", name: "Far north", about: "Ice, mountains and long nights",
    pictures: ["nord-v2/1-solstice.webp", "nord-v2/3-borealis.webp", "github-dark-v2/1-vault.webp", "nord-v2/4-drift.webp", "nord-v2/2-haven.webp", "tokyo-night-v3/4-firstsnow.webp"] },
  { id: "tour-space", name: "Orbit", about: "Planets, moons and the ones who went to see them",
    pictures: ["solarized-v2/4-orbital.webp", "one-dark-v2/1-meridian.webp", "ethereal/1-cosmic.webp", "palenight-v2/3-lunette.webp", "nord/1-black-moon.jpg", "solitude/1-on-pole.webp", "vantablack-v2/1-mare.webp", "solitude/4-ether.webp"] },
  { id: "tour-painted", name: "The gallery", about: "Paintings and prints, hung one at a time",
    look: { parts: { clock: { show: false }, date: { show: false } } },
    pictures: ["kanagawa/1-kanagawa.jpg", "retro-82/0-the-forgotten-boat.webp", "jade-horse/01-mountain-horses.webp", "flexoki-v2/2-atlas.webp", "retro-82/5-zen-boat.webp", "gruvbox/1-the-backwater.jpg",
      "flexoki-v2/1-mesa.webp", "jade-horse/02-ink-horse.webp", "gruvbox/2-flower-basket.webp", "flexoki-v2/3-estuary.webp", "matte-black/0-ship-at-sea.jpg"] },
  { id: "tour-japan", name: "Old Japan", about: "Castles, lanterns and mountains in the mist",
    pictures: ["kanagawa-dragon-v2/3-ronin.webp", "rose-pine-v2/2-sanctuary.webp", "kanagawa-dragon-v2/2-cormorant.webp", "catppuccin-v2/4-wisteria.webp", "kanagawa-dragon-v2/1-citadel.webp", "tokyo-night-v3/5-hanami.webp", "everforest-v2/1-canopy.webp"] },
  { id: "tour-light", name: "Last light", about: "Quiet water, open roads and a low sun",
    pictures: ["retro-82/7-the-journey.webp", "tokyo-night/1-winding-road.webp", "retro-82/2-dusk-guardian.webp", "tokyo-night/4-sunset-lake.webp", "ristretto/3-industrial-moon.webp", "retro-82/5-zen-boat.webp"] },
  { id: "tour-launch", name: "Launch day", about: "From a still morning at the pad to liftoff",
    pictures: ["starship/4-morning-pad.webp", "starship/1-starbase.webp", "starship/2-flight14-dawn.webp", "starship/3-engine-cluster.webp", "tokyo-night/0-liftoff.webp"] }
]
// A tour with fewer pictures than this on a PC is not offered there.
var FEWEST = 3
// How the time is shown on a tour, unless it says otherwise: small, in a corner.
var QUIET = { design: "glide", shade: "none", parts: { clock: { scale: 0.8, weight: 400 } } }
function small(more) { return Object.assign({}, QUIET, more) }

// Scenes whose theme has an animation of them. It plays once, slowly, ends on
// the picture, and that drifts on.
var ALIVE = [
  { id: "alive-whale", name: "Whale song", picture: "solarized-v2/2-abyss.webp", about: "The whale swims on over a lone diver" },
  { id: "alive-lanterns", name: "Lanterns", picture: "tokyo-night-v3/5-hanami.webp", about: "The lanterns come on, one after another" },
  { id: "alive-borealis", name: "Borealis", picture: "nord-v2/3-borealis.webp", about: "The northern lights move over a cold coast" },
  { id: "alive-cascade", name: "Waterfall", picture: "everforest-v2/2-cascade.webp", about: "Water falls through the mist" },
  { id: "alive-causeway", name: "Coast road", picture: "synthwave-84-v2/1-causeway.webp", about: "One car, one last sunset" },
  { id: "alive-tokyo", name: "Red tower", picture: "tokyo-night-v3/1-arterial.webp", about: "Traffic runs through Tokyo at night" },
  { id: "alive-moon", name: "Moonrise", picture: "nord/1-black-moon.jpg", about: "A dark moon climbs over the mountains" },
  { id: "alive-horses", name: "Wild horses", picture: "jade-horse/01-mountain-horses.webp", about: "Two horses cross the hills as the mist opens" },
  { id: "alive-painter", name: "The painter", picture: "gruvbox/1-the-backwater.jpg", about: "A painting paints itself, from the first brown strokes" },
  { id: "alive-daybreak", name: "Daybreak", picture: "nord/0-city-view.webp", about: "Morning comes to a window over the city" }
]
var PLAYED = Object.assign({}, QUIET, { motion: "clip" })

// One picture each, with the weather that belongs to it.
var MADE = [
  { id: "made-lighthouse", name: "Lighthouse", picture: "github-dark-v2/6-uptime.webp", about: "A storm breaks over the light", look: small({ effect: "rain" }) },
  { id: "made-snow", name: "First snow", picture: "tokyo-night-v3/4-firstsnow.webp", about: "Snow falls on a quiet street", look: small({ effect: "snow" }) },
  { id: "made-camp", name: "Campfire", picture: "evergreen-dark-v2/2-bivouac.webp", about: "Sparks rise from a tent among the trees", look: { design: "hush", dim: 0, effect: "embers", strength: 40, parts: { clock: { at: "middle-left", x: 10, y: -6, scale: 0.8 } } } },
  { id: "made-torii", name: "Firefly gate", picture: "everforest-v2/1-canopy.webp", about: "Fireflies around an old shrine", look: small({ effect: "fireflies" }) },
  { id: "made-wave", name: "The great wave", picture: "kanagawa/1-kanagawa.jpg", about: "Hokusai behind the hour", look: { design: "cutout" } },
  { id: "made-moon", name: "Crescent", picture: "vantablack-v2/1-mare.webp", about: "A moon on pure black", look: { design: "hush", dim: 0, parts: { clock: { at: "middle-left", x: 14, y: 0, scale: 0.8, weight: 200 } } } },
  { id: "made-eclipse", name: "Eclipse", picture: "nord/1-black-moon.jpg", about: "The time inside a dark moon", pick: "Eclipse" },
  { id: "made-horizons", name: "New horizons", picture: "last-horizon/4-new-horizons.jpg", about: "One small figure, one large sun", pick: "New horizons" },
  { id: "made-ronin", name: "Mist bridge", picture: "kanagawa-dragon-v2/3-ronin.webp", about: "Fog drifts through the bamboo", look: { design: "spoken", shade: "none", effect: "fog", strength: 70, accent: "foreground" } }
]

// Drawn live in the theme's colors, without any picture.
var DRAWN = [
  { id: "planet", name: "Ringed planet", about: "A slow turn around a planet in your theme's colors", look: { design: "space" } },
  { id: "city", name: "Night city", about: "Windows come on and go out across the water", look: { design: "city" } },
  { id: "sunset", name: "Sunset drive", about: "A striped sun over a glowing road", look: { design: "sunset" } },
  { id: "aurora", name: "Northern lights", about: "Curtains of light over dark hills", look: { design: "horizon", scene: "horizon", effect: "aurora" } },
  { id: "waves", name: "Waves", about: "Slow lines in your theme's colors", look: { design: "hush", scene: "plain", dim: 0, effect: "waves" } }
]

// Ways to show whatever picture was chosen. Best first.
var STYLES = [
  { id: "corner", name: "Corner", about: "Your picture drifts by, the time small in a corner", look: { design: "glide" } },
  { id: "glass", name: "Liquid glass", about: "Large digits of clear glass over your picture", look: { design: "glass" } },
  { id: "cutout", name: "Cutout", about: "Your picture seen only through the time", look: { design: "cutout", parts: { clock: { color: "black" } } } },
  { id: "duo", name: "Bookends", about: "The hour and the minutes with your picture between", look: { design: "duo" } },
  { id: "neon", name: "Neon sign", about: "A glowing sign over your own picture", look: { design: "neon" } },
  { id: "tall", name: "Tall", about: "The hour over the minutes, as tall as the screen allows", look: { design: "tall" } },
  { id: "flip", name: "Flip clock", about: "Station cards that turn over each minute", look: { design: "flip" } },
  { id: "spoken", name: "Spoken", about: "The time as you would say it", look: { design: "spoken" } },
  { id: "snowfall", name: "Snowfall", about: "Heavy, quiet snow over your picture", look: { design: "hush", dim: 15, effect: "snow", vivid: 70, vignette: 30 } },
  { id: "window", name: "Rainy window", about: "The world outside, out of focus", look: { design: "hush", dim: 30, blur: 45, effect: "rain", vignette: 40 } },
  { id: "fireflies", name: "Fireflies", about: "Your picture at midnight, with company", look: { design: "hush", dim: 25, effect: "fireflies", vivid: 65, vignette: 80 } },
  { id: "thought", name: "One thought", about: "A quote, large, over your picture", look: { design: "hush", dim: 50, quotes: "lock", parts: { clock: { show: false }, quote: { show: true, at: "middle-center", x: 0, y: 0, scale: 2.1, font: "@serif", align: "center" } } } },
  { id: "mono", name: "Silver print", about: "Your picture in black and white", look: { design: "magazine", vivid: 0, contrast: 115, vignette: 35 } },
  { id: "picture", name: "No clock", about: "Only the picture", look: { design: "glide", shade: "none", parts: { clock: { show: false }, date: { show: false } } } }
]
