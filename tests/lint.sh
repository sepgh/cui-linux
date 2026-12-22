#!/usr/bin/env bash
# Run shellcheck and a formatting check on every shell script in the repo.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
files=(install.sh lib/*.sh bin/* tests/*.sh dotfiles/.config/cui/bashrc dotfiles/.config/cui/env)
shellcheck --external-sources "${files[@]}"
shfmt -d "${files[@]}"
echo "lint: ${#files[@]} files OK"
