# Testing

    tests/lint.sh            shellcheck and formatting
    tests/smoke.sh minimal   full install and login test in the VM
    tests/smoke.sh gui       the same with --gui
    tests/screenshots.sh     retake docs/screenshots (after a --gui install)

## Test VM

`tests/vm.sh` drives a plain QEMU/KVM machine. It does not use libvirt.

On Fedora: `sudo dnf install qemu-kvm qemu-img xorriso socat cpio ShellCheck shfmt`.

Download `debian-13.8.0-amd64-netinst.iso` from
<https://cdimage.debian.org/debian-cd/current/amd64/iso-cd/> and compare its
SHA256 with the `SHA256SUMS` file there. Put it in `../iso/` next to this
repository, or set `CUI_ISO`.

    tests/vm.sh build        unattended install into a read-only base image
    tests/vm.sh reset        back to the clean checkpoint
    tests/vm.sh start        boot, and wait for SSH
    tests/vm.sh push         copy the repository into the VM
    tests/vm.sh save NAME    keep the current disk; reset NAME returns to it
    tests/vm.sh shot X.png   screenshot; key and type simulate the keyboard

Everything is stored in `~/.cache/cui-linux-vm`. The guest account is `tester`
with password `tester` and passwordless sudo. SSH listens on 127.0.0.1 only.

## What the VM cannot show

- Wi-Fi, vendor firmware and Bluetooth, including Bluetooth audio
- Brightness, lid, battery and power profiles
- Real suspend and resume. The virtual display does not come back after S3, and
  one test VM crashed shortly after waking. Locking before sleep was tested with
  the kernel's `pm_test` mode, which stops before the hardware sleeps.
- GPU-accelerated rendering. The VM renders in software, which uses more memory
  and can leave stale frames in Sway screenshots.
- Audible sound

Check these by hand on a real laptop. For the lock, close the lid, open it, and
confirm that a password prompt appears before anything else.
