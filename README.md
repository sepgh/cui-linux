# cui-linux

Turn a minimal Debian 13 (Trixie) or Ubuntu Server 26.04 install into a
keyboard-driven, terminal-first desktop. You log in to a full-screen workspace
with a system monitor, a file manager and a shell. Everything else, including
graphical apps, is one search away.

![The home screen in the Aurora theme](docs/screenshots/theme-aurora.png)

- **One palette for everything.** `Super+Space` finds tools, settings and apps.
- **Themes that change the whole system.** Five are included, and a new one is a
  single small file.
- **Shortcuts that stay out of the way.** They use the `Super` key, so Neovim,
  Yazi and the shell keep all of theirs. One file changes them.
- **Also over SSH.** The same workspace, still running when the connection drops.
- **Keyboard first, mouse welcome.** Click, scroll and drag work everywhere,
  including over SSH.
- **Small.** About 400 MB of memory after login in the test VM.
- **Plain Debian or Ubuntu.** APT is the only package manager. Zellij, Yazi and
  one icon font come from pinned, checksum-verified releases.

This is a prototype: one install script, not a distribution. It has been tested
in a virtual machine, not yet on real laptops. See
[what is untested](docs/testing.md#what-the-vm-cannot-show).

## Setup

You need a 64-bit Intel or AMD computer and an internet connection. A cable or
phone tethering is easiest during the install.

**1. Install Debian 13 or Ubuntu Server 26.04.** Debian is the smaller of the two
and the one to choose if you are unsure.

*Debian:* download the amd64 netinst image from
[debian.org](https://www.debian.org/distrib/netinst), write it to a USB stick
and install. At "Software selection", keep only **standard system utilities**
(add **SSH server** if you want it). Do not choose a desktop.

*Ubuntu:* download **Ubuntu Server** 26.04 LTS from
[ubuntu.com](https://ubuntu.com/download/server), not Ubuntu Desktop, and install
it with the default choices. Other Ubuntu versions are refused. See
[Ubuntu](docs/ubuntu.md) for what differs.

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
    sudo ./install.sh --server      # only the tools and the SSH session

On a MacBook Pro 2015 or a Mac mini 2010-2014, also run `sudo ./mac.sh`; see
[Intel Macs](#intel-macs).

**4. Reboot** with `sudo reboot` and log in. NetworkManager takes over the
network now. If Wi-Fi is not connected, press `Super+n` and join it again.

You can run the script again at any time, for example after `git pull`. It
changes only what is out of date, keeps configuration files you edited, and
saves anything it replaces in `/var/lib/cui-linux/backups/`. The log is
`/var/log/cui-linux-install.log`.

**5. Check the hardware** with `cui-doctor`. It reports missing firmware and
problems with Wi-Fi, sound, graphics and sleep.

### Remove it

    sudo ./uninstall.sh --dry-run
    sudo ./uninstall.sh

This puts back the files that were replaced and removes the ones that were added.
Files you edited and installed packages stay.

## Intel Macs

Old Intel Macs can run this too. `mac.sh` adds what these models need:

| Mac | Model number | What `mac.sh` does |
| --- | --- | --- |
| MacBook Pro 13" Early 2015 | A1502, EMC 2835 | Stops it from waking right after it goes to sleep; adds video decoding for Sway |
| Mac mini 2010 to 2014 | A1347, such as EMC 2840 | Adds a Wi-Fi driver if the chip needs one; adds video decoding for Sway (2011 and later) |

Run it after `install.sh`:

    sudo ./mac.sh --dry-run
    sudo ./mac.sh
    sudo reboot

To start the Debian installer, hold `Option` while the Mac starts and choose
"EFI Boot". Connect a Mac mini by network cable. `Command` is the `Super` key.
Retina screens are drawn at double size without any setup.

`mac.sh` has been tested in a virtual machine that reports these models, not yet
on real Macs. See [Intel Macs](docs/macs.md) for Wi-Fi chips, keys and what is
missing.

## First steps

The first login opens a short welcome with these shortcuts. `Super` is the Windows
key, or `Command` on a Mac. Sway starts with an empty screen, so begin with
`Super+Space`.

| Press | To |
| --- | --- |
| `Super+Space` | Search tools, settings and apps |
| `Super+/` | See every shortcut |
| `Super+r` | Read about cui-linux, offline |
| `Super+t` | Change the theme |
| `Ctrl+Shift+v` | Paste in a terminal |
| `Super+y` | Select and copy text with the keyboard |
| `Super+v` | Paste something copied before |
| `Super+h j k l` | Move between panes |
| `Super+Return` | Open a terminal |
| `Super+Escape` | Lock the screen |

![Command palette](docs/screenshots/palette.png)

Over SSH from Windows or macOS, press `Ctrl+g` and then the key, instead of
`Super` and the key.

To set your own shortcuts, edit `~/.config/cui/keys.conf` and run
`cui-keys apply`. See [Shortcuts](docs/shortcuts.md).

![Shortcut list](docs/screenshots/shortcuts.png)

## Why Sway is optional

The standard session shows one full-screen terminal, and Zellij divides it into
panes. That is enough for terminal work. A graphical app, such as a browser,
covers the terminal until you close it.

[Sway](https://swaywm.org) is a tiling window manager: it places every window,
terminal or graphical, side by side. `--gui` adds it as a second choice on the
login screen. The terminal session stays the default.

| | Terminal session | Sway session |
| --- | --- | --- |
| Graphical apps | One at a time, full screen | Side by side with everything else |
| Several screens | One screen, or one picture stretched over all | Separate content on each, with saved layouts |
| Laptop volume and brightness keys | No; use `Super` shortcuts | Yes |
| Screenshots, notifications, screen sharing | No | Yes |
| Automatic lock when idle | No | After 10 minutes |
| Theme and shortcuts | The same | The same |

It is optional because it is not needed for terminal work, and it adds packages
to install and keep updated. Choose `--gui` if you use a browser next to your
terminal or work with several monitors. You can add it later by running
`sudo ./install.sh --gui`.

## Over SSH

    ssh -t you@computer cui-ssh

opens the workspace on another computer, or returns to the one you left there.
See [SSH](docs/ssh.md).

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
- With several screens, the terminal session uses the one connected last. Sway uses
  all of them. See [Several screens](docs/monitors.md).
- There is no automatic login, and the screen locks before the computer sleeps.
- `Ctrl+Alt+F2` always opens a plain text console, except while locked.

## Documentation

| Page | Contents |
| --- | --- |
| [Shortcuts](docs/shortcuts.md) | Defaults, how to change them, and the mouse |
| [SSH](docs/ssh.md) | The session over SSH, and `--server` |
| [Several screens](docs/monitors.md) | Monitors, docks and saved layouts |
| [Ubuntu](docs/ubuntu.md) | What differs from Debian |
| [Intel Macs](docs/macs.md) | MacBook Pro 2015 and Mac mini 2010-2014 |
| [Remote desktop](docs/remote-desktop.md) | Screen sharing, RDP and VNC |
| [Health check](docs/doctor.md) | What `cui-doctor` checks |
| [Themes](docs/themes.md) | Included themes, making your own, design sources |
| [Troubleshooting](docs/troubleshooting.md) | Login, network, apps, undoing changes |
| [Memory](docs/memory.md) | How memory is measured, and results |
| [Testing](docs/testing.md) | The test VM, and what is still untested |
| [Project layout](docs/layout.md) | Where everything is, and updating pinned software |

## License

See [LICENSE](LICENSE).
