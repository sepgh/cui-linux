#!/usr/bin/env bash
# Recreate docs/screenshots from the test VM. Needs ImageMagick on the host.
# Run after an install with --gui; it logs in as the test user.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
vm=tests/vm.sh
out=docs/screenshots
export CUI_VM_SIZE=${CUI_VM_SIZE:-1600x1000}
mkdir -p "$out"

shot() {
	$vm shot "$out/$1.png"
	magick "$out/$1.png" -strip -colors 256 "png8:$out/$1.png"
	echo "$out/$1.png"
}
keys() {
	$vm key "$@"
	sleep 1
}
line() {
	$vm type "$1"
	$vm key ret
	sleep "${2:-1}"
}
theme() {
	$vm ssh "XDG_RUNTIME_DIR=/run/user/1000 SWAYSOCK=\$(ls /run/user/1000/sway-ipc.* 2>/dev/null) cui-theme apply $1"
	sleep 4
}
login() {
	$vm type tester
	$vm key ret
	sleep 14
}

$vm stop
$vm start
$vm push
$vm ssh 'cd cui-linux && sudo ./install.sh --gui >/dev/null
	rm -rf ~/pics ~/demo ~/.local/state/cui/recent ~/.config/cui/current-theme
	mv ~/cui-linux ~/projects 2>/dev/null || { rm -rf ~/projects; mv ~/cui-linux ~/projects; }
	rm -f ~/.config/gtk-3.0/settings.ini
	mkdir -p ~/.local/state/cui && touch ~/.local/state/cui/welcomed
	mkdir -p ~/Documents ~/Music ~/Pictures
	cd ~/Pictures && magick -size 960x600 gradient:"#ff9d57"-"#3b1d60" \
		-fill "#ffd9a0" -draw "circle 480,330 480,240" \
		-fill "#2a1548" -draw "polygon 0,600 0,430 220,300 420,470 610,340 960,520 960,600" \
		-fill "#180b2e" -draw "polygon 0,600 0,520 300,430 560,560 780,450 960,560 960,600" sunset.png
	cd ~/projects && git init -q -b main && git config user.name tester && git config user.email tester@localhost
	git add README.md install.sh lib && git commit -qm "Add installer"
	git add bin themes templates && git commit -qm "Add themes and helpers"
	git add . && git commit -qm "Add documentation" && echo "# note" >> README.md
	# Forget the last session, so that login opens the terminal one.
	sudo find /var/cache/tuigreet -name "lastsession*" -delete
	sudo systemctl restart greetd'
sleep 3
shot login

login
line "cd ~/projects"
line "git log --oneline"
for name in aurora ember porcelain graphite tokyo-night; do
	theme "$name"
	shot "theme-$name"
done
theme aurora
keys meta_l-spc
shot palette
keys esc
keys meta_l-t
sleep 1
shot theme-picker
keys esc
keys meta_l-slash
shot shortcuts
keys esc
line "clear; nvim bin/cui-osd" 2
keys meta_l-f
shot neovim
keys meta_l-f
line ":q"
keys meta_l-g
sleep 1
shot lazygit
keys q
line "clear; cd ~/Pictures; yazi" 3
keys meta_l-f
sleep 1
shot yazi
keys meta_l-f
keys q

$vm ssh 'sudo systemctl restart greetd'
sleep 3
$vm key f3
sleep 1
$vm key home
$vm key ret
sleep 1
login
$vm key meta_l-ret
sleep 3
line "cd ~/projects; nvim bin/cui-theme" 2
$vm key meta_l-ret
sleep 2
line "cd ~/Pictures; yazi" 3
keys meta_l-v
$vm key meta_l-ret
sleep 2
line "cui-theme show" 3
shot sway
keys meta_l-spc
sleep 2
shot sway-palette
keys esc
