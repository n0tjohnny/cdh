#!/bin/sh
# Install or update cdh.
#   From a clone:   ./install.sh          installs the cdh.zsh next to this script
#   From the web:   curl ... -o /tmp/cdh-install.sh && sh /tmp/cdh-install.sh   downloads the latest release
# Then it loads cdh from your login shell's startup file. Safe to run again.
set -eu

REPO="${CDH_REPO:-n0tjohnny/cdh}"
DEST="${XDG_DATA_HOME:-$HOME/.local/share}/cdh"
TARGET="$DEST/cdh.zsh"
TMP="$TARGET.tmp"

# Prints the version, or nothing when the file is missing or not cdh (always succeeds)
version_of() {
    if [ -f "$1" ]; then sed -n 's/^CDH_VERSION="\(.*\)"$/\1/p' "$1"; fi
}

mkdir -p "$DEST"
trap 'rm -f "$TMP"' EXIT

# Run as a file next to cdh.zsh (a clone); piped into sh, $0 is the shell itself
here=$(dirname "$0")
if [ "${0##*/}" = install.sh ] && [ -f "$here/cdh.zsh" ]; then
    cp "$here/cdh.zsh" "$TMP"
else
    url="https://github.com/$REPO/releases/latest/download/cdh.zsh"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$TMP" || { echo "Error: download failed: $url" >&2; exit 1; }
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$TMP" "$url" || { echo "Error: download failed: $url" >&2; exit 1; }
    else
        echo "Error: curl or wget is required" >&2
        exit 1
    fi
fi

# Never replace a working copy with something that is not cdh (e.g. an error page)
new=$(version_of "$TMP")
if [ -z "$new" ]; then
    echo "Error: not a cdh script, nothing changed" >&2
    exit 1
fi
old=$(version_of "$TARGET")
mv "$TMP" "$TARGET"
if [ "$old" = "$new" ]; then
    echo "✓ cdh $new already up to date ($TARGET)"
elif [ -n "$old" ]; then
    echo "✓ cdh $old -> $new ($TARGET)"
else
    echo "✓ Installed cdh $new ($TARGET)"
fi

line="source \"$TARGET\""
case "${SHELL:-}" in
    */zsh) rc="${ZDOTDIR:-$HOME}/.zshrc" ;;
    */bash) rc="$HOME/.bashrc" ;;
    *)
        echo "Add this line to your shell's startup file:"
        echo "  $line"
        exit 0
        ;;
esac

# Only an active (uncommented) line that loads this exact file counts as already loaded
active=$( [ -f "$rc" ] && grep -v '^[[:space:]]*#' "$rc" || true )
rel=""
case "$TARGET" in "$HOME"/*) rel=${TARGET#"$HOME"/} ;; esac
if printf '%s\n' "$active" | grep -qF -e "$TARGET" ${rel:+-e "~/$rel" -e "\$HOME/$rel" -e "\${HOME}/$rel"}; then
    echo "✓ Already loaded from $rc"
else
    printf '\n# cdh - directory history\n%s\n' "$line" >> "$rc"
    echo "✓ Added to $rc"
    # The appended line runs last, so it wins; an older line would still load first
    if printf '%s\n' "$active" | grep -q 'cdh\.zsh'; then
        echo "Note: $rc also loads another copy of cdh; remove that line:" >&2
        printf '%s\n' "$active" | grep 'cdh\.zsh' | sed 's/^/  /' >&2
    fi
fi
# In a terminal, ask the save mode and sort now with cdh's own prompt; cdh then skips its first-run questions
if [ -t 0 ] && [ -t 1 ]; then
    echo ""
    # shellcheck disable=SC2016  # expanded by the child shell
    "$SHELL" -c '. "$1" && _cdh_check_upgrade' cdh "$TARGET" || true
fi
echo "Open a new terminal (or run: source $rc), then run: cdh"
