# Project layout

    greetd + tuigreet  ->  cage  ->  foot  ->  Zellij
    login                  display   terminal  panes and tabs

| Path | Contents |
| --- | --- |
| `install.sh`, `lib/` | Installer |
| `mac.sh`, `etc/mac/` | [Hardware support for Intel Macs](macs.md) |
| `uninstall.sh` | Undoes the installer |
| `packages/*.list` | Debian and Ubuntu packages for each profile; `firmware.list` is for Debian, `firmware-ubuntu.list` for Ubuntu |
| `packages/upstream.list` | Pinned releases that are not in Debian |
| `etc/` | System configuration |
| `dotfiles/` | User configuration, copied to `/etc/skel` and your home |
| `themes/`, `templates/` | Theme colors, and the files they are filled into |
| `keys/default.conf` | Default shortcuts |
| `bin/` | The commands below |
| `tests/` | Lint, smoke test, screenshots and test VM |

| Command | Purpose |
| --- | --- |
| `cui-palette` | Command palette. Add tools in `~/.config/cui/palette.tsv` |
| `cui-welcome` | The first shortcuts to know; opens at the first login |
| `cui-about` | This documentation, offline |
| `cui-theme` | Choose, make and check themes |
| `cui-keys` | List and load shortcuts |
| `cui-copy`, `cui-clipboard` | [Copy with the keyboard, clipboard history](shortcuts.md#copy-and-paste) |
| `cui-ssh` | [The session over SSH](ssh.md) |
| `cui-screens` | [Screens and saved layouts](monitors.md) |
| `cui-doctor` | [Health check](doctor.md) |
| `cui-monitor` | btop with every box |
| `cui-console` | Larger login text on high-resolution screens; runs at startup |
| `cui-power` | Brightness, power profile, lock, suspend, power off |
| `cui-bluetooth`, `cui-services` | Menus for Bluetooth and systemd |
| `cui-osd` | Volume and brightness with an on-screen bar |
| `cui-ram` | Memory report |
| `cui-session` | Starts a session; used by the login screen |

## Update Zellij, Yazi or the icon font

They do not update through APT. Change the version, SHA256 and URL in
`packages/upstream.list`, then run the installer again. It refuses a download
whose checksum does not match.
