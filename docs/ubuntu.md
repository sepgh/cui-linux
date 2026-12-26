# Ubuntu

cui-linux supports Ubuntu Server 26.04 LTS. Setup, shortcuts and themes are the
same as on Debian. These parts differ:

| Part | On Ubuntu |
| --- | --- |
| Network | Ubuntu describes it in `/etc/netplan/`. The script adds `90-cui-linux.yaml`, which hands those connections to NetworkManager at the next reboot. Your own files there stay as they are |
| Firmware | One large package, `linux-firmware`, instead of Debian's separate ones |
| Packages | Most come from Ubuntu's `universe` section, which is on by default. If it is off, the script stops and tells you how to switch it on |
| Updates | Ubuntu installs security updates by itself. If that is running, the script waits up to five minutes for it |
| Snap | Ubuntu Server includes it. cui-linux does not use it and does not remove it |
| [Intel Macs](macs.md) | The extra Wi-Fi drivers come from Ubuntu's `restricted` and `multiverse` sections |

## If the network is missing after the reboot

Log in on the computer itself and undo the change:

    sudo rm /etc/netplan/90-cui-linux.yaml
    sudo reboot

`uninstall.sh` removes the same file.

## Other versions

Ubuntu 24.04 lacks `lazygit` and `tuigreet`, and its `cage` and `sway` are older.
The script refuses it, along with every other version.
