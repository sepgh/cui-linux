# About cui-linux

A keyboard-driven, terminal-first desktop on plain Debian or Ubuntu. No GNOME, no
KDE: you log in to a workspace made of terminals, and everything else is one
search away.

## How to use it

Press `Super+Space`, type what you want, press `Enter`. That one shortcut finds
every tool, setting and app. `Super` is the Windows key, or `Command` on a Mac.

`Ctrl+Shift+v` pastes in a terminal, `Super+y` copies text without a mouse, and
`Super+v` shows what you copied before.

`Super+/` lists all the other shortcuts, and `Super+t` changes the colors of
everything at once.

## Two sessions

Press `F3` at the login screen to choose:

- **Terminal**: a full-screen workspace with a system monitor, a file manager and
  a shell. Light, and the default.
- **Sway**: windows side by side, for browsers and other graphical apps. It
  starts with an empty screen. It is there if you installed with `--gui`.

`cui-ssh` opens the terminal workspace from another computer. There, press
`Ctrl+g` and then the key, instead of `Super` and the key.

## What is inside

| Tool | For |
| --- | --- |
| Zellij | Panes and tabs |
| Yazi | Files |
| Neovim | Editing text |
| btop | CPU, memory and processes |
| Lazygit | Git |
| fzf | The search behind every menu |

## Make it yours

- `~/.config/cui/keys.conf`: your shortcuts
- `~/.config/cui/themes/`: your themes; `cui-theme new NAME` starts one
- `~/.config/cui/palette.tsv`: what the palette lists

## If something is wrong

Run `cui-doctor`. It checks Wi-Fi, sound, graphics, sleep and firmware.

Project page: <https://github.com/sepgh/cui-linux>
