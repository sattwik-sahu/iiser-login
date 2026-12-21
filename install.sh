#!/bin/sh
# Installer for iiser-login.
#
#   curl -fsSL https://raw.githubusercontent.com/sattwik-sahu/iiser-login/main/install.sh | sh
#
# Options (environment variables):
#   IISER_LOGIN_INSTALL_DIR   where to put the script (default: ~/.local/bin)
#   IISER_LOGIN_VERSION       branch or tag to install  (default: main)
#
# Written for POSIX sh, because it runs through `| sh`. Never asks for or
# stores your password: that happens later, when you run `iiser-login --start`.

set -eu

REPO="sattwik-sahu/iiser-login"
VERSION="${IISER_LOGIN_VERSION:-main}"
INSTALL_DIR="${IISER_LOGIN_INSTALL_DIR:-$HOME/.local/bin}"
URL="https://raw.githubusercontent.com/$REPO/$VERSION/iiser-login"

if [ -t 1 ]; then B=$(printf '\033[1m'); R=$(printf '\033[31m'); G=$(printf '\033[32m'); N=$(printf '\033[0m')
else B=""; R=""; G=""; N=""; fi
say()  { printf '%s\n' "$*"; }
die()  { printf '%serror:%s %s\n' "$R" "$N" "$*" >&2; exit 1; }

[ "$(uname -s)" = Linux ] || die "iiser-login only supports Linux."

missing=""
for cmd in bash curl grep setsid flock mktemp; do
    command -v "$cmd" >/dev/null 2>&1 || missing="$missing $cmd"
done
[ -z "$missing" ] || die "missing required commands:$missing (try: sudo apt install curl util-linux)"
echo x | grep -P x >/dev/null 2>&1 || die "GNU grep with -P support is required."

say "Installing ${B}iiser-login${N} ($VERSION) to $INSTALL_DIR"
mkdir -p "$INSTALL_DIR"
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
# Time limits and retries, so a stalled connection fails instead of hanging.
curl -fsSL --connect-timeout 10 --max-time 60 --retry 3 --retry-delay 2 \
    "$URL" -o "$tmp" || die "download failed: $URL"
head -n1 "$tmp" | grep -q '^#!.*bash' || die "downloaded file is not the iiser-login script."
chmod 755 "$tmp"
mv -f "$tmp" "$INSTALL_DIR/iiser-login"
trap - EXIT

# Remove the plaintext credentials file left by the old gist version, if any.
old="$HOME/.config/iiser-login/credentials"
if [ -f "$old" ]; then
    if command -v shred >/dev/null 2>&1; then shred -u "$old"; else rm -f "$old"; fi
    say "Removed the old plaintext credentials file ($old)."
fi

say "${G}Installed.${N}"

case ":$PATH:" in
*":$INSTALL_DIR:"*) ;;
*)
    say ""
    case "${SHELL:-}" in
    */fish)
        say "$INSTALL_DIR is not on your PATH. Run this once, then open a new terminal:"
        say "    fish_add_path $INSTALL_DIR" ;;
    *)
        case "${SHELL:-}" in */zsh) rc="~/.zshrc" ;; *) rc="~/.bashrc" ;; esac
        say "$INSTALL_DIR is not on your PATH. Add this line to $rc and open a new terminal:"
        say "    export PATH=\"$INSTALL_DIR:\$PATH\"" ;;
    esac
    ;;
esac

say ""
say "Next, after each boot, run:"
say "    ${B}iiser-login --start${N}"
