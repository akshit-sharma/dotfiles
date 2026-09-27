#!/usr/bin/env bash
# install.sh - Automated GNU Stow installer for akshit-sharma dotfiles

set -e

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGES=(bash nvim tmux wezterm git bin theme kde)

# Package Registry: Maps package to its top-level target directory in $HOME
get_package_target() {
    case "$1" in
        bash) echo "$HOME/.bashrc.d" ;;
        nvim) echo "$HOME/.config/nvim" ;;
        tmux) echo "$HOME/.config/tmux" ;;
        wezterm) echo "$HOME/.config/wezterm" ;;
        theme) echo "$HOME/.config/theme" ;;
        *) echo "" ;;
    esac
}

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

# Parse target packages: default is "all"
SELECTED_PACKAGES=()
if [[ $# -eq 0 ]] || [[ "$1" == "all" ]]; then
    SELECTED_PACKAGES=("${PACKAGES[@]}")
else
    SELECTED_PACKAGES=("$@")
fi

echo "Target package(s): ${SELECTED_PACKAGES[*]}"
cd "$DOTFILES_DIR"

for pkg in "${SELECTED_PACKAGES[@]}"; do
    if [[ ! -d "$pkg" ]]; then
        echo " -> Warning: Package directory '$pkg' does not exist in $DOTFILES_DIR. Skipping."
        continue
    fi

    # Clean target directory ONLY if installing that specific package
    target_dir=$(get_package_target "$pkg")
    if [[ -n "$target_dir" && -d "$target_dir" && ! -L "$target_dir" ]]; then
        if [[ -z "$(find "$target_dir" -type f 2>/dev/null)" ]]; then
            echo " -> Cleaning empty physical directory for $pkg: $target_dir"
            rm -rf "$target_dir"
        fi
    fi

    echo " -> Stowing package: $pkg"
    stow -R --target="$HOME" "$pkg"
done

echo ""
echo "Installation complete!"
echo "Run 'dotfiles status' to check package symlinks."
