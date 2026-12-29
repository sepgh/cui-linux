#!/usr/bin/env bash
# End-to-end test in the VM, from the clean checkpoint:
# dry run, install, second run, reboot, login through the greeter, checks, uninstall.
# Usage: tests/smoke.sh [minimal | gui | server]     This discards the VM's current disk.
# shellcheck disable=SC2317,SC2329 # check calls some functions by name
set -euo pipefail

profile=${1:-minimal}
[[ $profile =~ ^(minimal|gui|server)$ ]] || {
	echo "usage: tests/smoke.sh [minimal | gui | server]" >&2
	exit 2
}
cd "$(dirname "${BASH_SOURCE[0]}")"
vm=./vm.sh
out=${CUI_VM_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cui-linux-vm}
failures=0
# The gui test also plays a MacBook, for mac.sh.
[[ $profile != gui ]] || export CUI_VM_HEADS=2 CUI_VM_MODEL=MacBookPro12,1

check() {
	local name=$1
	shift
	if "$@" >/dev/null 2>&1; then
		echo "ok    $name"
	else
		echo "FAIL  $name"
		failures=$((failures + 1))
	fi
}
# No step takes longer than an install, so a longer one hangs.
guest() { timeout 1200 $vm ssh "export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-0; $1"; }
changes_nothing() { guest "cd cui-linux && sudo ./install.sh --$profile" | grep -x '==> Nothing to change'; }
state_hash() { guest "sudo find /etc /usr/local /var/lib/dpkg/status /home/tester -not -path '*/cui-linux/*' -type f -exec sha256sum {} + | sort | sha256sum"; }

# Keep a terminal open over SSH for some seconds, then drop the connection.
# Usage: terminal SECONDS INPUT [COMMAND]; INPUT is typed after four seconds.
terminal() {
	local seconds=$1 input=$2
	shift 2
	{
		sleep 4
		printf '%b' "$input"
		sleep "$seconds"
	} | timeout "$seconds" $vm tty "$@" >"$out/terminal.log" 2>/dev/null || true
}
# Wait up to 20 seconds for a list to open or for all to close, because a busy
# computer can take longer than any fixed pause. Brackets in a pattern keep pgrep
# from finding the command that contains it.
opened() { guest "for _ in \$(seq 40); do pgrep -u tester -f '^fzf .*$1' && sleep 1 && exit; sleep 0.5; done; exit 1"; }
closed() { guest "for _ in \$(seq 40); do pgrep -u tester -x fzf || exit 0; sleep 0.5; done; exit 1"; }
welcome() { guest "for _ in \$(seq 20); do pgrep -u tester -f 'bash .*/[c]ui-welcome$' && exit; sleep 0.5; done; exit 1"; }
no_welcome() { guest "! pgrep -u tester -f 'bash .*/[c]ui-welcome$'"; }
# Three lines above the prompt is the last line of output.
copy_line() {
	$vm key meta_l-y
	guest "for _ in \$(seq 20); do pgrep -u tester -x nvim && sleep 1 && exit; sleep 0.5; done; exit 1" >/dev/null || true
	$vm key k
	$vm key k
	$vm key k
	$vm key ret
	sleep 2
}
focused() { guest "zellij --session $1 action list-clients | tail -n1 | grep -w '$2'"; }

ssh_checks() {
	local pid
	# Enter closes the welcome, where this is the first login.
	terminal 12 '\r' cui-ssh &
	[[ $profile != server ]] || check "welcome opens at the first SSH login" welcome
	sleep 9
	check "Enter closes the welcome" no_welcome
	pid=$(guest "pgrep -n -x yazi")
	check "cui-ssh opens the session" guest "zellij list-sessions -n | grep '^ssh '"
	wait $!
	check "cui-ssh colors the terminal" grep -F ']11;#100f18' "$out/terminal.log"
	# Longer than logind waits before it cleans up after a logout.
	sleep 15
	check "session survives a dropped connection" test "$pid" = "$(guest 'pgrep -n -x yazi')"
	terminal 11 '\e[<0;120;10M\e[<0;120;10m' cui-ssh &
	sleep 8
	check "mouse click over SSH moves the focus" focused ssh yazi
	wait $!
	# The leader: plain bytes, as terminals without any special support send them.
	terminal 11 '\a\e[D' cui-ssh &
	sleep 8
	check "Ctrl+g, Left moves the focus over SSH" focused ssh btop
	wait $!
	terminal 13 '\a ' cui-ssh &
	sleep 6
	check "Ctrl+g, Space opens the palette over SSH" opened "[T]ype to search"
	wait $!
	guest "pkill -x fzf"
	guest "cui-ssh autostart on"
	terminal 9 ''
	check "autostart opens the session at login" grep -F Zellij "$out/terminal.log"
	check "autostart leaves SSH commands alone" test "$($vm ssh 'echo plain')" = plain
	guest "cui-ssh autostart off; cui-ssh stop"
	check "cui-ssh stop ends the session" guest "! zellij list-sessions -n | grep '^ssh '"
}

screen_size() { guest "wlr-randr | awk '/^[A-Z]/ {name = \$1} /Enabled: yes/ {print name}'" | xargs; }
in_sway() { guest "export WAYLAND_DISPLAY=\$(cd /run/user/1000 && ls -t wayland-? | head -n1) SWAYSOCK=\$(ls /run/user/1000/sway-ipc.*); $1"; }
on_screen() { in_sway "swaymsg -t get_outputs --raw | jq -e '.[] | select(.name == \"$1\") | $2'"; }

sway_checks() {
	check "sleep fix for the MacBook is active" guest "systemctl is-active cui-usb-wakeup"
	check "Sway configuration is valid" guest "sway --validate"
	$vm screen 1 on
	sleep 2
	check "terminal session moves to a new screen" test "$(screen_size)" = Virtual-2
	$vm screen 1 off
	sleep 2
	check "terminal session returns when it is unplugged" test "$(screen_size)" = Virtual-1

	guest "rm ~/.local/state/cui/welcomed; sudo systemctl restart greetd"
	sleep 3
	$vm key f3
	sleep 1
	$vm key home
	$vm key ret
	sleep 1
	$vm type tester
	$vm key ret
	sleep 8
	check "Sway runs after login" guest "pgrep -u tester -x sway"
	check "welcome opens at the first Sway login" welcome
	$vm shot "$out/welcome-sway.png"
	$vm key ret
	sleep 1
	$vm key meta_l-t
	opened "[k]eep" >/dev/null || true
	$vm key down
	sleep 3
	check "theme preview gives no error in Sway" guest "grep -x 'background=14110f' ~/.config/cui/theme/foot.ini && ! pgrep -x swaynag"
	$vm key ret
	closed >/dev/null || true
	sleep 3
	check "a new theme brings its wallpaper" guest "pgrep -a -x swaybg | grep -F 'wallpaper-14110f' && ! pgrep -x swaynag"
	in_sway "cui-theme apply aurora"
	$vm screen 1 on
	sleep 2
	check "Sway uses both screens" in_sway "swaymsg -t get_outputs --raw | jq -e 'map(select(.active)) | length == 2'"
	$vm key meta_l-ret
	sleep 2
	$vm type "cat /tmp/line"
	$vm key ret
	sleep 1
	copy_line
	check "Super+y copies in Sway" in_sway "wl-paste | grep -x copied-by-keyboard"
	in_sway "printf kept | timeout 1 wl-copy --foreground" || true
	sleep 1
	check "copied text outlives its program" in_sway "wl-paste | grep -x kept"
	$vm key meta_l-shift-w
	sleep 2
	check "a window screenshot needs no mouse" in_sway "wl-paste --list-types | grep -x image/png"
	$vm key meta_l-shift-dot
	sleep 1
	check "Super+Shift+. sends a window to the next screen" on_screen Virtual-2 '.focused'
	check "the window is there" in_sway "swaymsg -t get_tree | jq -e '.nodes[] | select(.name == \"Virtual-2\") | [.. | .app_id? | select(. == \"foot\")] | length == 1'"
	$vm key meta_l-dot
	sleep 1
	check "Super+. goes to the next screen" on_screen Virtual-1 '.focused'
	in_sway "swaymsg output Virtual-2 position 0 0; swaymsg output Virtual-1 position 1024 0; cui-screens save desk" >/dev/null
	$vm screen 1 off
	sleep 1
	in_sway "swaymsg output Virtual-1 position 0 0" >/dev/null
	$vm screen 1 on
	sleep 3
	check "a saved layout comes back" on_screen Virtual-1 '.rect.x == 1024'
	check "a layout can be forgotten" in_sway "cui-screens forget desk && ! pgrep -x kanshi"
	check "a screen can be switched off" in_sway "cui-screens off Virtual-2"
	check "the last screen cannot" in_sway "! cui-screens off Virtual-1"
	$vm screen 1 off
}

uninstall_checks() {
	guest "echo '# mine' >> ~/.config/nvim/init.lua"
	guest "cd cui-linux && sudo ./uninstall.sh --yes" >"$out/uninstall-$profile.log" 2>&1 || {
		tail "$out/uninstall-$profile.log"
		failures=$((failures + 1))
	}
	check "uninstall restores original files" test "$originals" = "$(originals)"
	check "uninstall removes commands" guest "! ls /usr/local/bin/cui-* /usr/local/bin/zellij /usr/local/share/cui-linux"
	check "uninstall keeps edited files" guest "tail -n1 ~/.config/nvim/init.lua | grep -x '# mine'"
	$vm stop
	$vm start
	check "system starts and has a network after uninstall" guest "getent ahosts deb.debian.org"
	check "text login is back" guest "! systemctl is-active greetd && systemctl is-active getty@tty1"
	check "no failed units after uninstall" guest "test -z \"\$(systemctl --failed --no-legend)\""
}
originals() { guest "sudo sh -c 'cat /etc/network/interfaces /etc/netplan/* 2>/dev/null | sha256sum'; sha256sum /home/tester/.bashrc /etc/skel/.bashrc; systemctl get-default"; }

finish() {
	((failures == 0)) || {
		echo "$failures check(s) failed"
		exit 1
	}
	echo "All checks passed"
	exit 0
}

$vm reset
$vm start
$vm push
originals=$(originals)

before=$(state_hash)
check "dry run succeeds" guest "cd cui-linux && sudo ./install.sh --$profile --dry-run"
check "dry run changes nothing" test "$before" = "$(state_hash)"

echo "Installing the $profile profile; log: $out/install-$profile.log"
guest "cd cui-linux && sudo ./install.sh --$profile" >"$out/install-$profile.log" 2>&1 || {
	tail -n 20 "$out/install-$profile.log"
	exit 1
}
check "second run changes nothing" changes_nothing
guest "echo '# edited' >> ~/.config/cui/env"
check "edited dotfile is kept" guest "cd cui-linux && sudo ./install.sh --$profile && tail -n1 ~/.config/cui/env | grep -x '# edited'"

if [[ $profile == gui ]]; then
	check "mac.sh recognizes the MacBook" guest "cd cui-linux && sudo ./mac.sh"
	check "second run of mac.sh changes nothing" guest "cd cui-linux && sudo ./mac.sh | grep -x '==> Nothing to change'"
else
	check "mac.sh refuses other computers" guest "cd cui-linux && ! sudo ./mac.sh"
fi

$vm stop
$vm start
check "no failed units" guest "test -z \"\$(systemctl --failed --no-legend)\""
if [[ $profile == server ]]; then
	check "no desktop parts are installed" guest "! command -v cage foot nmcli wpctl greetd"
	check "palette hides desktop tools" guest "cui-palette --list | grep -F tool:Files && ! cui-palette --list | grep -E 'tool:(Lock|Screens|Bluetooth)'"
	check "health check passes" guest "cui-doctor"
	ssh_checks
	uninstall_checks
	finish
fi
check "NetworkManager controls the network" guest "nmcli -t -f STATE general | grep -x connected"
check "login screen uses the theme colors" guest "head -n1 /etc/cui-linux/vtrgb | cmp - /sys/module/vt/parameters/default_red"
check "zram swap is active" guest "grep zram /proc/swaps"
check "no autologin" guest "! grep -E '^\[initial_session\]' /etc/greetd/config.toml && ! pgrep -u tester zellij"

sleep 2
$vm type tester
$vm key ret
sleep 1
$vm type tester
$vm key ret
sleep 15
check "welcome opens at the first login" welcome
$vm shot "$out/welcome-$profile.png"
$vm key ret
sleep 1
check "Enter closes it" no_welcome
for process in cage foot zellij btop yazi pipewire wireplumber; do
	check "$process runs after login" guest "pgrep -u tester -x $process"
done
check "D-Bus services see the display" guest "systemctl --user show-environment | grep -x WAYLAND_DISPLAY=wayland-0"
check "clipboard round trip" guest "echo smoke | wl-copy >/dev/null 2>&1; timeout 5 wl-paste | grep -x smoke"
guest "echo copied-by-keyboard > /tmp/line"
$vm type "cat /tmp/line"
$vm key ret
sleep 1
copy_line
check "Super+y copies without a mouse" guest "timeout 5 wl-paste | grep -x copied-by-keyboard"
guest "echo newer | cui-clipboard copy"
$vm type "echo "
$vm key meta_l-v
opened "[c]lipboard" >/dev/null || true
$vm key down
$vm key ret
sleep 2
$vm type " | tee /tmp/pasted"
$vm key ret
sleep 1
check "Super+v pastes an older copy" guest "grep -x 'copied-by-keyboard' /tmp/pasted"
check "clipboard history is not on the disk" guest "! test -e ~/.cache/cliphist"
check "palette lists tools" guest "cui-palette --list | grep -F 'tool:Files'"
$vm shot "$out/smoke-$profile.png"
for _ in 1 2 3 4 5; do $vm mouse 40 -30; done
$vm click
sleep 1
check "mouse click moves the focus" focused home yazi
$vm key meta_l-j
$vm key alt-spc
check "Alt+Space opens the palette" opened ""
$vm key esc
check "Esc closes the palette" closed
$vm key meta_l-slash
check "Super+/ opens the shortcut list" opened "[s]hortcuts"
$vm key esc
closed >/dev/null || true
$vm key meta_l-r
check "Super+r opens the introduction" opened "[a]bout"
$vm shot "$out/about-$profile.png"
$vm key esc
closed >/dev/null || true
$vm key meta_l-t
check "Super+t opens the theme picker" opened "[k]eep"
$vm key down
sleep 1
$vm key ret
sleep 2
check "Enter keeps the chosen theme" guest "grep -x ember ~/.config/cui/current-theme && grep -x 'background=14110f' ~/.config/cui/theme/foot.ini"
closed >/dev/null || true
$vm key meta_l-t
opened "[k]eep" >/dev/null || true
check "the picker starts at the current theme" guest "grep -x 'background=14110f' ~/.config/cui/theme/foot.ini"
$vm key down
sleep 1
$vm key esc
sleep 2
check "Esc goes back to the theme before" guest "grep -x ember ~/.config/cui/current-theme"
guest "cui-theme apply aurora"
$vm key meta_l-spc
opened "" >/dev/null || true
$vm type monitor
$vm key ret
sleep 2
check "palette starts the chosen tool" guest "test \$(pgrep -c -u tester -x btop) = 2"
$vm key q
sleep 1
check "the large monitor leaves the home screen alone" guest "grep -x 'shown_boxes = \"cpu proc\"' ~/.config/btop/btop.conf"
check "every theme is valid and readable" guest "for t in \$(cui-theme list); do cui-theme check \$t || exit 1; done"
check "every page of the documentation opens" guest "for p in /usr/local/share/cui-linux/docs/*.md; do cui-about \$(basename \$p .md) | grep -q . || exit 1; done"
check "default shortcuts are valid" guest "cui-keys check"
check "theme can be created and applied" guest "cui-theme new smoke ember && cui-theme apply smoke && grep -x 'background=14110f' ~/.config/cui/theme/foot.ini"
check "bad theme is refused" guest "sed -i 's/^accent=.*/accent=blue/' ~/.config/cui/themes/smoke.theme; ! cui-theme apply smoke"
check "custom shortcut is loaded" guest "echo 'Super+w = run touch /tmp/custom-key' >> ~/.config/cui/keys.conf && cui-keys apply"
sleep 2
$vm key meta_l-w
sleep 2
check "custom shortcut runs" guest "test -e /tmp/custom-key"
guest "rm /tmp/custom-key"
$vm key ctrl-g
$vm key w
sleep 2
check "custom shortcut works after the leader" guest "test -e /tmp/custom-key"
$vm type "echo still-typing > /tmp/typed"
$vm key ret
sleep 1
check "the leader ends after one key" guest "test -e /tmp/typed"
check "bad shortcut is refused" guest "echo 'Super+w = nonsense' >> ~/.config/cui/keys.conf; ! cui-keys apply"
guest "sed -i '/^Super+w/d' ~/.config/cui/keys.conf; cui-theme apply aurora; cui-keys apply"
echo "Waiting for the session to settle before measuring memory"
sleep 30
guest "sudo cui-ram 12"
check "health check passes" guest "cui-doctor"
ssh_checks
if [[ $profile == gui ]]; then
	sway_checks
fi
echo "Screenshot: $out/smoke-$profile.png"
uninstall_checks
finish
