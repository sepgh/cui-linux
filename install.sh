#!/usr/bin/env bash
# Turn a minimal Debian 13 or Ubuntu Server 26.04 install into a keyboard-driven, terminal-first OS.
set -Eeuo pipefail
umask 022

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
LOG_FILE=/var/log/cui-linux-install.log
PROFILE=minimal
DRY_RUN=0
TARGET_USER=

# shellcheck source=lib/common.sh
. "$REPO/lib/common.sh"
# shellcheck source=lib/packages.sh
. "$REPO/lib/packages.sh"
# shellcheck source=lib/system.sh
. "$REPO/lib/system.sh"
# shellcheck source=lib/dotfiles.sh
. "$REPO/lib/dotfiles.sh"

usage() {
	cat <<USAGE
Usage: sudo ./install.sh [--minimal | --gui | --server] [--user NAME] [--dry-run]

  --minimal    terminal session only (default)
  --gui        also install the optional Sway session and desktop portals
  --server     tools, themes and the SSH session only: no login screen,
               sound or graphics, and the network is left alone
  --user NAME  account to configure (default: the user who ran sudo)
  --dry-run    print what would change, without changing anything
  -h, --help   show this help

Log: $LOG_FILE
USAGE
}

parse_args() {
	local chosen=
	while (($#)); do
		case $1 in
		--minimal | --gui | --server)
			[[ -z $chosen || $chosen == "$1" ]] || die "choose one of --minimal, --gui and --server"
			chosen=$1
			PROFILE=${1#--}
			;;
		--user)
			[[ $# -ge 2 ]] || die "--user needs a name"
			TARGET_USER=$2
			shift
			;;
		--dry-run) DRY_RUN=1 ;;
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
}

check_system() {
	find_distro
	case $DISTRO in
	debian-13 | ubuntu-26.04) ;;
	*) die "this script supports Debian 13 and Ubuntu 26.04 only (found: $DISTRO)" ;;
	esac
	[[ $(dpkg --print-architecture) == amd64 ]] || die "this script supports amd64 only"
	[[ $EUID -eq 0 ]] || die "run this script as root, for example: sudo ./install.sh"
}

find_user() {
	local -a users
	if [[ -z $TARGET_USER && -n ${SUDO_USER:-} && $SUDO_USER != root ]]; then
		TARGET_USER=$SUDO_USER
	fi
	if [[ -z $TARGET_USER ]]; then
		mapfile -t users < <(getent passwd | awk -F: '$3 >= 1000 && $3 < 60000 {print $1}')
		[[ ${#users[@]} -eq 1 ]] || die "cannot tell which account to configure; use --user NAME"
		TARGET_USER=${users[0]}
	fi
	id "$TARGET_USER" >/dev/null 2>&1 || die "no such user: $TARGET_USER"
	[[ $(id -u "$TARGET_USER") -ne 0 ]] || die "the target account must not be root"
	USER_HOME=$(getent passwd "$TARGET_USER" | cut -d: -f6)
	[[ -d $USER_HOME ]] || die "home directory of $TARGET_USER does not exist"
}

main() {
	parse_args "$@"
	check_system
	find_user
	if [[ $DRY_RUN == 0 ]]; then
		exec > >(tee -a "$LOG_FILE") 2>&1
	fi
	WORK_DIR=$(mktemp -d)
	trap 'rm -rf "$WORK_DIR"' EXIT
	trap 'warn "failed at ${BASH_SOURCE[0]}:$LINENO; it is safe to fix the cause and re-run"' ERR

	info "$(date -Is) profile=$PROFILE user=$TARGET_USER dry-run=$DRY_RUN"
	local -a lists=(server)
	if [[ $PROFILE != server ]]; then
		if [[ $DISTRO == debian-* ]]; then
			ensure_firmware_source
			lists+=(firmware minimal)
		else
			lists+=(firmware-ubuntu minimal)
		fi
	fi
	[[ $DISTRO != ubuntu-* ]] || need_components universe
	[[ $PROFILE != gui ]] || lists+=(gui)
	install_packages "${lists[@]}"
	install_upstream
	if [[ $PROFILE != server ]]; then
		configure_system
		configure_network
	fi
	install_bin
	install_dotfiles /etc/skel root:root
	install_dotfiles "$USER_HOME" "$TARGET_USER:$(id -gn "$TARGET_USER")"
	if [[ $PROFILE != server ]]; then
		configure_user
		configure_login
	fi
	((UNITS_CHANGED == 0)) || run systemctl daemon-reload

	if ((CHANGES == 0)); then
		info "Nothing to change"
	elif [[ $DRY_RUN == 1 ]]; then
		info "Dry run finished: $CHANGES steps would run"
	elif [[ $PROFILE == server ]]; then
		info "Finished. From another computer: ssh -t $TARGET_USER@THIS_COMPUTER cui-ssh"
	else
		info "Finished. Reboot to start the new session: sudo reboot"
		[[ ! -d $BACKUP_DIR ]] || info "Replaced files were saved in $BACKUP_DIR"
	fi
}

main "$@"
