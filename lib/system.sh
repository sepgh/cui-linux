# shellcheck shell=bash
# System services and configuration under /etc.

# The Debian installer writes the network it used to /etc/network/interfaces,
# and NetworkManager leaves such interfaces alone. Only the file is changed:
# the running connection stays up until the reboot.
configure_network() {
	if command -v netplan >/dev/null; then configure_netplan; else configure_interfaces; fi
	enable_unit NetworkManager.service
}

# Ubuntu Server describes its network in netplan files. They stay as they are;
# one more file hands them to NetworkManager at the next reboot.
configure_netplan() {
	put_file "$REPO/etc/netplan.yaml" /etc/netplan/90-cui-linux.yaml 600
	[[ $DRY_RUN == 1 ]] || netplan get >/dev/null || {
		rm -f /etc/netplan/90-cui-linux.yaml
		die "netplan does not accept the network configuration; nothing was changed there"
	}
}

configure_interfaces() {
	local file=/etc/network/interfaces
	if [[ -f $file ]] && grep -Eq '^[[:space:]]*(iface|auto|allow-hotplug)[[:space:]]+[^l[:space:]]' "$file"; then
		if grep -Eq '^[[:space:]]*(wpa-|wireless-)' "$file"; then
			warn "Wi-Fi was configured by the installer. After the reboot, join it again with: nmtui"
		fi
		if grep -Eq '^[[:space:]]*iface[[:space:]].*[[:space:]]static' "$file"; then
			warn "A static address was configured by the installer. Recreate it with: nmtui"
		fi
		info "Handing network interfaces to NetworkManager at the next reboot"
		put_text "$file" 644 <<-'INTERFACES'
			# Interfaces are managed by NetworkManager (see nmtui).
			source /etc/network/interfaces.d/*

			auto lo
			iface lo inet loopback
		INTERFACES
	fi
}

configure_system() {
	put_file "$REPO/etc/zramswap" /etc/default/zramswap 644
	put_dir /etc/systemd/logind.conf.d
	put_file "$REPO/etc/logind.conf" /etc/systemd/logind.conf.d/50-cui-linux.conf 644
	put_file "$REPO/etc/cui-lock-sleep.service" /etc/systemd/system/cui-lock-sleep.service 644
	enable_unit cui-lock-sleep.service
	enable_unit zramswap.service
	enable_unit bluetooth.service
	enable_unit power-profiles-daemon.service
}

configure_login() {
	put_file "$REPO/etc/greetd.toml" /etc/greetd/config.toml 644
	put_dir /usr/local/share/cui-linux/sessions
	put_file "$REPO/etc/sessions/cui.desktop" /usr/local/share/cui-linux/sessions/cui.desktop 644
	if [[ $PROFILE == gui ]]; then
		put_file "$REPO/etc/sessions/cui-sway.desktop" \
			/usr/local/share/cui-linux/sessions/cui-sway.desktop 644
	fi
	put_dir /etc/cui-linux
	CUI_SHARE=$REPO XDG_CONFIG_HOME=/nonexistent "$REPO/bin/cui-theme" console >"$WORK_DIR/vtrgb"
	[[ -f /etc/cui-linux/vtrgb ]] || put_file "$WORK_DIR/vtrgb" /etc/cui-linux/vtrgb 644
	put_dir /etc/systemd/system/greetd.service.d
	put_file "$REPO/etc/greetd-colors.conf" /etc/systemd/system/greetd.service.d/50-cui-colors.conf 644
	enable_unit greetd.service
	local target
	target=$(systemctl get-default)
	if [[ $target != graphical.target ]]; then
		run systemctl set-default graphical.target
		record target - "$target"
	fi
}

configure_user() {
	if ! id -nG "$TARGET_USER" | tr ' ' '\n' | grep -x sudo >/dev/null; then
		run usermod -aG sudo "$TARGET_USER"
	fi
}
