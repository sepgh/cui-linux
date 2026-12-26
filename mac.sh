#!/usr/bin/env bash
# Hardware support for Intel Macs. Run it after install.sh; see docs/macs.md.
set -Eeuo pipefail
umask 022

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
LOG_FILE=/var/log/cui-linux-install.log
DRY_RUN=0
WIFI=auto
# shellcheck disable=SC2034 # read by lib/packages.sh
PROFILE=mac

# shellcheck source=lib/common.sh
. "$REPO/lib/common.sh"
# shellcheck source=lib/packages.sh
. "$REPO/lib/packages.sh"

usage() {
	cat <<USAGE
Usage: sudo ./mac.sh [--dry-run] [--wifi auto|wl|b43|none]

  --dry-run   print what would change, without changing anything
  --wifi      Wi-Fi driver to add (default: auto, by the chip in this Mac)

Supported: MacBook Pro 13" Early 2015 (A1502) and Mac mini 2010-2014 (A1347).
USAGE
}

while (($#)); do
	case $1 in
	--dry-run) DRY_RUN=1 ;;
	--wifi)
		[[ ${2:-} =~ ^(auto|wl|b43|none)$ ]] || die "use: --wifi auto|wl|b43|none"
		WIFI=$2
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		usage >&2
		die "unknown option: $1"
		;;
	esac
	shift
done

[[ $EUID -eq 0 ]] || die "run this script as root, for example: sudo ./mac.sh"
find_distro
command -v cui-theme >/dev/null || die "run ./install.sh first"

model=$(</sys/class/dmi/id/product_name)
va_driver=
case $model in
MacBookPro12,1)
	name='MacBook Pro 13" Early 2015'
	va_driver=intel-media-va-driver
	;;
Macmini4,1) name="Mac mini Mid 2010" ;;
Macmini5,[123]) name="Mac mini Mid 2011" va_driver=i965-va-driver ;;
Macmini6,[12]) name="Mac mini Late 2012" va_driver=i965-va-driver ;;
Macmini7,1) name="Mac mini Late 2014" va_driver=i965-va-driver ;;
*) die "no settings for this computer: $model" ;;
esac

# Broadcom chips that Debian does not support by itself. Others, such as the
# BCM43602 in the 2015 MacBook Pro, work with the firmware from install.sh.
wifi_driver() {
	local dev
	for dev in /sys/bus/pci/devices/*; do
		[[ $(<"$dev/class") == 0x0280* && $(<"$dev/vendor") == 0x14e4 ]] || continue
		case $(<"$dev/device") in
		0x43a0 | 0x43b1) echo wl ;;
		0x4331 | 0x432b) echo b43 ;;
		esac
		return 0
	done
}

ensure_nonfree_source() {
	# shellcheck disable=SC2016 # apt expands $(COMPONENT), not the shell
	if [[ $(apt-get indextargets --format '$(COMPONENT)' | grep -xE 'contrib|non-free' | sort -u | wc -l) == 2 ]]; then
		return 0
	fi
	put_text /etc/apt/sources.list.d/cui-linux-nonfree.sources 644 <<-SOURCES
		Types: deb
		URIs: http://deb.debian.org/debian
		Suites: trixie trixie-updates
		Components: contrib non-free
		Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
	SOURCES
}

install_wifi() {
	[[ $WIFI != auto ]] || WIFI=$(wifi_driver)
	case $WIFI in
	wl)
		info "Wi-Fi: this chip needs Broadcom's own driver, built on this computer"
		local kernel=(linux-image-amd64 linux-headers-amd64)
		if [[ $DISTRO == ubuntu-* ]]; then
			need_components restricted
			kernel=(linux-generic)
		else
			ensure_nonfree_source
		fi
		# Headers for the running kernel too, or the driver appears only after
		# the next kernel update.
		install_named "${kernel[@]}" "linux-headers-$(uname -r)" broadcom-sta-dkms
		;;
	b43)
		info "Wi-Fi: this chip needs firmware that its package downloads"
		if [[ $DISTRO == ubuntu-* ]]; then need_components multiverse; else ensure_nonfree_source; fi
		install_named firmware-b43-installer
		;;
	*) info "Wi-Fi: no extra driver needed" ;;
	esac
}

if [[ $DRY_RUN == 0 ]]; then
	exec > >(tee -a "$LOG_FILE") 2>&1
fi
WORK_DIR=$(mktemp -d)
trap 'rm -rf "$WORK_DIR"' EXIT
trap 'warn "failed at ${BASH_SOURCE[0]}:$LINENO; it is safe to fix the cause and re-run"' ERR

info "$(date -Is) $name ($model) dry-run=$DRY_RUN"
install_wifi
if command -v sway >/dev/null && [[ -n $va_driver ]]; then
	install_named "$va_driver"
fi
if [[ $model == MacBookPro12,1 ]]; then
	put_file "$REPO/etc/mac/cui-usb-wakeup.service" /etc/systemd/system/cui-usb-wakeup.service 644
	((UNITS_CHANGED == 0)) || run systemctl daemon-reload
	enable_unit cui-usb-wakeup.service
fi

if ((CHANGES == 0)); then
	info "Nothing to change"
elif [[ $DRY_RUN == 1 ]]; then
	info "Dry run finished: $CHANGES steps would run"
else
	info "Finished. Restart to use the changes: sudo reboot"
fi
