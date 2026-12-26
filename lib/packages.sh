# shellcheck shell=bash
# APT packages and pinned upstream binaries.

read_list() { sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$REPO/packages/$1.list"; }

is_installed() {
	[[ $(dpkg-query -W -f='${db:Status-Status}' "$1" 2>/dev/null) == installed ]]
}

# DISTRO is for example debian-13 or ubuntu-26.04.
find_distro() {
	# shellcheck source=/dev/null disable=SC2034 # read by the scripts that load this
	DISTRO=$(. /etc/os-release && echo "${ID:-unknown}-${VERSION_ID:-unknown}")
}

# Ubuntu switches these on by default, so a missing one was somebody's choice.
need_components() {
	local component
	for component in "$@"; do
		# shellcheck disable=SC2016 # apt expands $(COMPONENT), not the shell
		apt-get indextargets --format '$(COMPONENT)' | grep -x "$component" >/dev/null ||
			die "packages from Ubuntu's \"$component\" section are needed. Run: sudo add-apt-repository $component"
	done
}

ensure_firmware_source() {
	# No grep -q in pipelines: with pipefail, the early exit would look like a failure.
	# shellcheck disable=SC2016 # apt expands $(COMPONENT), not the shell
	if apt-get indextargets --format '$(COMPONENT)' | grep -x non-free-firmware >/dev/null; then
		return 0
	fi
	put_text /etc/apt/sources.list.d/cui-linux-firmware.sources 644 <<-SOURCES
		Types: deb
		URIs: http://deb.debian.org/debian
		Suites: trixie trixie-updates
		Components: non-free-firmware
		Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

		Types: deb
		URIs: http://security.debian.org/debian-security
		Suites: trixie-security
		Components: non-free-firmware
		Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
	SOURCES
}

# install_packages LIST...: everything named in packages/LIST.list
install_packages() {
	local list
	local -a wanted=()
	for list in "$@"; do
		mapfile -t -O "${#wanted[@]}" wanted < <(read_list "$list")
	done
	install_named "${wanted[@]}"
}

install_named() {
	local pkg
	local -a wanted=("$@") missing=()
	if [[ -n $(dpkg --audit) ]]; then
		info "Finishing an interrupted package installation"
		run dpkg --configure -a
	fi
	for pkg in "${wanted[@]}"; do
		is_installed "$pkg" || missing+=("$pkg")
	done
	# uninstall.sh needs to know that the login screen is ours.
	if ((LEGACY)) && is_installed greetd && ! is_recorded greetd; then record package - greetd; fi
	if ((${#missing[@]} == 0)); then
		info "All ${#wanted[@]} Debian packages already installed"
		return 0
	fi
	info "Installing ${#missing[@]} Debian packages"
	# Wait for the lock: Ubuntu often installs updates by itself after a start.
	run apt-get -o DPkg::Lock::Timeout=300 update
	run env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
		-o DPkg::Lock::Timeout=300 \
		-o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "${missing[@]}"
	for pkg in "${missing[@]}"; do record package - "$pkg"; done
}

# The stamp lists the archive hash and the hash of every installed file, so a
# re-run detects both a version bump in the repo and a damaged binary.
upstream_current() {
	local stamp=$STATE_DIR/upstream/$1
	[[ -f $stamp && $(head -n1 "$stamp") == "# $2" ]] || return 1
	tail -n +2 "$stamp" | sha256sum --check --status 2>/dev/null
}

install_upstream() {
	local name version sha url dir archive
	while read -r name version sha url; do
		if [[ $name == nerd-symbols && $PROFILE == server ]]; then continue; fi
		if upstream_current "$name" "$sha"; then
			info "$name $version already installed"
			continue
		fi
		info "Installing $name $version from upstream"
		if [[ $DRY_RUN == 1 ]]; then
			run download-and-verify "$url" "$sha"
			continue
		fi
		dir=$WORK_DIR/$name
		archive=$WORK_DIR/$name.archive
		mkdir "$dir"
		run curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 -o "$archive" "$url"
		echo "$sha  $archive" | sha256sum --check --quiet - || die "checksum mismatch for $url"
		local -a files=()
		case $name in
		zellij)
			tar -C "$dir" -xzf "$archive"
			files=("$dir/zellij" /usr/local/bin/zellij 755)
			;;
		yazi)
			7z x -y "-o$dir" "$archive" >/dev/null
			files=("$dir/yazi-x86_64-unknown-linux-musl/yazi" /usr/local/bin/yazi 755
				"$dir/yazi-x86_64-unknown-linux-musl/ya" /usr/local/bin/ya 755)
			;;
		nerd-symbols)
			tar -C "$dir" -xJf "$archive"
			files=("$dir/SymbolsNerdFontMono-Regular.ttf"
				/usr/local/share/fonts/cui-linux/SymbolsNerdFontMono-Regular.ttf 644)
			;;
		*) die "no install rule for upstream package $name" ;;
		esac
		install_upstream_files "$name" "$sha" "${files[@]}"
		[[ $name != nerd-symbols ]] || run fc-cache -f
	done < <(read_list upstream)
}

install_upstream_files() {
	local name=$1 sha=$2 stamp
	shift 2
	stamp=$(mktemp "$WORK_DIR/stamp.XXXXXX")
	echo "# $sha" >"$stamp"
	while (($#)); do
		put_dir "$(dirname "$2")"
		put_file "$1" "$2" "$3"
		sha256sum "$2" >>"$stamp"
		shift 3
	done
	put_dir "$STATE_DIR/upstream"
	put_file "$stamp" "$STATE_DIR/upstream/$name" 644
}
