# Troubleshooting

Start with `cui-doctor`. It checks the usual suspects and gives hints; see
[Health check](doctor.md).

**Login returns to the login screen.** Press `Ctrl+Alt+F2`, log in on the text
console and read `~/.local/state/cui/session.log`. The system side is in
`journalctl -b -u greetd`.

**No text console.** `Ctrl+Alt+F1` to `F6` work in both sessions, except while
the screen is locked.

**Undo the graphical login.** Run `sudo systemctl disable greetd`, then reboot.
You get a plain text login. `cui-session tui` still starts the session from there.

**No network after the reboot.** Run `nmtui` and activate or add the connection.
The installer's original file is in
`/var/lib/cui-linux/backups/<date>/etc/network/interfaces`.

**A graphical app does not open.** Read `~/.local/state/cui/apps.log`.

**An app hides the terminal.** That is how cage works: close the app to return.
Use the Sway session for several visible windows.

**A setting changed in the repo is not applied.** The installer keeps files that
were edited after it installed them, and prints a warning. Delete your copy and
its record under `/var/lib/cui-linux/dotfiles/`, then run the installer again.
btop saves its own settings, so its file often counts as edited.

**Brightness keys do nothing in the terminal session.** cage has no key
bindings. Use the palette entry Brightness.

**Wrong keyboard layout.** The session uses `/etc/default/keyboard`. Change it
with `sudo dpkg-reconfigure keyboard-configuration` and log in again.
