#!/usr/bin/env bash
# Disposable Debian 13 or Ubuntu 26.04 test VM: a read-only base image plus a throwaway overlay.
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VM=${CUI_VM_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cui-linux-vm}
PORT=${CUI_VM_PORT:-2222}
RAM=${CUI_VM_RAM:-3072}
CUI_VM_SIZE=${CUI_VM_SIZE:-1280x800}
MODEL=${CUI_VM_MODEL:-}
HEADS=${CUI_VM_HEADS:-1}
DISPLAY_ARGS=(-display none -audiodev "none,id=snd0")
BASE=$VM/base.qcow2
OVERLAY=$VM/overlay.qcow2
PIDFILE=$VM/qemu.pid
MONITOR=$VM/monitor.sock
KEY=$VM/id_ed25519
SSH_OPTS=(-i "$KEY" -o IdentitiesOnly=yes -o StrictHostKeyChecking=no
	-o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=3)

usage() {
	cat <<USAGE
Usage: tests/vm.sh COMMAND
  build          unattended netinst into the base image (run once)
  build-ubuntu   the same from an Ubuntu server cloud image in CUI_ISO
  reset [NAME]   discard all VM changes; return to the clean (or a saved) checkpoint
  save NAME      save the current disk as a named checkpoint (stops the VM)
  start | stop   boot the overlay / shut it down
  window         like start, but in a window on your desktop, with sound
  wait           wait until SSH answers
  ssh [CMD...]   run a command in the VM, or open a shell
  push           copy the repo to ~/cui-linux in the VM
  key KEY...     press keys, e.g. key ret ctrl-g alt-spc
  type TEXT      type text on the VM keyboard
  shot FILE [N]  save a PNG screenshot, optionally of screen N (from 0)
  screen N on|off  plug in or unplug screen N (needs CUI_VM_HEADS=2 at start)
  click          left-click where the mouse pointer is
  mouse DX DY    move the mouse pointer
  tty [CMD...]   like ssh, with a 150x45 terminal even when run from a script
  status         show whether the VM is running
Environment: CUI_ISO CUI_VM_DIR CUI_VM_PORT CUI_VM_RAM CUI_VM_SIZE CUI_VM_HEADS CUI_VM_MODEL
USAGE
}

die() {
	echo "vm.sh: $*" >&2
	exit 1
}

running() {
	local pid
	[[ -r $PIDFILE ]] || return 1
	pid=$(<"$PIDFILE")
	# Guard against a recycled PID: it must be a QEMU using our directory.
	[[ -r /proc/$pid/cmdline ]] && tr '\0' ' ' <"/proc/$pid/cmdline" | grep -qF "$PIDFILE"
}

find_iso() {
	local isos
	if [[ -n ${CUI_ISO:-} ]]; then
		echo "$CUI_ISO"
		return
	fi
	shopt -s nullglob
	isos=("$REPO"/../iso/debian-13.*-amd64-netinst.iso)
	((${#isos[@]})) || die "no netinst ISO found; set CUI_ISO"
	echo "${isos[-1]}"
}

# vmport=off: its absolute mouse would ignore the relative moves of cmd "mouse".
qemu() {
	# Commas in a value are written twice.
	[[ -z $MODEL ]] || set -- "$@" -smbios "type=1,manufacturer=Apple Inc.,product=${MODEL//,/,,}"
	qemu-system-x86_64 -name cui-linux-test -machine q35,accel=kvm,vmport=off -cpu host -smp 4 -m "$RAM" \
		-device "virtio-vga,xres=${CUI_VM_SIZE%x*},yres=${CUI_VM_SIZE#*x},max_outputs=$HEADS,id=gpu" "${DISPLAY_ARGS[@]}" -device virtio-rng-pci \
		-device intel-hda -device hda-duplex,audiodev=snd0 \
		-monitor "unix:$MONITOR,server,nowait" -pidfile "$PIDFILE" "$@"
}

monitor() {
	running || die "VM is not running"
	printf '%s\n' "$1" | socat -t0.2 - "UNIX-CONNECT:$MONITOR" >/dev/null
}

cmd_build() {
	local iso work pub
	[[ ! -e $BASE ]] || die "$BASE exists; remove it by hand to rebuild"
	! running || die "VM is running"
	iso=$(find_iso)
	mkdir -p "$VM"
	[[ -f $KEY ]] || ssh-keygen -q -t ed25519 -N '' -C cui-linux-vm -f "$KEY"
	pub=$(<"$KEY.pub")
	work=$(mktemp -d "$VM/build.XXXXXX")
	xorriso -osirrox on -indev "$iso" \
		-extract /install.amd/vmlinuz "$work/vmlinuz" \
		-extract /install.amd/initrd.gz "$work/initrd.gz" 2>/dev/null
	chmod u+w "$work"/*
	sed "s|@SSH_PUBKEY@|$pub|" "$REPO/tests/vm/preseed.cfg" >"$work/preseed.cfg"
	# The kernel accepts concatenated cpio archives, so append the preseed file.
	(cd "$work" && echo preseed.cfg | cpio --quiet -o -H newc | gzip >>initrd.gz)
	qemu-img create -q -f qcow2 "$work/base.qcow2" 16G
	echo "Installing; serial log: $VM/install.log"
	qemu -drive "file=$work/base.qcow2,if=virtio,discard=unmap,cache=unsafe" \
		-cdrom "$iso" -nic user,model=virtio-net-pci -no-reboot \
		-serial "file:$VM/install.log" \
		-kernel "$work/vmlinuz" -initrd "$work/initrd.gz" \
		-append "auto=true priority=critical DEBIAN_FRONTEND=text console=ttyS0,115200 ---"
	mv "$work/base.qcow2" "$BASE"
	chmod 444 "$BASE"
	rm -rf "$work"
	cmd_reset
}

# Ubuntu publishes ready-made server images; cloud-init sets up the test account
# and the full kernel that the Ubuntu Server installer would install.
cmd_build-ubuntu() {
	local work
	[[ ! -e $BASE ]] || die "$BASE exists; remove it by hand to rebuild"
	[[ -r ${CUI_ISO:-} ]] || die "set CUI_ISO to ubuntu-26.04-server-cloudimg-amd64.img"
	mkdir -p "$VM"
	[[ -f $KEY ]] || ssh-keygen -q -t ed25519 -N '' -C cui-linux-vm -f "$KEY"
	work=$(mktemp -d "$VM/build.XXXXXX")
	sed "s|@SSH_PUBKEY@|$(<"$KEY.pub")|" "$REPO/tests/vm/cloud-config.yaml" >"$work/user-data"
	echo "instance-id: cui-linux-test" >"$work/meta-data"
	xorriso -as mkisofs -quiet -V cidata -J -r -o "$work/seed.iso" "$work/user-data" "$work/meta-data"
	qemu-img convert -O qcow2 "$CUI_ISO" "$work/base.qcow2"
	qemu-img resize -q "$work/base.qcow2" 16G
	echo "Preparing; serial log: $VM/install.log"
	qemu -drive "file=$work/base.qcow2,if=virtio,discard=unmap,cache=unsafe" \
		-cdrom "$work/seed.iso" -nic user,model=virtio-net-pci -serial "file:$VM/install.log"
	mv "$work/base.qcow2" "$BASE"
	chmod 444 "$BASE"
	rm -rf "${work:?}"
	cmd_reset
}

checkpoint() {
	[[ $1 =~ ^[a-z0-9-]+$ ]] || die "checkpoint names use a-z, 0-9 and -"
	echo "$VM/save-$1.qcow2"
}

cmd_save() {
	local file
	file=$(checkpoint "$1")
	cmd_stop
	cp --reflink=auto "$OVERLAY" "$file"
	echo "Saved checkpoint $1"
}

cmd_reset() {
	local file
	if (($#)); then
		file=$(checkpoint "$1")
		[[ -f $file ]] || die "no checkpoint named $1"
		cmd_stop
		cp --reflink=auto "$file" "$OVERLAY"
		echo "Reset to checkpoint $1"
		return
	fi
	[[ -f $BASE ]] || die "no base image; run build first"
	cmd_stop
	rm -f "$OVERLAY"
	qemu-img create -q -f qcow2 -b "$BASE" -F qcow2 "$OVERLAY"
	echo "Reset to clean checkpoint"
}

cmd_start() {
	! running || die "VM is already running"
	[[ -f $OVERLAY ]] || cmd_reset
	qemu -drive "file=$OVERLAY,if=virtio,discard=unmap,cache=unsafe" \
		-nic "user,model=virtio-net-pci,hostfwd=tcp:127.0.0.1:$PORT-:22" \
		-serial "file:$VM/serial.log" -daemonize
	cmd_wait
}

cmd_window() {
	DISPLAY_ARGS=(-display sdl -audiodev "pa,id=snd0")
	cmd_start
	echo "Log in as tester, password tester. Ctrl+Alt+G gives the window all keys, and takes them back."
}

cmd_wait() {
	local _
	for _ in $(seq 60); do
		if vm_ssh true 2>/dev/null; then return; fi
		sleep 1
	done
	die "SSH did not answer in time"
}

cmd_stop() {
	local pid _
	running || return 0
	pid=$(<"$PIDFILE")
	# Not the virtual power button: the installed system suspends on that.
	vm_ssh 'sudo systemctl poweroff' >/dev/null 2>&1 || true
	for _ in $(seq 100); do
		running || return 0
		sleep 0.3
	done
	echo "Guest did not shut down; terminating QEMU" >&2
	kill "$pid"
	while running; do sleep 0.2; done
}

vm_ssh() { ssh "${SSH_OPTS[@]}" -p "$PORT" tester@127.0.0.1 "$@"; }

cmd_push() {
	tar -C "$REPO" --exclude=.git -cf - . |
		vm_ssh 'rm -rf ~/cui-linux && mkdir ~/cui-linux && tar -C ~/cui-linux -xf -'
}

cmd_key() {
	local k
	for k in "$@"; do
		monitor "sendkey $k"
	done
}

cmd_type() {
	local text=$1 i c
	declare -A names=([" "]=spc ["-"]=minus ["_"]=shift-minus ["/"]=slash ["."]=dot
		[","]=comma ["="]=equal ["+"]=shift-equal [";"]=semicolon [":"]=shift-semicolon
		["'"]=apostrophe ['"']=shift-apostrophe ["\\"]=backslash ["|"]=shift-backslash
		["~"]=shift-grave_accent [">"]=shift-dot ["<"]=shift-comma ["?"]=shift-slash
		["!"]=shift-1 ["@"]=shift-2 ["#"]=shift-3 ["\$"]=shift-4 ["%"]=shift-5
		["&"]=shift-7 ["^"]=shift-6 ["["]=bracket_left ["]"]=bracket_right
		["{"]=shift-bracket_left ["}"]=shift-bracket_right ["*"]=shift-8 ["("]=shift-9 [")"]=shift-0)
	for ((i = 0; i < ${#text}; i++)); do
		c=${text:i:1}
		case $c in
		[a-z0-9]) cmd_key "$c" ;;
		[A-Z]) cmd_key "shift-${c,,}" ;;
		*) cmd_key "${names[$c]:?no key mapping for this character}" ;;
		esac
	done
}

cmd_shot() {
	local out
	out=$(realpath -m "$1")
	rm -f "$out"
	monitor "screendump $out -f png gpu ${2:-0}"
	for _ in $(seq 20); do
		[[ -s $out ]] && return
		sleep 0.1
	done
	die "no screenshot written"
}

# The kernel can force a connector on or off, which is what a cable does.
cmd_screen() {
	[[ $# -eq 2 && $1 =~ ^[0-9]$ && $2 =~ ^(on|off)$ ]] || die "usage: screen N on|off"
	# Triggered events lack the HOTPLUG property that compositors look for.
	vm_ssh "echo 'ACTION==\"change\", SUBSYSTEM==\"drm\", ENV{HOTPLUG}=\"1\"' |
			sudo install -D -m 644 /dev/stdin /run/udev/rules.d/99-screen.rules
		sudo udevadm control --reload
		echo $2 | sudo tee /sys/class/drm/card0-Virtual-$(($1 + 1))/status >/dev/null
		cat /sys/class/drm/card0-Virtual-$(($1 + 1))/modes >/dev/null
		sudo udevadm trigger --action=change /sys/class/drm/card0"
}

# shellcheck disable=SC2016 # expanded by the shell that socat starts
cmd_tty() {
	local command size='rows 45 cols 150'
	printf -v command '%q ' ssh -tt "${SSH_OPTS[@]}" -p "$PORT" tester@127.0.0.1 "$@"
	TERM=xterm-256color CUI_TTY="stty $size; exec $command" \
		socat - 'SYSTEM:eval "$CUI_TTY",pty,setsid,ctty,stderr'
}

cmd=${1:-help}
shift || true
case $cmd in
build | build-ubuntu | start | window | stop | wait | push) "cmd_$cmd" ;;
reset) cmd_reset "$@" ;;
key) cmd_key "$@" ;;
shot) cmd_shot "${@:?shot needs a file}" ;;
screen) cmd_screen "$@" ;;
mouse) monitor "mouse_move ${1:?} ${2:?}" ;;
click)
	monitor "mouse_button 1"
	monitor "mouse_button 0"
	;;
tty) cmd_tty "$@" ;;
type | save)
	[[ $# -eq 1 ]] || die "$cmd needs one argument"
	"cmd_$cmd" "$1"
	;;
ssh) vm_ssh "$@" ;;
status) if running; then echo running; else echo stopped; fi ;;
help | -h | --help) usage ;;
*)
	usage >&2
	exit 2
	;;
esac
