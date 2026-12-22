#!/usr/bin/env bash
# End-to-end test in the VM, from the clean checkpoint:
# dry run, install, second run, reboot, login through the greeter, checks.
# Usage: tests/smoke.sh [minimal | gui]     This discards the VM's current disk.
set -euo pipefail

profile=${1:-minimal}
[[ $profile == minimal || $profile == gui ]] || {
	echo "usage: tests/smoke.sh [minimal | gui]" >&2
	exit 2
}
cd "$(dirname "${BASH_SOURCE[0]}")"
vm=./vm.sh
out=${CUI_VM_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/cui-linux-vm}
failures=0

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
guest() { $vm ssh "export XDG_RUNTIME_DIR=/run/user/1000 WAYLAND_DISPLAY=wayland-0; $1"; }
changes_nothing() { guest "cd cui-linux && sudo ./install.sh --$profile" | grep -x '==> Nothing to change'; }
state_hash() { guest "sudo find /etc /usr/local /var/lib/dpkg/status /home/tester -not -path '*/cui-linux/*' -type f -exec sha256sum {} + | sort | sha256sum"; }

$vm reset
$vm start
$vm push

before=$(state_hash)
check "dry run succeeds" guest "cd cui-linux && sudo ./install.sh --$profile --dry-run"
check "dry run changes nothing" test "$before" = "$(state_hash)"

echo "Installing the $profile profile; log: $out/install-$profile.log"
guest "cd cui-linux && sudo ./install.sh --$profile" >"$out/install-$profile.log" 2>&1 || {
	tail -n 20 "$out/install-$profile.log"
	exit 1
}
check "second run changes nothing" changes_nothing
guest "echo '# edited' >> ~/.config/foot/foot.ini"
check "edited dotfile is kept" guest "cd cui-linux && sudo ./install.sh --$profile && tail -n1 ~/.config/foot/foot.ini | grep -x '# edited'"

$vm stop
$vm start
check "no failed units" guest "test -z \"\$(systemctl --failed --no-legend)\""
check "NetworkManager controls the network" guest "nmcli -t -f STATE general | grep -x connected"
check "zram swap is active" guest "grep zram /proc/swaps"
check "no autologin" guest "! grep -E '^\[initial_session\]' /etc/greetd/config.toml && ! pgrep -u tester zellij"

sleep 2
$vm type tester
$vm key ret
sleep 1
$vm type tester
$vm key ret
sleep 15
for process in cage foot zellij btop yazi pipewire wireplumber; do
	check "$process runs after login" guest "pgrep -u tester -x $process"
done
check "D-Bus services see the display" guest "systemctl --user show-environment | grep -x WAYLAND_DISPLAY=wayland-0"
check "clipboard round trip" guest "echo smoke | wl-copy >/dev/null 2>&1; timeout 5 wl-paste | grep -x smoke"
check "palette lists tools" guest "cui-palette --list | grep -F 'tool:Files'"
$vm shot "$out/smoke-$profile.png"
$vm key alt-spc
sleep 2
check "Alt+Space opens the palette" guest "pgrep -u tester -x fzf"
$vm key esc
sleep 1
$vm key meta_l-slash
sleep 2
check "Super+/ opens the shortcut list" guest "pgrep -u tester -f 'shortcuts'"
$vm key esc
check "every theme is valid and readable" guest "for t in \$(cui-theme list); do cui-theme check \$t || exit 1; done"
check "default shortcuts are valid" guest "cui-keys check"
check "theme can be created and applied" guest "cui-theme new smoke ember && cui-theme apply smoke && grep -x 'background=14110f' ~/.config/cui/theme/foot.ini"
check "bad theme is refused" guest "sed -i 's/^accent=.*/accent=blue/' ~/.config/cui/themes/smoke.theme; ! cui-theme apply smoke"
check "custom shortcut is loaded" guest "echo 'Super+w = run touch /tmp/custom-key' >> ~/.config/cui/keys.conf && cui-keys apply"
sleep 2
$vm key meta_l-w
sleep 2
check "custom shortcut runs" guest "test -e /tmp/custom-key"
check "bad shortcut is refused" guest "echo 'Super+w = nonsense' >> ~/.config/cui/keys.conf; ! cui-keys apply"
guest "sed -i '/^Super+w/d' ~/.config/cui/keys.conf; cui-theme apply aurora; cui-keys apply"
if [[ $profile == gui ]]; then
	check "Sway configuration is valid" guest "sway --validate"
	check "Sway session is offered" guest "test -f /usr/local/share/cui-linux/sessions/cui-sway.desktop"
fi

echo "Waiting for the session to settle before measuring memory"
sleep 30
guest "sudo cui-ram 12"
echo "Screenshot: $out/smoke-$profile.png"
((failures == 0)) || {
	echo "$failures check(s) failed"
	exit 1
}
echo "All checks passed"
