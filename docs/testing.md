# Testing

    tests/lint.sh            shellcheck, formatting, themes, shortcuts, links
    tests/smoke.sh minimal   full install and login test in the VM
    tests/smoke.sh gui       the same with --gui
    tests/smoke.sh server    the same with --server
    tests/screenshots.sh     retake docs/screenshots (after a --gui install)

Each smoke test also opens the session over SSH, drops the connection, returns to
it, and ends by uninstalling. The `gui` test plugs a second screen in and out.
GitHub runs `tests/lint.sh` on every push; the VM tests run only on your computer.

To run several at once, give each its own directory and port, for example
`CUI_VM_DIR=~/.cache/cui-vm-2 CUI_VM_PORT=2223`, with `base.qcow2`,
`id_ed25519` and `id_ed25519.pub` linked from the first.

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
    tests/vm.sh window       the same, in a window that you can use
    tests/vm.sh push         copy the repository into the VM
    tests/vm.sh save NAME    keep the current disk; reset NAME returns to it
    tests/vm.sh shot X.png   screenshot; key and type simulate the keyboard

For Ubuntu, download `ubuntu-26.04-server-cloudimg-amd64.img` from
<https://cloud-images.ubuntu.com/releases/resolute/release/>, compare its SHA256,
and build in a directory of its own:

    export CUI_VM_DIR=~/.cache/cui-vm-ubuntu CUI_VM_PORT=2226
    CUI_ISO=path/to/that.img tests/vm.sh build-ubuntu
    tests/smoke.sh minimal

This is Ubuntu's ready-made server image, not its installer.

Everything is stored in `~/.cache/cui-linux-vm`. The guest account is `tester`
with password `tester` and passwordless sudo. SSH listens on 127.0.0.1 only.

## What the VM cannot show

- Real Wi-Fi cards, vendor firmware and Bluetooth, including Bluetooth audio.
  Joining a WPA2 network was tested by hand with a simulated card.
- Brightness, lid, battery and power profiles
- Real suspend and resume. The virtual display does not come back after S3, and
  one test VM crashed shortly after waking. Locking before sleep was tested with
  the kernel's `pm_test` mode, which stops before the hardware sleeps.
- GPU-accelerated rendering. The VM renders in software, which uses more memory
  and can leave stale frames in Sway screenshots.
- Real monitors, docks and the lid switch. The second screen is a virtual one that
  the kernel switches on and off.
- Audible sound

Check these by hand on a real laptop. For the lock, close the lid, open it, and
confirm that a password prompt appears before anything else.
