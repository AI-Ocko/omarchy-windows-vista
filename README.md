# Windows Vista for Omarchy

The Windows Vista look for [Omarchy](https://omarchy.org) 4 (Quattro), in four
colour schemes: Aero (the default glass), Aero Graphite, Aero Frost and Vista
Basic (opaque, no blur: the battery-friendly one). It changes nothing else
about your desktop, and any non-Vista theme puts the previous look back
exactly.

![Aero title bars: Default, Graphite and Frost, each active then inactive](docs/screenshots/title-bars.png)

What you get, built from Vista's own files (downloaded on your machine,
see below):

- **Windows:** Aero glass title bars (the scheme's colorization over blur,
  the DWM reflection, Vista's joined caption buttons hung from the top edge,
  black titles with their glow) or Vista Basic's opaque ones, from a patched
  hyprbars built for your Hyprland (loaded as `vistabars`, so it never meets
  Omarchy's own floating-window title bars; those stay off while Vista is on,
  and every window has exactly one title bar).
- **Taskbar:** the Start orb, Quick Launch, task buttons, the notification
  area with Vista's own icons, the clock.
- **Start menu:** Vista's two columns, All Programs in place, Start Search
  on Omarchy's launcher, the power, lock and arrow menu.
- **Flyouts and windows:** clock (calendar and analog clock), volume, Volume
  Mixer and Sound, battery and power plans, network (Status, Details, Connect
  to a network), Bluetooth, Display Settings, weather, Run (Win+R), Shut Down
  Windows: laid out from Vista's own dialog templates where they exist.
- **Logon screen** as the lock screen, **User Account Control** as the
  polkit prompt, Vista **balloons**, a quiet OSD, Vista's **sounds**.
- **Windows Sidebar** (off until you turn it on: Start > All Programs >
  Windows Sidebar) with the Clock, CPU Meter, Slide Show and Weather gadgets.
- **cmd.exe** console (`C:\Users\you>`), the Vista GTK theme, icons and
  pointers, Segoe UI, a Vista fastfetch, an IE7-style Zen.
  The console palette, in foot, neovim and colors.toml (so btop and Omarchy's
  generated app themes match), has its six too-dark colours raised to 5:1 on
  black. `vista-nvim-check` fails if any foot slot, nvim highlight group or
  colors.toml text colour drops below the bar again, or if the three drift apart.
- **Wallpapers:** all of Vista's own in each scheme (Aurora first, then
  Vista's picker groups), the two Windows Ultimate wallpapers Microsoft
  published, and twenty Frutiger Aero photographs from Wikimedia Commons
  (credits in `NOTICE.md`).
- An optional **boot splash** (below).

| | |
|---|---|
| ![Run](docs/screenshots/run.png) | ![Shut Down Windows](docs/screenshots/shut-down.png) |
| ![Clock flyout](docs/screenshots/clock.png) | ![Volume Mixer](docs/screenshots/volume-mixer.png) |
| ![Sound](docs/screenshots/sound.png) | ![Zen](docs/screenshots/zen.png) |

Screenshots taken on the author's machine with this package installed (they
show Vista's art as this package draws it from the downloaded files).

## Install

From a terminal in your Omarchy session, as yourself (not root):

```sh
./install.sh            # or: ./install.sh --dry-run  to see every step first
```

It asks for sudo only if a package it needs is missing, downloads
Microsoft's files (below, about 103 MB) and twenty Frutiger Aero
photographs from Wikimedia Commons (about 157 MB), about 260 MB the first
time, fetched one file at a time (Wikimedia requests 3 s apart), so allow
several minutes; builds the title-bar plugin, and ends on
`omarchy theme set windows-vista`. Open a new terminal afterwards.

Switch schemes like any Omarchy theme: `windows-vista`,
`windows-vista-graphite`, `windows-vista-frost`, `windows-vista-basic`.

**Update:** `git pull && ./install.sh` (safe to re-run).

**Uninstall:** `./uninstall.sh` switches to Omarchy's default theme, then
removes everything it installed in your account (and the folders it
created; tool caches such as fontconfig's stay, as for any font change).

## Windows XP side by side

[omarchy-windows-xp](https://github.com/AI-Ocko/omarchy-windows-xp) can be
installed at the same time. The two share no files. Each one's theme hooks
undo it first when you leave it (`00-windows-*-off`) and apply it last when
you enter it (`zz-windows-*-on`), and each `on` turns the other off if it is
still on, so switching XP <-> Vista <-> anything else always restores the
right state. Uninstalling either leaves the other working.

## Browser dark mode

Under every Vista scheme, Zen, Chromium and Google Chrome run dark: web pages
get `prefers-color-scheme: dark`, and the browsers' own UI keeps the Vista
look in a dark palette (the black glass of Vista's Start menu and Media
Center, each scheme's glass tint kept, darkened, on the sidebar and top band).
The rest of the desktop stays light.

```
~/.config/omarchy/vista/bin/vista-mode browser-dark off      # back to the light Vista browsers
~/.config/omarchy/vista/bin/vista-mode browser-dark on       # dark again (the default)
~/.config/omarchy/vista/bin/vista-mode browser-dark status
```

The choice is kept in `~/.config/omarchy/vista/browser-dark` across theme
switches and reboots. Browsers read it when they start: restart Zen, Chromium
and Chrome to see a change (the command says which are running; it never
closes them). Chromium's tab-strip colour follows at once.

## What it changes outside its own folders

- `~/.config/foot/foot.ini`, `~/.bashrc`, `~/.config/tmux/tmux.conf`: one
  marked block each (`# >>> omarchy-windows-vista`), with a `.pre-vista`
  backup.
- `~/.config/omarchy/{themes,plugins,hooks}`: the four schemes, the
  `ocko.vista-*` shell plugins and the theme hooks; `~/.local/lib/hyprbars-vista`
  (the title-bar plugin, built here); a `vista-sizes.path` systemd user unit
  that keeps the console font in step with `omarchy display text size`.
- `~/.local/share/{fonts/vista, themes/Windows Vista, icons/windows-vista,
  icons/windows-vista-cursors}`.
- While a Vista theme is on, and put back exactly when you leave it
  (`~/.local/state/omarchy/vista/saved-state.json` and `orig/`):
  `~/.config/omarchy/shell.json` (the Vista bar and plugins are selected,
  and the bar layout's widget entries name the Vista clones, each keeping the
  id it replaced in `vistaFrom`; your own clones of the same stock plugins are
  disabled meanwhile, so `omarchy-shell` calls reach the Vista ones; Omarchy's
  dock is off), gsettings fonts, pointer and icon theme (Vista's icons, which
  Omarchy 4.6 would set to Adwaita; Qt apps' icon theme too),
  `~/.config/gtk-3.0/gtk.css` moved aside, `~/.config/gtk-4.0/gtk.css`
  linked to the scheme's palette, `~/.config/fastfetch/config.jsonc`,
  `~/.config/omarchy/branding/{about,screensaver}.txt`, your Zen profile's
  `chrome/userChrome.css` (a link), a Hyprland toggle file (geometry, the
  title bars, Win+R, and Super+Alt+Space opening the Start menu in place of
  the dock's app grid), and the tmux status bar. Omarchy's video-background
  daemon (OWE) is paused, unless you had paused it yourself, and resumed when
  you leave (Vista's wallpapers are stills; nothing is written to disk).
- When you leave Vista for a theme that uses Omarchy's own bar, the bar layout
  is converted to the Omarchy 4.5 format by Omarchy's own two layout
  migrations, which 4.5's update could not apply while the Vista taskbar was
  selected. A theme with its own replacement bar keeps the layout as it is.
- Once, on the first switch to Vista after updating to release 1.1.0 or
  later on Omarchy 4.5 or later: the notification files the previous Vista release (4.0-era)
  had left in `~/.local/state/omarchy/notifications` are removed, by running
  Omarchy's own clean-up migration again.
- Nothing system-wide unless you choose the boot splash.
- Browser dark mode (while a Vista theme is on and `browser-dark` is on; all
  of it undone when you leave Vista or turn it off): a marked
  `--force-dark-mode` block at the end of `~/.config/chromium-flags.conf` and
  `~/.config/chrome-flags.conf` (the untouched file waits in
  `~/.local/state/omarchy/vista/browser-dark/` and is moved back byte for byte),
  the scheme's dark tab-strip colour through Omarchy's own browser-policy
  helper, and two prefs in the Zen `user.js` block below:
  `layout.css.prefers-color-scheme.content-override` (dark pages) and
  `zen.view.window.scheme` (Zen's own window colours).
- Zen's `user.js` (while a Vista theme is on, light or dark): a marked block
  (`// >>> omarchy-windows-vista browser-dark`) with
  `toolkit.legacyUserProfileCustomizations.stylesheets`, without which Zen
  ignores the Vista `userChrome.css`. The prefs you had before come back when
  Vista is turned off. Zen keeps these prefs in `prefs.js` while it runs, so if
  Zen is open when one is dropped, the block turns into a reset and the
  clean-up finishes after Zen is closed (the next `vista-mode` call or your
  next login); `uninstall.sh` asks you to close Zen first in that case.

## Boot splash (optional)

Omarchy 4.6 replaced Plymouth with its own boot splash and SDDM with greetd,
so on 4.6 `vista-boot` does nothing at boot; it is kept for Omarchy 4.5 and
earlier. On 4.6 the Vista themes colour Omarchy's own splash and login screen
instead (black, white text, the Vista boot bar's green: `splash_*` in each
theme's `colors.toml`).

On Omarchy 4.5 and earlier, `~/.config/omarchy/vista/bin/vista-boot` installs a Plymouth theme: Vista's
black boot screen with the green bar, a disk-password prompt in the same
style, and the shutdown screen. It is the only part that uses sudo, and it
changes how your machine boots, so try it first:

```sh
vista-boot install            # copies the theme, default unchanged
vista-boot preview boot       # (and: password, shutdown) in a window
vista-boot on                 # make it the default, rebuild the boot images
```

If it ever misbehaves at boot: press Esc for the text prompt (typing the
disk password blind also works) or pick a Limine snapshot, then
`vista-boot off`.

## Omarchy and Hyprland versions

Built against Omarchy 4.6.0 and Hyprland 0.57.2 (see `VERSION`); for
Omarchy 4.5.x use release 1.1.0, for Omarchy 4.0.x release 1.0.0. Every shell plugin copies stock
Omarchy code; `VERSION` lists which stock files each one copies (sha256). On
each switch to Vista, `vista-compat-test` checks them against the Omarchy you
have: a part an update broke falls back to Omarchy's own (one notification
per change), the rest stay Vista. The notification, lock, polkit and idle
parts fall back as soon as a stock file they copy changes at all, since a
behaviour change there can't wait for a visible symptom; the test also checks,
by name, that the stock members the Vista code reads still exist (a member
reached by a changed parent depth needs the `--runtime` scan below).
`vista-compat-test --runtime` lists any warning the running shell has logged
from a Vista part (the installer runs it at the end).
The title bars are tied to Hyprland 0.57.x and are rebuilt by themselves
after a Hyprland update (one notification if that fails); until then, or on
another Hyprland version, windows have no title bars.

## Battery

Measured on a laptop with a quad-core Intel i5 and two batteries, on battery, idle desktop,
the same brightness throughout: 30 s to settle, then 3 minutes per theme with
`power_now` sampled every 5 s; CPU is the process's own time over those 3
minutes, as % of one core (Omarchy 4.0.6, Hyprland 0.56.2, 2026-10-31; not
re-measured for Omarchy 4.5 or 4.6).

| theme | power, average (W) | min-max (W) | quickshell CPU | Hyprland CPU |
|---|---|---|---|---|
| tokyo-night (stock) | 9.77 | 9.16-11.59 | 0.1 % | 0.5 % |
| windows-xp | 9.78 | 9.19-12.87 | 0.1 % | 0.7 % |
| windows-vista (Aero) | 9.37 | 9.15-10.49 | 0.1 % | 0.5 % |
| windows-vista-basic | 9.43 | 9.29-10.05 | 0.0 % | 0.5 % |

The differences are within the noise of one 3-minute run per theme: neither
theme costs measurable battery against stock Omarchy. Vista Basic skips the
glass blur, which matters more on weaker GPUs.

## Microsoft's files are not in this repository

`~/.config/omarchy/vista/fetch-assets.sh` (run by the installer) downloads
them on your machine, for your personal use, into
`~/.config/omarchy/vista/assets/`: individual files of a Windows Vista SP2
DVD from **archive.org** (or, with `--iso PATH`, from a DVD image you have;
that path has not been exercised in testing yet, the archive.org one has),
and the B00merang Windows Vista GTK theme (GPL-3.0) from **GitHub**. They
are Microsoft's copyrighted originals pulled from a third-party archive.
Every download is pinned by sha256; a changed file fails the run instead of
being used, and nothing downloaded is ever executed. None of it is ever
committed here. Details: `ASSETS.md`.

## Licence

MIT (see `LICENSE`), including code copied from Omarchy (MIT) and from
omarchy-windows-xp (MIT). See `NOTICE.md`.
