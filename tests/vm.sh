#!/usr/bin/env bash
# Disposable Debian 13 test VM: a read-only base image plus a throwaway overlay.
set -euo pipefail

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
VM=${CUI_VM_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cui-linux-vm}
PORT=${CUI_VM_PORT:-2222}
RAM=${CUI_VM_RAM:-3072}
CUI_VM_SIZE=${CUI_VM_SIZE:-1280x800}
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
  reset [NAME]   discard all VM changes; return to the clean (or a saved) checkpoint
  save NAME      save the current disk as a named checkpoint (stops the VM)
  start | stop   boot the overlay / shut it down
  wait           wait until SSH answers
  ssh [CMD...]   run a command in the VM, or open a shell
  push           copy the repo to ~/cui-linux in the VM
  key KEY...     press keys, e.g. key ret ctrl-g alt-spc
  type TEXT      type text on the VM keyboard
  shot FILE      save a PNG screenshot
  status         show whether the VM is running
Environment: CUI_ISO CUI_VM_DIR CUI_VM_PORT CUI_VM_RAM CUI_VM_SIZE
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

qemu() {
	qemu-system-x86_64 -name cui-linux-test -machine q35,accel=kvm -cpu host -smp 4 -m "$RAM" \
		-device "virtio-vga,xres=${CUI_VM_SIZE%x*},yres=${CUI_VM_SIZE#*x}" -display none -device virtio-rng-pci \
		-audiodev none,id=snd0 -device intel-hda -device hda-duplex,audiodev=snd0 \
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
	monitor "screendump $out -f png"
	for _ in $(seq 20); do
		[[ -s $out ]] && return
		sleep 0.1
	done
	die "no screenshot written"
}

cmd=${1:-help}
shift || true
case $cmd in
build | start | stop | wait | push) "cmd_$cmd" ;;
reset) cmd_reset "$@" ;;
key) cmd_key "$@" ;;
type | shot | save)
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
