# Keyboard shortcuts

Every shortcut uses the `Super` (Windows) key. Terminal programs do not use it,
so nothing is taken away from Neovim, Yazi, btop or the shell. The same list
works in the terminal session and in Sway.

The welcome at the first login shows the most useful ones; `cui-welcome` opens it
again. Press `Super+/` at any time to search the shortcuts that are active now.

## Defaults

| Shortcut | Action |
| --- | --- |
| `Super+Space`, `Alt+Space` | Command palette |
| `Super+/` | Shortcut list |
| `Super+r` | Read about cui-linux: this documentation, offline |
| `Super+Return` | New terminal |
| `Super+e` `i` `g` `m` | Files, Neovim, Lazygit, system monitor |
| `Super+t` | Choose a theme |
| `Super+n` `a` `b` | Network, audio, Bluetooth |
| `Super+d` | Screens and layouts |
| `Super+p` | Power menu |
| `Super+Escape` | Lock |
| `Super+Shift+e` | Log out |
| `Super+h j k l` or arrows | Move the focus (add `Shift` and a letter to move the pane) |
| `Super+f` `o` `q` | Fullscreen, float, close |
| `Super+c`, `Super+1`-`9` | New tab, go to tab (workspaces in Sway) |
| `Super+=` `-` `0` | Volume up, down, mute |
| `Super+]` `[` | Brightness up, down |

`Super+.`, `Super+Shift+.` and `Super+,` move between [screens](monitors.md) in
Sway.

Sway adds `Super+Shift+1`-`5` (send window to workspace), `Super+v` (split
direction), `Super+s` (tabs), `Super+Shift+c` (reload), `Print` (screenshot) and
the laptop's volume and brightness keys. The terminal session cannot see those
laptop keys, because cage has no key bindings.

## Change them

Edit `~/.config/cui/keys.conf`. Your lines are added to the defaults and win
over them:

    # Open a command in a floating pane
    Super+w = run nvim ~/notes.md
    # Start a graphical program
    Super+u = open mousepad
    # Move an action to another key
    Super+x = close
    Super+q = none

Then:

    cui-keys check     find mistakes
    cui-keys apply     load the shortcuts

They also load at every login. `cui-keys actions` prints everything you can bind.

A shortcut needs `Super`, `Alt` or `Ctrl`. Add `Shift` if you like, and end with
a letter, a digit, `F1`-`F12`, or one of: `Space Return Escape Tab Slash Minus
Equal Comma Dot Semicolon BracketLeft BracketRight Left Right Up Down Home End
PageUp PageDown Delete Backspace`. `Alt` and `Ctrl` shortcuts are taken from the
programs inside the terminal, so prefer `Super`.

The defaults are in `/usr/local/share/cui-linux/keys/default.conf`
(`keys/default.conf` in this repository).

## Zellij

Zellij is locked at start. `Ctrl+g` unlocks it for less common work, and the
bottom bar then shows the keys: `p` panes, `t` tabs, `r` resize, `s` scroll and
search. `Ctrl+g` again locks it.

Select text with the mouse to copy it. `Ctrl+Shift+v` pastes.

## Mouse

The keyboard reaches everything, but the mouse works too, also over SSH:

| Do | Result |
| --- | --- |
| Click a pane or tab | Go to it |
| Scroll | Scroll the output, list or file |
| Drag over text | Select and copy it |
| Drag a floating pane's border | Move it |
| Click in Yazi, btop, Lazygit, Neovim or the palette | Select, open or press |

Hold `Shift` to let the terminal itself select text. In Sway, hold `Super` and
drag to move a floating window, or drag with the right button to resize it. nmtui
and the text consoles (`Ctrl+Alt+F2`) have no mouse support.

## Always available

| Shortcut | Action |
| --- | --- |
| `Ctrl+Alt+F2` | Text console, for recovery |
| `Ctrl+Alt+F7` | Back to the session |

## Shell

| Key | Action |
| --- | --- |
| `Ctrl+r`, `Ctrl+t`, `Alt+c` | Search history, files, directories |
| `y` | Yazi; the shell follows to the last directory |
| `lg`, `v` | Lazygit, Neovim |
