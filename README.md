# cui-linux

Turn a minimal Debian 13 (Trixie) install into a keyboard-driven, terminal-first
desktop. You log in to a full-screen workspace with a system monitor, a file
manager and a shell. Everything else, including graphical apps, is one search
away.

![The home screen in the Aurora theme](docs/screenshots/theme-aurora.png)

- **One palette for everything.** `Super+Space` finds tools, settings and apps.
- **Themes that change the whole system.** Five are included, and a new one is a
  single small file.
- **Shortcuts that stay out of the way.** They use the `Super` key, so Neovim,
  Yazi and the shell keep all of theirs. One file changes them.
- **Small.** About 400 MB of memory after login in the test VM.
- **Plain Debian.** APT is the only package manager. Zellij, Yazi and one icon
  font are not in Debian, so they come from pinned, checksum-verified releases.

This is a prototype: one install script, not a distribution. It has been tested
in a virtual machine, not yet on real laptops. See
[what is untested](docs/testing.md#what-the-vm-cannot-show).

## Setup

You need a 64-bit Intel or AMD computer and an internet connection. A cable or
phone tethering is easiest during the install.

**1. Install Debian 13.** Download the amd64 netinst image from
[debian.org](https://www.debian.org/distrib/netinst), write it to a USB stick
and install. At "Software selection", keep only **standard system utilities**
(add **SSH server** if you want it). Do not choose a desktop.

**2. Get this project.** Log in on the new system:

    sudo apt install git
    git clone https://github.com/sepgh/cui-linux.git
    cd cui-linux

If `sudo` is not found, you set a root password in the installer. Run `su -`,
use `apt install git`, and later start the script as root with
`./install.sh --user YOUR_NAME`.

**3. Look first, then install.**

    sudo ./install.sh --dry-run     # shows every change, makes none
    sudo ./install.sh               # the terminal session
    sudo ./install.sh --gui         # the same, plus an optional Sway desktop

**4. Reboot** with `sudo reboot` and log in. NetworkManager takes over the
network now. If Wi-Fi is not connected, press `Super+n` and join it again.

You can run the script again at any time, for example after `git pull`. It
changes only what is out of date, keeps configuration files you edited, and
saves anything it replaces in `/var/lib/cui-linux/backups/`. The log is
`/var/log/cui-linux-install.log`.

## First steps

| Press | To |
| --- | --- |
| `Super+Space` | Search tools, settings and apps |
| `Super+/` | See every shortcut |
| `Super+t` | Change the theme |
| `Super+h j k l` | Move between panes |
| `Super+Return` | Open a terminal |
| `Super+Escape` | Lock the screen |

![Command palette](docs/screenshots/palette.png)

To set your own shortcuts, edit `~/.config/cui/keys.conf` and run
`cui-keys apply`. See [Shortcuts](docs/shortcuts.md).

![Shortcut list](docs/screenshots/shortcuts.png)

## Themes

| | |
| --- | --- |
| ![Ember](docs/screenshots/theme-ember.png) Ember | ![Porcelain](docs/screenshots/theme-porcelain.png) Porcelain |
| ![Graphite](docs/screenshots/theme-graphite.png) Graphite | ![Tokyo Night](docs/screenshots/theme-tokyo-night.png) Tokyo Night |

Make your own:

    cui-theme new ocean aurora
    nvim ~/.config/cui/themes/ocean.theme
    cui-theme check ocean && cui-theme apply ocean

See [Themes](docs/themes.md) for the format and the design systems behind the look.

## More screenshots

| | |
| --- | --- |
| ![Yazi with an image preview](docs/screenshots/yazi.png) Files, with real image previews | ![Neovim](docs/screenshots/neovim.png) Neovim |
| ![Lazygit](docs/screenshots/lazygit.png) Lazygit | ![Theme picker](docs/screenshots/theme-picker.png) Theme picker |
| ![Sway](docs/screenshots/sway.png) Sway session (`--gui`) | ![Login screen](docs/screenshots/login.png) Login |

All screenshots are taken in the test VM by `tests/screenshots.sh`.

## Good to know

- In the terminal session a graphical app covers the screen until you close it.
  Choose Sway with `F3` at login to see windows side by side.
- There is no automatic login, and the screen locks before the computer sleeps.
- `Ctrl+Alt+F2` always opens a plain text console, except while locked.

## Documentation

| Page | Contents |
| --- | --- |
| [Shortcuts](docs/shortcuts.md) | Defaults, and how to change them |
| [Themes](docs/themes.md) | Included themes, making your own, design sources |
| [Troubleshooting](docs/troubleshooting.md) | Login, network, apps, undoing changes |
| [Memory](docs/memory.md) | How memory is measured, and results |
| [Testing](docs/testing.md) | The test VM, and what is still untested |
| [Project layout](docs/layout.md) | Where everything is, and updating pinned software |

## License

See [LICENSE](LICENSE).
