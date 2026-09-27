#!/usr/bin/env bash
# install.sh - Automated GNU Stow installer for akshit-sharma dotfiles

set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(bash nvim tmux wezterm git bin theme kde)

echo "=========================================="
echo "    Akshit Sharma's Dotfiles Installer    "
echo "=========================================="

if ! command -v stow &>/dev/null; then
    echo "Warning: GNU Stow is not installed."
    echo "Please install GNU Stow using your package manager:"
    echo "  Arch Linux: sudo pacman -S stow"
    echo "  Ubuntu/Debian: sudo apt install stow"
    echo "  Fedora: sudo dnf install stow"
    echo ""
    echo "Alternatively, you can manually symlink the packages in $DOTFILES_DIR."
    exit 1
fi

echo "Stowing packages into $HOME..."
cd "$DOTFILES_DIR"

for pkg in "${PACKAGES[@]}"; do
    if [[ -d "$pkg" ]]; then
        echo " -> Stowing package: $pkg"
        stow -v -R --target="$HOME" "$pkg"
    fi
done

echo ""
echo "All packages stowed successfully!"
echo "Run 'dotfiles status' to check package symlinks."
