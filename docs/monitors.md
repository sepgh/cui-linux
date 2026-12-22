# Several screens

## Terminal session

It uses one screen: the one connected last. Plug in a monitor and the session
moves there; unplug it and the session returns to the laptop.

To stretch the session over all screens instead, run `cui-screens mode all` and
log in again. Panes can then lie across the gap between two screens.

For separate content on each screen, use Sway.

## Sway

| Shortcut | Action |
| --- | --- |
| `Super+.` | Go to the next screen |
| `Super+Shift+.` | Send the window to the next screen |
| `Super+,` | Send the whole workspace to the next screen |
| `Super+d` | Screens menu |

The menu can:

- **arrange** screens with the mouse: position, scale and rotation
- **save** the arrangement under a name, such as `desk`
- switch a screen **off** or **on**
- **forget** a saved arrangement

A saved arrangement is applied whenever exactly those screens are connected, so
one for the desk and one for travel can live side by side. They are small text
files in `~/.config/kanshi/profiles`.

With the lid closed and another screen on, Sway carries on there. The computer
does not sleep while another screen is connected.
