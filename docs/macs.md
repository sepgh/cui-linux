# Intel Macs

Install Debian and cui-linux as usual, then add the hardware support:

    sudo ./install.sh --gui
    sudo ./mac.sh --dry-run
    sudo ./mac.sh
    sudo reboot

`mac.sh` recognizes the model and the Wi-Fi chip, and adds only what they need.

| Mac | What it adds |
| --- | --- |
| MacBook Pro 13" Early 2015 (A1502, `MacBookPro12,1`) | A fix for waking up right after going to sleep; video decoding for Sway |
| Mac mini 2010-2014 (A1347, `Macmini4,1` to `Macmini7,1`) | A Wi-Fi driver, if the chip needs one; video decoding for Sway (2011 and later) |

**It has not been tried on real Macs yet.** The installation was tested in a
virtual machine that reports these model names. The sleep fix follows
[bug reports](https://bugs.launchpad.net/ubuntu/+source/linux/+bug/1507472) for
this MacBook. Please report what `cui-doctor` says on yours.

## Start the installer

Write the Debian image to a USB stick, hold `Option` while the Mac starts, and
choose "EFI Boot". Back up first: "use entire disk" erases macOS.

Connect a Mac mini by network cable, because its Wi-Fi may not work until
`mac.sh` has run.

## Wi-Fi

| Chip | Driver |
| --- | --- |
| BCM43602 and others that Debian supports | None needed |
| BCM4360, BCM4352 (expected in the 2014 Mac mini) | `wl`, from Broadcom. Closed source, no longer updated by Broadcom, and rebuilt on this computer at every kernel update |
| BCM4331, BCM4322 | `b43`. Its package downloads the firmware while it is installed |

On Debian, both drivers need the `contrib` and `non-free` sections, which the script
switches on only in these cases. If you have a network cable, `--wifi none` is the
simpler and safer choice.

## High-resolution screens

This works on every computer, without `mac.sh`. The sessions draw at double size
on screens with 192 dots per inch or more, and so does the login screen. To choose
another size for the terminal session: `cui-screens scale 1.5`, or `auto`.

## Keys

`Command` is `Super`. The top row controls brightness and volume in Sway, as
printed. Hold `fn` for `F1` to `F12`, for example `fn+F3` at the login screen to
choose a session. The terminal session cannot see the brightness and volume keys;
use `Super+[` `]` and `Super+-` `=`.

## What is missing

- The MacBook's camera needs a driver that is not in Debian.
- With the sleep fix, a USB keyboard or mouse cannot wake the MacBook. Open the
  lid or press the power button.
