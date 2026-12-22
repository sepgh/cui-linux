# Screen sharing and remote desktop

For terminal work, [SSH](ssh.md) is the better way in. This page is about
pictures of the desktop. It needs the Sway session (`--gui`).

| Task | State |
| --- | --- |
| Share a screen from an app | Works, nothing to install |
| Control another computer over RDP | Works with FreeRDP |
| Control this computer over VNC | Works with wayvnc |
| Control this computer over RDP | Does not work |

All of this was tested in the test VM.

## Share a screen

Choose screen sharing in the app. The desktop dims: click the screen to share.
Single windows cannot be shared. The test used the desktop portal, which is also
what browsers use, but no browser or meeting service was tried.

## Control another computer over RDP

    sudo apt install freerdp3-wayland
    wlfreerdp3 /v:COMPUTER /u:NAME /size:1600x900

It asks for the password. The first time, compare the certificate it shows.

## Control this computer

    sudo apt install wayvnc

In a terminal in the Sway session:

    wayvnc 127.0.0.1 5900

On the other computer, open a tunnel, then connect a VNC viewer to
`localhost:5900`:

    ssh -L 5900:127.0.0.1:5900 you@computer

Keep the address `127.0.0.1`. Without it, or with another one, anybody on the
network could control the session, because there is no password. Other accounts
on this computer can still connect, so stop wayvnc when you are done.

## Why not RDP

Sway's desktop portal can share the screen but cannot accept remote keyboard and
mouse input, which RDP servers made for GNOME and KDE need. Placing xrdp in front
of wayvnc was tried: the login worked, but the two did not agree on a connection.
