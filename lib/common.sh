# shellcheck shell=bash
# Logging, dry-run handling and idempotent file installation.

STATE_DIR=/var/lib/cui-linux
BACKUP_DIR=$STATE_DIR/backups/$(date +%Y%m%d-%H%M%S)
CHANGES=0
UNITS_CHANGED=0

info() { printf '==> %s\n' "$*"; }
warn() { printf 'WARNING: %s\n' "$*" >&2; }
die() {
	printf 'ERROR: %s\n' "$*" >&2
	exit 1
}

# Every state-changing command goes through run (or put_file), so --dry-run
# cannot modify the system.
run() {
	CHANGES=$((CHANGES + 1))
	if [[ $DRY_RUN == 1 ]]; then
		printf '[dry-run] %s\n' "${*@Q}"
	else
		printf '+ %s\n' "${*@Q}"
		"$@"
	fi
}

# put_file SOURCE DEST MODE [OWNER]
# Copies only when content differs. An existing file is backed up first.
put_file() {
	local src=$1 dest=$2 mode=$3 owner=${4:-root:root}
	if [[ -f $dest ]] && cmp -s "$src" "$dest"; then
		if [[ $(stat -c '%a %U:%G' "$dest") != "$mode $owner" ]]; then
			run chown "$owner" "$dest"
			run chmod "$mode" "$dest"
		fi
		return 0
	fi
	if [[ -e $dest || -L $dest ]]; then
		run install -d -m 700 "$BACKUP_DIR"
		run cp -a --parents "$dest" "$BACKUP_DIR"
	fi
	run install -o "${owner%:*}" -g "${owner#*:}" -m "$mode" "$src" "$dest"
	# shellcheck disable=SC2034 # read by install.sh
	[[ $dest != /etc/systemd/system/* ]] || UNITS_CHANGED=1
}

# put_dir DEST [OWNER]: create a directory and missing parents with one owner.
put_dir() {
	local dest=$1 owner=${2:-root:root}
	[[ -d $dest ]] && return 0
	put_dir "$(dirname "$dest")" "$owner"
	run install -d -o "${owner%:*}" -g "${owner#*:}" -m 755 "$dest"
}

# put_text DEST MODE [OWNER]: like put_file, with content on stdin.
put_text() {
	local tmp
	tmp=$(mktemp "$WORK_DIR/text.XXXXXX")
	cat >"$tmp"
	put_dir "$(dirname "$1")"
	put_file "$tmp" "$@"
}

enable_unit() {
	systemctl is-enabled --quiet "$1" 2>/dev/null || run systemctl enable "$1"
}
