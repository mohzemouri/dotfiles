#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE}")" && pwd)"
PKG_DIR="$DOTFILES_DIR/packages"

STOW_DIRS=(
  nvim
  zsh
  starship
  hypr
  kitty
  tmux
  noctalia
  quickshell
)

# Helper to read package files, ignoring comments (#) and blank lines
read_packages() {
  local file="$1"
  if [[ -f "$file" ]]; then
    grep -Ev '^\s*($|#)' "$file"
  fi
}

# Prompt user to install an AUR helper if none is present
install_aur_helper() {
  read -rp "No AUR helper (paru/yay) found. Install one now? [y/N]: " confirm
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    return 1
  fi

  local choice helper_pkg
  while true; do
    read -rp "Which AUR helper would you like to install? (1) paru  (2) yay [1/2]: " choice
    case "$choice" in
      1|paru)
        helper_pkg="paru-bin"
        break
        ;;
      2|yay)
        helper_pkg="yay-bin"
        break
        ;;
      *)
        echo "Invalid choice. Please enter 1 for paru or 2 for yay."
        ;;
    esac
  done

  printf "Building and installing %s...\n" "$helper_pkg"
  local tmp_dir
  tmp_dir="$(mktemp -d)"
  git clone "https://archlinux.org{helper_pkg}.git" "$tmp_dir/$helper_pkg"
  (
    cd "$tmp_dir/$helper_pkg"
    makepkg -si --noconfirm
  )
  rm -rf "$tmp_dir"
}

printf "Installing official packages via pacman...\n"
mapfile -t PACMAN_PKGS < <(read_packages "$PKG_DIR/pacman.txt")
if (( ${#PACMAN_PKGS[@]} > 0 )); then
  sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"
fi

printf "\nChecking AUR packages...\n"
mapfile -t AUR_PKGS < <(read_packages "$PKG_DIR/aur.txt")
if (( ${#AUR_PKGS[@]} > 0 )); then
  if ! command -v paru &>/dev/null && ! command -v yay &>/dev/null; then
    install_aur_helper || true
  fi

  if command -v paru &>/dev/null; then
    paru -S --needed --noconfirm "${AUR_PKGS[@]}"
  elif command -v yay &>/dev/null; then
    yay -S --needed --noconfirm "${AUR_PKGS[@]}"
  else
    printf "Skipping AUR packages: %s\n" "${AUR_PKGS[*]}"
  fi
fi

printf "\nConfiguring /etc/zsh/zshenv for XDG_CONFIG_HOME and ZDOTDIR...\n"
sudo mkdir -p /etc/zsh
sudo tee /etc/zsh/zshenv >/dev/null <<'EOF'
if [[ -z "$XDG_CONFIG_HOME" ]]; then
  export XDG_CONFIG_HOME="$HOME/.config"
fi

if [[ -d "$XDG_CONFIG_HOME/zsh" ]]; then
  export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
EOF

printf "\nBacking up any existing configurations...\n"
backup_if_exists() {
  if [ -e "$1" ] && [ ! -L "$1" ]; then
    local backup="${1}.bak.$(date +%Y%m%d_%H%M%S)"
    echo "Backing up $1 to $backup"
    mv "$1" "$backup"
  fi
}

mkdir -p "$HOME/.config"

backup_if_exists "$HOME/.zshrc"
backup_if_exists "$HOME/.config/zsh"
backup_if_exists "$HOME/.tmux.conf"
backup_if_exists "$HOME/.config/nvim"
backup_if_exists "$HOME/.config/starship.toml"
backup_if_exists "$HOME/.config/hypr"
backup_if_exists "$HOME/.config/kitty"
backup_if_exists "$HOME/.config/tmux"
backup_if_exists "$HOME/.config/noctalia"
backup_if_exists "$HOME/.config/quickshell"

printf "\nSymlinking dotfiles with GNU Stow...\n"
cd "$DOTFILES_DIR"
for dir in "${STOW_DIRS[@]}"; do
  if [ -d "$dir" ]; then
    stow -R -t "$HOME" "$dir"
    printf "Symlinked %s\n" "$dir"
  else
    echo "Directory $dir does not exist in $DOTFILES_DIR, skipping..."
  fi
done

printf "\nSyncing Neovim plugins via vim.pack...\n"
nvim --headless "+lua vim.pack.update()" +qa

ZSH_PATH="$(command -v zsh)"
if [ "$(getent passwd "$USER" | cut -d: -f7)" != "$ZSH_PATH" ]; then
  echo "Changing default shell to Zsh..."
  sudo chsh -s "$ZSH_PATH" "$USER"
fi

printf "\n\n🥳 Setup complete! Log out and select Hyprland (or restart your terminal) to apply changes.\n"
    export XDG_CONFIG_HOME="$HOME/.config"
fi

if [[ -d "$XDG_CONFIG_HOME/zsh" ]]
then
    export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
EOF

printf "\nBacking up any existing configurations...\n"
backup_if_exists() {
  if [ -e "$1" ] && [ ! -L "$1" ]; then
    echo "Backing up $1 to $1.bak"
    mv "$1" "$1.bak"
  fi
}

backup_if_exists "$HOME/.zshrc"
backup_if_exists "$HOME/.config/zsh"
backup_if_exists "$HOME/.tmux.conf"
backup_if_exists "$HOME/.config/nvim"
backup_if_exists "$HOME/.config/starship.toml"
backup_if_exists "$HOME/.config/hypr"
backup_if_exists "$HOME/.config/kitty"
backup_if_exists "$HOME/.config/tmux"
backup_if_exists "$HOME/.config/noctalia"

printf "\nSymlinking dotfiles with GNU Stow...\n"
cd "$DOTFILES_DIR"
for dir in "${STOW_DIRS[@]}"; do
  if [ -d "$dir" ]; then
    stow -R "$dir"
    printf "Symlinked $dir\n"
  else
    echo "Directory $dir does not exist in $DOTFILES_DIR, skipping..."
  fi
done

printf "\nSyncing Neovim plugins via vim.pack...\n"
nvim --headless "+lua vim.pack.update()" +qa

if [ "$SHELL" != "$(which zsh)" ]; then
  echo "Changing default shell to Zsh..."
  chsh -s "$(which zsh)"
fi

printf "\n\n🥳 Setup complete! Log out and select Hyprland (or restart your terminal) to apply changes.\n"
