# shellcheck shell=bash
# Helper scripts and user configuration.

BASHRC_LINE='[ -r ~/.config/cui/bashrc ] && . ~/.config/cui/bashrc'

install_bin() {
	local f
	for f in "$REPO"/bin/*; do
		put_file "$f" "/usr/local/bin/$(basename "$f")" 755
	done
	for f in "$REPO"/{themes,templates,keys}/* "$REPO"/docs/*.md; do
		put_dir "/usr/local/share/cui-linux/$(basename "$(dirname "$f")")"
		put_file "$f" "/usr/local/share/cui-linux/${f#"$REPO"/}" 644
	done
}

# put_dotfile SOURCE DEST OWNER
# Remembers the hash of what was installed. A file that was edited since then
# (by the user, or by a program such as btop) is kept.
put_dotfile() {
	local src=$1 dest=$2 owner=$3 stamp=$STATE_DIR/dotfiles$2 new current
	new=$(sha256sum <"$src")
	if [[ -f $stamp ]]; then
		if [[ $(<"$stamp") == "$new" ]]; then
			# Unedited files that predate the manifest; edited ones stay the user's.
			[[ $(sha256sum <"$dest" 2>/dev/null) != "$new" ]] || record_existing "$dest"
			return 0
		fi
		current=$(sha256sum <"$dest" 2>/dev/null || true)
		if [[ $current != "$(<"$stamp")" ]]; then
			warn "$dest was edited; keeping it. New version: $src"
			return 0
		fi
	fi
	put_dir "$(dirname "$dest")" "$owner"
	put_file "$src" "$dest" 644 "$owner"
	put_text "$stamp" 644 <<<"$new"
}

# install_dotfiles HOME OWNER
install_dotfiles() {
	local home=$1 owner=$2 rel
	while IFS= read -r -d '' rel; do
		case $PROFILE:$rel in
		server:.config/foot/*) continue ;;
		gui:*) ;;
		*:.config/sway/* | *:.config/kanshi/*) continue ;;
		esac
		put_dotfile "$REPO/dotfiles/$rel" "$home/$rel" "$owner"
	done < <(cd "$REPO/dotfiles" && find . -type f -printf '%P\0' | sort -z)
	record home - "$home"
	add_bashrc_line "$home/.bashrc" "$owner"
}

add_bashrc_line() {
	local file=$1 owner=$2 tmp
	if [[ -f $file ]] && grep -qxF "$BASHRC_LINE" "$file"; then return 0; fi
	tmp=$(mktemp "$WORK_DIR/bashrc.XXXXXX")
	[[ ! -f $file ]] || cat "$file" >"$tmp"
	printf '\n# cui-linux shell integration\n%s\n' "$BASHRC_LINE" >>"$tmp"
	put_file "$tmp" "$file" 644 "$owner"
}
