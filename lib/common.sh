# shellcheck shell=bash
# Logging, dry-run handling and idempotent file installation.

STATE_DIR=/var/lib/cui-linux
MANIFEST=$STATE_DIR/manifest
BACKUP_DIR=$STATE_DIR/backups/$(date +%Y%m%d-%H%M%S)
# Installed by a version that did not write a manifest.
LEGACY=0
[[ -f $MANIFEST || ! -d $STATE_DIR/backups ]] || LEGACY=1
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

# record KIND VALUE NAME: note a change for uninstall.sh, one line per NAME.
# The first KIND wins: a file we created stays "created" when it is updated.
record() {
	local kind=$1 value=$2 name=$3 old
	[[ $DRY_RUN == 0 ]] || return 0
	mkdir -p "$STATE_DIR"
	touch "$MANIFEST"
	old=$(awk -F '\t' -v n="$name" '$3 == n {print $1; exit}' "$MANIFEST")
	awk -F '\t' -v n="$name" '$3 != n' "$MANIFEST" >"$WORK_DIR/manifest"
	printf '%s\t%s\t%s\n' "${old:-$kind}" "$value" "$name" >>"$WORK_DIR/manifest"
	cat "$WORK_DIR/manifest" >"$MANIFEST"
}

is_recorded() { [[ -f $MANIFEST ]] && awk -F '\t' -v n="$1" '$3 == n {found = 1} END {exit !found}' "$MANIFEST"; }

record_file() {
	[[ $DRY_RUN == 0 && $2 != "$STATE_DIR"/* ]] || return 0
	record "$1" "$(sha256sum <"$2" | cut -d' ' -f1)" "$2"
}

# origin_of FILE: was an existing file here before cui-linux ("replaced"), or is
# it one of ours ("created")? Versions without a manifest saved the originals in
# their first backup; later backups hold our own older files.
origin_of() {
	local -a backups=("$STATE_DIR"/backups/*/)
	case $1 in
	*cui-* | *.config/cui/*) echo created ;;
	*) if ((LEGACY)) && [[ ! -e ${backups[0]}$1 ]]; then echo created; else echo replaced; fi ;;
	esac
}

# An up-to-date file that is not in the manifest yet.
record_existing() {
	if is_recorded "$1"; then return 0; fi
	if ((LEGACY)); then record_file "$(origin_of "$1")" "$1"; else record_file created "$1"; fi
}

# put_file SOURCE DEST MODE [OWNER]
# Copies only when content differs. An existing file is backed up first.
put_file() {
	local src=$1 dest=$2 mode=$3 owner=${4:-root:root} kind=created
	if [[ -f $dest ]] && cmp -s "$src" "$dest"; then
		if [[ $(stat -c '%a %U:%G' "$dest") != "$mode $owner" ]]; then
			run chown "$owner" "$dest"
			run chmod "$mode" "$dest"
		fi
		record_existing "$dest"
		return 0
	fi
	if [[ -e $dest || -L $dest ]]; then
		kind=$(origin_of "$dest")
		run install -d -m 700 "$BACKUP_DIR"
		run cp -a --parents "$dest" "$BACKUP_DIR"
	fi
	run install -o "${owner%:*}" -g "${owner#*:}" -m "$mode" "$src" "$dest"
	record_file "$kind" "$dest"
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
