# Dotfiles Repository

Modular, high-performance Linux dotfiles repository for Arch Linux with GNU Stow, Neovim (Lua), Tmux (Catppuccin), WezTerm, and KDE Plasma 6 integration.

## Package Architecture (GNU Stow Layout)

This repository is structured into isolated, top-level **GNU Stow** packages:

```
~/dotfiles/
├── install.sh                  # One-command installer using stow
├── README.md
├── archive_backup/             # Tarball backup of legacy configurations
├── bash/                       # Target: ~
│   ├── .bashrc                 # Clean entrypoint (<25 lines)
│   ├── .inputrc                # Readline history keybindings (Alt-k/j)
│   └── .bashrc.d/              # Modular scripts
│       ├── 000_env.sh          # Environment & XDG variables
│       ├── 010_path.sh         # System & local PATH additions
│       ├── 020_aliases.sh      # Essential aliases (ls, grep, rvim, ovim, twk, theme)
│       ├── 030_lazy_loaders.sh # Lazy loaders & tool completions
│       ├── 040_wezterm.sh      # WezTerm SSH domain launcher (wssh)
│       ├── 050_git_prompt.sh   # PS1 prompt & merge conflict indicator
│       ├── 060_keybindings.sh  # Readline bindings (Alt-k/j history navigation)
│       ├── 100_tmux_history.sh # Dynamic workspace, tab & directory history management
│       ├── 110_tmux_status.sh  # Real-time tmux status reporting (@cmd_status)
│       ├── 150_fzf.sh          # FZF options, keybindings & global history search (fh)
│       ├── 160_theme.sh        # Theme-toggle env & completions
│       └── 200_github.sh       # GitHub CLI helpers & fzf pickers
├── nvim/                       # Target: ~/.config/nvim (Lua, lazy.nvim, LSP)
├── tmux/                       # Target: ~/.config/tmux (Catppuccin, scripts, TPM)
├── wezterm/                    # Target: ~/.config/wezterm (wezterm.lua)
├── git/                        # Target: ~ (.gitconfig)
├── theme/                      # Target: ~/.config/theme (theme-toggle env)
├── kde/                        # Target: ~/.config (KDE Plasma 6 shortcuts & rules)
└── bin/                        # Target: ~/.local/bin
    └── .local/bin/
        ├── twk                 # Upgraded 5-window tmux workspace manager
        ├── dotfiles            # Dotfiles management CLI helper
        ├── kde-config-sync     # KDE shortcuts & rules backup/restore tool
        └── theme-toggle        # System-wide Light/Dark theme switcher
```

---

## Installation & Quick Start

### 1. Install GNU Stow
```bash
sudo pacman -S stow
```

### 2. Stow Packages
You can stow all packages automatically using the installer:
```bash
cd ~/dotfiles
./install.sh
```

Or stow individual packages manually:
```bash
stow -R bash nvim tmux wezterm git bin theme kde
```

---

## Custom Tooling & Workflows

### 1. Upgraded `twk` (tmux-workon) & Dynamic History Management
Spawns or attaches to a tmux workspace with 5 pre-configured windows (`editor`, `runner`, `extra`, `logs`, `misc`), automatic virtual environment detection, and workspace/tab-isolated bash history.

- **Inside Tmux (`twk`)**: Isolates history per workspace session and tab (`~/.cache/bash_history/workspaces/<SESSION_NAME>/w1_editor.sh`, `w2_runner.sh`, etc.). Supports optional pane-level isolation (`TMUX_PANE_HISTORY=1`).
- **Outside Tmux**: Automatically isolates history by project directory (`~/.cache/bash_history/dirs/<DIR_SLUG>.sh`) and dynamically switches history when you `cd` between workspaces.
- **Global History Search (`fh` / `hfind`)**: Search across all workspace, tab, and directory histories with FZF (`fh` or press `Ctrl+Alt+R`).

```bash
# Interactive workspace launcher (FZF picker)
twk

# Launch session for specific folder or session name
twk myproject

# Explicit virtual environment
twk myproject -e myenv

# Search global history across all workspaces & tabs
fh          # or press Ctrl+Alt+R in terminal
```

### 2. `dotfiles` Management CLI
Manage package symlinks and check repository diffs cleanly:

```bash
dotfiles status    # View stow package status & git state
dotfiles stow      # Re-stow all packages
dotfiles diff      # View diffs against active system configs
dotfiles clean     # Clean broken symlinks in $HOME
```

### 3. Future-Proof KDE Plasma 6 Sync (`kde-config-sync`)
Keeps keybindings (`kglobalshortcutsrc`) and window manager rules (`kwinrulesrc`) in dotfiles without hardcoding volatile desktop panel applet state:

```bash
kde-config-sync export  # Save active KDE shortcuts & rules to ~/dotfiles/kde/
kde-config-sync import  # Restore KDE shortcuts & rules to ~/.config/
```

### 4. `theme-toggle` (System Theme Switcher)
Seamlessly switches terminals, Neovim, and Tmux between Light (Catppuccin Latte) and Dark (Catppuccin Frappé) themes:

```bash
theme toggle
theme dark
theme light
```
