# The session over SSH

The same workspace, with the same tools, theme and palette, works over SSH:

    ssh -t you@computer cui-ssh

If this project is also installed where you sit, `cui-ssh you@computer` does the
same. Running it again returns to the session you left, with every program still
open, even after the connection dropped.

| To | Do |
| --- | --- |
| Leave and keep everything running | Close the terminal, or press `Ctrl+g`, `o`, `d` |
| End the session | `cui-ssh stop` |
| Open it at every SSH login | `cui-ssh autostart on` (`off` to undo) |
| Log in once without it | `ssh -t you@computer CUI_NO_AUTOSTART=1 bash -l` |

Autostart affects interactive logins only. `scp`, `rsync`, `git` and
`ssh computer command` work as before. If the session cannot start, you get the
normal shell.

This session is separate from the one on the computer's own screen. Do not start
plain `zellij` over SSH: it would join the session on that screen.

## On a server

    sudo ./install.sh --server

installs the tools, themes and the SSH session, and nothing else: no login
screen, sound, graphics, firmware or power settings. The network configuration
is not touched. To log in over SSH you need an SSH server, which Debian offers
during its installation (or `sudo apt install openssh-server`).

## What depends on your terminal

- **Shortcuts.** `Alt+Space` opens the palette in most terminals. `Super`
  shortcuts arrive only if your terminal supports the kitty keyboard protocol
  (foot, kitty, Ghostty, WezTerm and others) and your desktop does not use the
  key itself. Otherwise add `Alt` shortcuts in
  [`keys.conf`](shortcuts.md#change-them).
- **Icons.** They need a Nerd Font on the computer where you sit.
- **Colors.** Your terminal takes on the theme and gets its own colors back
  afterwards. If the connection drops, run `reset` or open a new window.
  `CUI_SSH_COLORS=0` turns this off.
- **Copying.** Selected text goes to your local clipboard if the terminal allows
  OSC 52. Some ask first, and some need it switched on.
- **Mouse.** Works as it does locally; see [Mouse](shortcuts.md#mouse).

Graphical apps do not open over SSH.
