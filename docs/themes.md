# Themes

One small file sets the colors of the whole system: foot, Zellij, Yazi, btop,
Neovim, fzf, Lazygit, nmtui, Sway, the status bar, notifications, the lock
screen, the wallpaper and GTK apps.

Press `Super+t` to choose. The session changes as you move through the list;
`Enter` keeps a theme and `Esc` goes back.

| Theme | Look |
| --- | --- |
| `aurora` (default) | Night-sky violet, made for this project |
| `ember` | Warm charcoal and apricot, made for this project |
| `porcelain` | Light, based on Radix Colors |
| `graphite` | True greys with one blue accent, made for this project |
| `tokyo-night` | Port of the well-known editor theme |

## Make your own

    cui-theme new ocean aurora                  copy aurora to a new theme
    nvim ~/.config/cui/themes/ocean.theme       change the colors
    cui-theme check ocean                       test that text is readable
    cui-theme apply ocean                       use it

A theme is a list of `name=value` lines:

| Key | Used for |
| --- | --- |
| `name`, `variant` | Display name; `dark` or `light` |
| `bg` | Main background |
| `panel` | Bars and panels |
| `raised` | Selected rows, inactive tabs |
| `line` | Quiet borders |
| `faint` | Comments, hints, borders of unfocused panes |
| `muted`, `text` | Secondary text, main text |
| `accent`, `on_accent` | Focus and active items; text on top of them |
| `red` `orange` `yellow` `green` `cyan` `blue` `purple` `pink` | Status and syntax |

To change a built-in theme, make a file with the same name in
`~/.config/cui/themes`. Yours is used first. To add a theme to this project,
put it in `themes/` and run the installer again.

`cui-theme check` measures WCAG contrast: 7:1 for main text, 4.5:1 for other
text and colors, 3:1 for `faint`. All included themes pass.

## How it works

`cui-theme` fills the files in `templates/` and writes them to `~/.config`.
In a template, `{{bg}}` is `100f18`, `{{#bg}}` is `#100f18` and `{{rgb:bg}}` is
`16 15 24`. Running programs are recolored in place. GTK apps and open fzf
menus change the next time they start.

Generated files say so in their first line. If one of those paths already holds
a file of your own, `cui-theme` leaves it alone and says so.

The login and lock screens belong to the whole computer, so they change only
when you ask:

    cui-theme console ember | sudo tee /etc/cui-linux/vtrgb
    sudo reboot

## Design sources

The look follows ideas from published design systems. No colors were copied
except where a theme says so.

- [Radix Colors](https://www.radix-ui.com/colors/docs/palette-composition/understanding-the-scale):
  every color has one job, from background through border to text. The keys above
  follow that order, and `porcelain` uses Radix values.
- [Linear](https://linear.app/now/how-we-redesigned-the-linear-ui): build a theme
  from a base, one accent and a contrast target. Here one accent marks focus
  everywhere, and contrast is checked by a tool.
- [Vercel Geist](https://vercel.com/geist/colors): neutral, high-contrast
  surfaces. This is the idea behind `graphite`.
- [Raycast](https://manual.raycast.com/themes): one searchable palette as the way
  to reach everything, with themes as small shareable files.
- [Tokyo Night](https://github.com/folke/tokyonight.nvim): colors of `tokyo-night`.
