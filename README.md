<img src="omadusk.svg" width="96" alt="">

# OmaDusk

**A lock screen and screensaver for [Omarchy](https://omarchy.org) that look made for your wallpaper.**

![Six lock screens: a rocket between the hour and the minutes, the time inside a dark moon, a large serif weekday beside an ink horse, the great wave seen through the digits, the time inside a red sun, and neon digits over a lake](preview.jpg)

Pick a finished look and press one button. Or click any piece of it and make it yours.

- **Ready-made looks**, each made for one picture: the time sits inside the moon, behind the wave, between the rocket and the clouds
- **Follows your desktop.** Change theme or wallpaper, and the colors, the side the clock is on and the shade of the words change with it, so they stay readable
- **Slow animation that ends.** Where a theme animates its wallpaper, OmaDusk plays it once, slowly, then lets the picture drift. It can also play backwards, like a sunset, and wind back up when you start to type
- **A screensaver to match**: tours through several pictures, scenes that come alive, or a planet, a city and northern lights drawn in your theme's colors.
- **What you see is what you get.** The app plays the real thing while you choose, and you can try it full screen without locking

**Your password stays with Omarchy's code.** OmaDusk changes how the lock screen looks, not how it unlocks. [How that works](#your-password)

![A dark moon rises slowly over snowy mountains, with the time in the corner](docs/moonrise.gif)

*Moonrise, sped up. On your screen it takes 30 seconds, or 15, or a minute.*

## Install

You need Omarchy 4.6 or newer. Everything else OmaDusk uses comes with it.

```bash
omarchy plugin add https://github.com/Calavan/omadusk.git
~/.config/omarchy/plugins/io.github.calavan.omadusk/setup.sh
```

The second command asks before it touches your Hyprland settings. It adds:

| What | Where |
|---|---|
| **OmaDusk** in the app menu | `~/.local/share/applications/omadusk.desktop` and its icon, `~/.local/share/icons/hicolor/scalable/apps/omadusk.svg` |
| A check after each Omarchy update | `~/.config/omarchy/hooks/post-update.d/90-omadusk` |
| The screensaver, if you say yes | one line in `~/.config/hypr/hyprland.lua` (a copy is kept) and `~/.config/hypr/omadusk-saver.lua` |

If FFmpeg, ImageMagick or Qt Multimedia was removed from your computer, it offers to install it again. If the new lock screen doesn't start, Omarchy's is switched back on.

Coming from another lock screen plugin? Turn that one off first.

## Use

Open **OmaDusk** from the app menu.

![The app: a large live preview, ready-made looks below it, and the options beside it](docs/app-lock.png)

1. Choose something under **Ready-made**, or a **Picture** and a **Style** of your own.
2. Click any piece in the preview to change only that. Drag it to move it.
3. Press **Use this lock screen**.

The **Screensaver** page works the same way. A tour shows its pictures in order, and you can leave some out.

![The screensaver page, with tours, animated scenes and drawn ones](docs/app-screensaver.png)

## More looks

OmaDusk contains no wallpapers. With Omarchy's own themes you get 13 of the 23 ready-made lock looks, 4 of the 10 tours, 4 of the 10 scenes that come alive, and every style and drawn scene. The rest are made for pictures from free themes, and appear by themselves once you have the theme. Most are by [bjarneo](https://github.com/bjarneo), whose wallpapers and animations are worth having anyway.

These five add the most:

```bash
cd ~/.config/omarchy/themes
for theme in solarized-v2 tokyo-night-v3 everforest-v2 gruvbox-v2 rose-pine-v2; do
  git clone --depth 1 https://github.com/bjarneo/omarchy-$theme-theme.git $theme
done
```

This doesn't change your current theme. Together they are a download of about 1 GB, because the pictures are 6K.

<details>
<summary>Every theme, and what it adds</summary>

| Theme | Adds, or is part of |
|---|---|
| [solarized-v2](https://github.com/bjarneo/omarchy-solarized-v2-theme) | The deep, Orbital, Golden hour (tour), The deep (tour), Orbit (tour), Whale song |
| [tokyo-night-v3](https://github.com/bjarneo/omarchy-tokyo-night-v3-theme) | City nights (tour), Far north (tour), Old Japan (tour), Lanterns, Red tower, First snow |
| [everforest-v2](https://github.com/bjarneo/omarchy-everforest-v2-theme) | Torii, Old forests (tour), Old Japan (tour), Waterfall, Firefly gate |
| [gruvbox-v2](https://github.com/bjarneo/omarchy-gruvbox-v2-theme) | Night shift, Pay phone, Golden hour (tour), Old forests (tour) |
| [rose-pine-v2](https://github.com/bjarneo/omarchy-rose-pine-v2-theme) | Golden hour (tour), City nights (tour), Old forests (tour), Old Japan (tour) |
| [flexoki-v2](https://github.com/bjarneo/omarchy-flexoki-v2-theme) | First draft, Mesa, The gallery (tour) |
| [github-dark-v2](https://github.com/bjarneo/omarchy-github-dark-v2-theme) | The deep (tour), Far north (tour), Lighthouse |
| [synthwave-84-v2](https://github.com/bjarneo/omarchy-synthwave-84-v2-theme) | Coast road, Golden hour (tour), City nights (tour) |
| [catppuccin-v2](https://github.com/bjarneo/omarchy-catppuccin-v2-theme) | Golden hour (tour), Old Japan (tour) |
| [evergreen-dark-v2](https://github.com/bjarneo/omarchy-evergreen-dark-v2-theme) | Old forests (tour), Campfire |
| [kanagawa-dragon-v2](https://github.com/bjarneo/omarchy-kanagawa-dragon-v2-theme) | Old Japan (tour), Mist bridge |
| [nord-v2](https://github.com/bjarneo/omarchy-nord-v2-theme) | Far north (tour), Borealis |
| [palenight-v2](https://github.com/bjarneo/omarchy-palenight-v2-theme) | City nights (tour), Orbit (tour) |
| [vantablack-v2](https://github.com/bjarneo/omarchy-vantablack-v2-theme) | Orbit (tour), Crescent |
| [horizon-v2](https://github.com/bjarneo/omarchy-horizon-v2-theme) | Golden hour (tour) |
| [material-ocean-v2](https://github.com/bjarneo/omarchy-material-ocean-v2-theme) | The deep (tour) |
| [omaclaus](https://github.com/badenpiland/omarchy-omaclaus-theme) | Rudolph |
| [one-dark-v2](https://github.com/bjarneo/omarchy-one-dark-v2-theme) | Orbit (tour) |
| [theme-bluechip](https://github.com/tcballard/omarchy-theme-bluechip) | Eagle |

</details>

**Your own pictures work too.** Any theme and any image file can be used under **Picture**, with every style.

## Make it yours, with your AI agent

Have a wallpaper or a theme that OmaDusk doesn't know? Your agent can design a lock screen or a screensaver for it. In the app, scroll down under **Ready-made** and press **Copy the request**, or paste this:

> Read ~/.config/omarchy/plugins/io.github.calavan.omadusk/MAKE-LOOKS.md and make a lock screen look for the wallpaper I have now.

The agent looks at your picture, writes a few lines of JSON, checks them, and looks at a preview until it's right. The result appears in the app under **Yours**.

```json
{
  "omadusk": 1,
  "looks": [
    { "name": "Inside the moon", "picture": "nord/1-black-moon.jpg",
      "spot": { "x": 0.5, "y": 0.377, "w": 0.19 }, "look": { "design": "hush", "dim": 0 } }
  ]
}
```

- **[The guide](MAKE-LOOKS.md)** has the steps, every part of the file and what makes a look good. It works for people too.
- **`looks.py`** lists what can be set, checks your files and makes previews. It never locks the screen.
- **Updates don't touch your looks.** They are in `~/.config/omarchy/omadusk-looks/`, outside the plugin. The file format has a version number, and a test makes sure that looks written for it stay the same.
- **A mistake breaks nothing.** That part is left out, and the app tells you why.

**Do you make themes?** Put an `omadusk.json` next to your `colors.toml`. Everyone with your theme and OmaDusk then gets your looks, without installing anything more.

## Your password

Omarchy has no way to restyle its lock screen, so OmaDusk includes a copy of it with a new look. The part that handles your password is still Omarchy's:

- **Typing and checking use Omarchy's own code.** We only changed how the field looks and added the lines that load your design.
- **The designs never get your password**, only how many characters there are, so they can react as you type.
- **OmaDusk doesn't save your password or send it anywhere.** It makes no network connections.
- **If an update breaks it, Omarchy's lock screen comes back** and you get a message.

Want to check? These compare the two files that touch your password with the ones on your PC that came with Omarchy:

```bash
cd ~/.config/omarchy/plugins/io.github.calavan.omadusk
diff /usr/share/omarchy/shell/plugins/lock/Service.qml Service.qml
diff /usr/share/omarchy/shell/plugins/lock/LockView.qml LockView.qml
```

If an Omarchy update changed its lock screen since this version, those changes show up too.

Like every Omarchy plugin, OmaDusk runs without a sandbox, so install it only if you trust it. Found a problem? See [SECURITY.md](SECURITY.md).

## Update

```bash
omarchy plugin update io.github.calavan.omadusk
omarchy restart shell
```

After an Omarchy update that changes its own lock screen, you get a notification. OmaDusk keeps working, and a new version follows with the change.

## Go back, or remove it

In the app, choose **Lock screen > Omarchy's**, then **Use this lock screen**. Or without the app:

```bash
omarchy plugin disable io.github.calavan.omadusk && omarchy restart shell
```

To remove everything it added:

```bash
~/.config/omarchy/plugins/io.github.calavan.omadusk/uninstall.sh
```

It asks whether to keep your saved looks.

**Stuck at the lock screen?** Press Ctrl+Alt+F3, sign in, and run the lines below. The last one closes your desktop session and anything unsaved in it; then sign in again.

```bash
export XDG_RUNTIME_DIR=/run/user/$(id -u)
omarchy plugin disable io.github.calavan.omadusk
loginctl terminate-user $USER
```

## Good to know

- Tested on Omarchy 4.6.3, on screens from 1366×768 to 5120×1440 and upright. It has been used on one computer so far. Fingerprint unlocking, scaled screens and several monitors with different scaling haven't been tried; reports are welcome. The app is in English only.
- **OLED screens:** burn-in builds up over many hours, so OmaDusk limits how long it can light the same picture. The screensaver turns black after 10 minutes, and the locked screen turns off after 5 minutes without input, or sooner if you choose. No setting goes beyond that. It can't rule out wear over years; a moderate **Brightness** and changing your look now and then help. Omarchy's own screensaver has no such limit.
- Movement and animation use more power while the screen is on. On battery, choose a short **Screen off** time.
- The first time an animation is used it is slowed down in the background, which takes a few minutes and up to half of the free memory. Until then you see a rougher version, or the picture pans.
- Your settings are in `~/.config/omarchy/omadusk.json`. Looks you made are in `~/.config/omarchy/omadusk-looks`. Slowed animations are in `~/.cache/omadusk`, up to 1.5 GB, with the small pictures that let the app open quickly. That folder is safe to delete.
- OmaDusk covers locking, not the login or disk-unlock screens.

## Help out

Bug reports, looks for your favorite wallpaper and translations are welcome. To add a look for one of the themes above, make it as [the guide](MAKE-LOOKS.md) says and send the file. The tests in `dev/tests` run on hidden desktops with a stand-in password, so they never lock your screen.

## Thanks

To **Omarchy**, whose lock screen this is built on, and to **Lock Designs**, **Omarchy Lock Explorer**, **Aerial** and **Omarchy Lock Style** for the inspiration. To **bjarneo** and the other theme makers for the pictures. Everyone is named in [CREDITS.md](CREDITS.md).

OmaDusk is an independent project, not made or endorsed by Omarchy or 37signals. [MIT license](LICENSE).
