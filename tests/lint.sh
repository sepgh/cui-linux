#!/usr/bin/env bash
# Static checks: shell scripts, formatting, themes, shortcuts and links in docs.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
files=(install.sh uninstall.sh mac.sh lib/*.sh bin/* tests/*.sh dotfiles/.config/cui/bashrc dotfiles/.config/cui/env)
shellcheck --external-sources "${files[@]}"
shfmt -d "${files[@]}"
echo "lint: ${#files[@]} files OK"

# Defaults only: the settings of whoever runs this must not matter.
export CUI_SHARE=$PWD XDG_CONFIG_HOME=/nonexistent
for theme in themes/*.theme; do
	bin/cui-theme check "$(basename "$theme" .theme)" >/dev/null || {
		echo "$theme: not readable enough" >&2
		exit 1
	}
done
bin/cui-keys check

broken=0
for page in README.md docs/*.md; do
	while IFS= read -r link; do
		[[ $link != http* && -n $link ]] || continue
		[[ -e $(dirname "$page")/$link ]] || {
			echo "$page: broken link $link" >&2
			broken=1
		}
	done < <(grep -oE '\]\([^)#]+' "$page" | cut -c3-)
done
((broken == 0))
echo "Themes, shortcuts and links OK"
