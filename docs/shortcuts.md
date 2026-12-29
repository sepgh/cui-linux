# Keyboard shortcuts

Every shortcut uses the `Super` (Windows) key. Terminal programs do not use it,
so nothing is taken away from Neovim, Yazi, btop or the shell. The same list
works in the terminal session and in Sway.

If `Super` does not arrive, as is common over SSH from Windows or macOS, press
`Ctrl+g`, let go, and press the key alone: `Ctrl+g` and then `Space` opens the
palette. See [Shortcuts without Super](ssh.md#shortcuts-without-super). In Sway
itself this is not available, because it would take `Ctrl+g` from every app.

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
| `Super+arrows` or `h j k l` | Move the focus |
| `Super+Shift+arrows` or `h j k l` | Move the pane or window |
| `Super+Ctrl+arrows` or `h j k l` | Make it larger on that side; to shrink it, enlarge its neighbor |
| `Super+Tab` | Next pane or window |
| `Super+y`, `Super+v` | [Copy with the keyboard, paste from history](#copy-and-paste) |
| `Super+PageUp` `PageDown` | Scroll the output |
| `Super+f` `o` `q` | Fullscreen, float, close |
| `Super+c`, `Super+1`-`9` | New tab, go to tab (workspaces in Sway) |
| `Super+=` `-` `0` | Volume up, down, mute |
| `Super+]` `[` | Brightness up, down |

`Super+.`, `Super+Shift+.` and `Super+,` move between [screens](monitors.md) in
Sway.

Only in Sway:

| Shortcut | Action |
| --- | --- |
| `Super+Shift+1`-`9` | Send the window to a workspace |
| `Super+Shift+a` `w` | Copy a screenshot of the screen (all) or the window |
| `Super+Shift+s`, `Print` | Copy a screenshot of a region; this one needs the mouse |
| `Super+Backspace` | Close notifications |
| `Super+Shift+v`, `Super+s` | Split direction, tabs |
| `Super+Shift+c` | Reload the configuration |

The laptop's volume, brightness and keyboard light keys also work in Sway. The
terminal session cannot see them, because cage has no key bindings.

## Copy and paste

| To | Press |
| --- | --- |
| Paste in a terminal | `Ctrl+Shift+v` |
| Copy text you selected with the mouse | Nothing: selecting it copies it. `Ctrl+Shift+c` works too |
| Copy without a mouse | `Super+y`, then see below |
| Paste something you copied earlier | `Super+v`, choose it, `Enter` |
| Copy, cut, paste in graphical apps | `Ctrl+c`, `Ctrl+x`, `Ctrl+v` |
| Open a link on the screen | `Ctrl+Shift+o`, then the letters shown next to it |

In a terminal, `Ctrl+c` stops the running program, so copying needs `Shift`.

`Super+y` shows the output of the terminal and lets you move through it:

1. Go to the start with the arrows, or search with `/`.
2. Press `v` and move to select text, or `V` to select whole lines.
3. Press `Enter` to copy. Without a selection, this copies the current line.

`q` closes it without copying. It also works [over SSH](ssh.md), if your terminal
accepts copied text (OSC 52).

`Super+v` lists what you copied since you logged in. The list is kept in memory
only. Anything you copy is in it, including passwords, unless the password
manager marks them as secret. `cui-clipboard clear` empties it.

In Sway, copied text stays available after you close the program it came from. In
the terminal session this holds for text copied in the terminal, but not for text
copied in a graphical app.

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

Zellij is locked at start, so programs receive every other key. `Ctrl+g` twice
unlocks it for less common work, and the bottom bar then shows the keys: `p`
panes, `t` tabs, `r` resize, `s` scroll and search. `Esc` locks it again.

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
