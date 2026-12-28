# Make your own looks

You can add lock screens and screensavers for your own wallpapers and themes. A look is a few lines in a JSON file. This guide is written so that an AI agent can do all of it.

- **Your files stay yours.** They are outside the plugin. An update never changes them.
- **A mistake breaks nothing.** The part that is wrong is left out, and the app says what and why.
- **No code.** A file can only set the options below.

## Steps

`looks.py` is in the same folder as this guide. Its full path is `~/.config/omarchy/plugins/io.github.calavan.omadusk/looks.py`.

1. Run `looks.py now`. It shows the wallpaper and theme in use, and where files go.
2. Open the wallpaper and look at it. Decide where the subject is, which part is calm, and what the light is like.
3. Run `looks.py options` for the designs and settings, and `looks.py options clock` for one piece.
4. Write the file.
5. Run `looks.py check` until everything can be used.
6. Run `looks.py preview "Name" /tmp/look.png` and look at the picture. Improve the look and repeat. Two or three rounds are normal.
7. Tell the user the name of the look. They open OmaDusk, find it under **Ready-made > Yours**, and press **Use**.

Do not lock the screen, and do not edit the plugin or the user's saved settings.

## Where the file goes

| For | File |
|---|---|
| Yourself | `~/.config/omarchy/omadusk-looks/any-name.json` |
| Everyone who has your theme | `omadusk.json` in the theme's own folder, next to `colors.toml` |

## The file

```json
{
  "omadusk": 1,
  "name": "My looks",
  "looks": [
    {
      "name": "Inside the moon",
      "picture": "nord/1-black-moon.jpg",
      "spot": { "x": 0.5, "y": 0.377, "w": 0.19 },
      "look": { "design": "hush", "dim": 0 },
      "clock": { "weight": 300 }
    },
    {
      "name": "Rainy bookends",
      "picture": "~/Pictures/street.jpg",
      "look": { "design": "duo", "effect": "rain", "strength": 50 }
    }
  ],
  "screensavers": [
    {
      "name": "Three evenings",
      "about": "Water and low sun",
      "pictures": ["tokyo-night/4-sunset-lake.webp", "tokyo-night/1-winding-road.webp", "retro-82/5-zen-boat.webp"]
    }
  ]
}
```

| Part | Meaning |
|---|---|
| `omadusk` | Always `1`. It is the version of this format |
| `name` | What the app shows, at most 40 characters. Each look in a file needs a different one |
| `picture` | `theme/file` for a wallpaper of an installed theme. In your own files also a full path. Leave it out to use the current wallpaper, or for a drawn scene |
| `look` | The options, as `looks.py options` lists them. Set only what must differ |
| `clock` | The same as `look.parts.clock`, but shorter to write |
| `spot` | Puts the clock inside something round or empty in the picture, on every screen size. `x` and `y` are its middle, `w` is its width, each from 0 to 1 of the picture |
| `about` | For a screensaver: one short line |
| `pictures` | For a screensaver: a tour, in this order |
| `alive` | For a screensaver: `true` plays the theme's own animation of the picture once, slowly |

Colors come from the picture's theme by themselves. In a theme's own file, pictures come from installed themes only, not from a full path.

## What makes a good look

Appeal comes first. These rules come from the looks that people kept.

1. **One idea.** The time inside the moon. The hour and the minutes on both sides of a rocket. The picture seen only through the digits. If you cannot say the idea in one sentence, remove something.
2. **Leave the subject free.** Never cover a face, an animal or the thing that the picture is about. Put words where the picture is calm.
3. **Use a `spot` if the picture has a natural place**: a moon, a sun, a screen, a sheet of paper. Use `"design": "hush"` with `"dim": 0`. Measure the spot in the picture and check it in the preview.
4. **Fewer pieces.** A clock and a date are enough. Hide the rest: `"parts": { "quote": { "show": false } }`.
5. **Keep the picture strong.** Use little `dim` (0 to 25) and no `blur`. If words are hard to read, move them first. Darken the picture last.
6. **An effect must belong there.** Rain on a street at night, fireflies in a forest. No snow in a desert. A `strength` of 35 to 60 is usually better than 100.
7. **Let the colors be.** The app already picks colors that are readable. Set one only if it comes from the picture itself, such as dark brown ink on paper.
8. **Move slowly.** `"motion": "pan"` with `"pace": "slow"` is the default and usually right.
9. **For a tour,** choose 4 to 12 pictures that tell one story. Order them by light or place. The first one is on the button, so make it the best.

| Picture | Try |
|---|---|
| One clear subject in the middle | `duo` |
| Strong pattern or color, no subject | `cutout` |
| A moon, sun, screen or paper | `hush` with a `spot` |
| Wide landscape with a calm sky | `horizon` or `city`, with `"scene": "wallpaper"` |
| Portrait or animal at one side | `magazine` or `tall` |
| Dark scene with lights | `neon` |

## Check it on other screens

A look that others will use must work on their screens too:

```bash
looks.py preview "Name" /tmp/laptop.png --size 1920x1200
looks.py preview "Name" /tmp/wide.png --size 3440x1440
looks.py preview "Name" /tmp/upright.png --size 1080x1920
```

## Start from one you made in the app

Keep it under **Saved** with a name, then run `looks.py export "Name"`. It prints a file that you can save and change.

## Share a theme with looks

1. Put `omadusk.json` in the theme's folder. Name its pictures `your-theme/file.webp`, and use the folder name that people get when they install the theme.
2. Run `looks.py check` with the path to that file, and make a preview in three sizes.
3. Publish the theme as usual. People who have OmaDusk see the looks as soon as they install it. For everyone else the file does nothing.

Share only pictures that you have the right to share.

## What stays the same

- Format `1` keeps working. If a new version needs another format, it gets another number, and this one is still read.
- An option that a later version no longer offers in the app is still drawn.
- A look you chose is saved whole. It stays on your lock screen, even if you later change or remove its file. To use the changed look, choose it again.
