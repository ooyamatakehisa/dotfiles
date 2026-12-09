#!/bin/zsh

set -euo pipefail

DOTFILES_DIR="${0:A:h}"
ZDOTDIR_PATH="${ZDOTDIR:-$HOME}"
INDEED_MACHINE="${INDEED_MACHINE:-0}"
typeset -a FAILED_ITEMS=()

install_brew_formula() {
  local formula="$1"
  local existing_cmd="${2:-}"

  if brew list --formula "$formula" >/dev/null 2>&1; then
    echo "[skip] formula '$formula' already installed via Homebrew"
    return 0
  fi

  if [ -n "$existing_cmd" ] && command -v "$existing_cmd" >/dev/null 2>&1; then
    echo "[skip] '$formula' ('$existing_cmd' already installed at $(command -v "$existing_cmd"))"
    return 0
  fi

  echo "[install] formula '$formula'"
  if ! brew install "$formula"; then
    echo "[warn] failed to install formula '$formula'" >&2
    FAILED_ITEMS+=("formula:$formula")
  fi
}

install_brew_cask() {
  local cask="$1"
  shift

  if brew list --cask "$cask" >/dev/null 2>&1; then
    echo "[skip] cask '$cask' already installed via Homebrew"
    return 0
  fi

  local check_path
  for check_path in "$@"; do
    if [[ "$check_path" = /* ]]; then
      if [ -e "$check_path" ]; then
        echo "[skip] cask '$cask' (already installed at $check_path)"
        return 0
      fi
    else
      if [ -d "/Applications/$check_path" ]; then
        echo "[skip] cask '$cask' (already installed at /Applications/$check_path)"
        return 0
      fi
      if [ -d "$HOME/Applications/$check_path" ]; then
        echo "[skip] cask '$cask' (already installed at $HOME/Applications/$check_path)"
        return 0
      fi
    fi
  done

  echo "[install] cask '$cask'"
  if ! brew install --cask "$cask"; then
    echo "[warn] failed to install cask '$cask'" >&2
    FAILED_ITEMS+=("cask:$cask")
  fi
}

set_git_config_if_unset() {
  local key="$1"
  local value="$2"
  local current

  if current="$(git config --global --get "$key" 2>/dev/null)" && [ -n "$current" ]; then
    echo "[skip] git config --global $key already set ($current)"
    return 0
  fi

  git config --global "$key" "$value"
  echo "[set]  git config --global $key = $value"
}

link_dotfile() {
  local src="$1"
  local dst="$2"

  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
    echo "[skip] $dst already linked to $src"
    return 0
  fi

  if [ -e "$dst" ] && [ ! -L "$dst" ]; then
    local backup="${dst}.bak.$(date +%Y%m%d_%H%M%S)"
    mv "$dst" "$backup"
    echo "[backup] moved existing $dst to $backup"
  fi

  ln -sfn "$src" "$dst"
  echo "[link] $dst -> $src"
}

link_zprezto_runcoms() {
  setopt local_options extended_glob
  local rcfile name target

  for rcfile in "$ZDOTDIR_PATH"/.zprezto/runcoms/^README.md(.N); do
    name="${rcfile:t}"
    # .zshrc is managed by dotfiles below; keep existing .zprofile (e.g. brew shellenv)
    if [ "$name" = "zshrc" ]; then
      echo "[skip] zprezto runcom .$name (managed by dotfiles)"
      continue
    fi
    target="$ZDOTDIR_PATH/.$name"
    if [ -e "$target" ] || [ -L "$target" ]; then
      echo "[skip] $target already exists"
      continue
    fi
    ln -s "$rcfile" "$target"
    echo "[link] $target -> $rcfile"
  done
}

# ==============================
#  change default shell to zsh
# ==============================
CURRENT_SHELL="$(dscl . -read "$HOME" UserShell 2>/dev/null | awk '{print $2}')"
CURRENT_SHELL="${CURRENT_SHELL:-${SHELL:-}}"
if [ "$CURRENT_SHELL" = "/bin/zsh" ]; then
  echo "[skip] default shell is already /bin/zsh"
else
  echo "[set]  changing default shell to /bin/zsh"
  chsh -s /bin/zsh
fi

# ==============================
#  install command line tools
# ==============================
# Xcode Command Line Tools
if xcode-select -p >/dev/null 2>&1; then
  echo "[skip] Xcode Command Line Tools already installed ($(xcode-select -p))"
else
  echo "[install] Xcode Command Line Tools"
  xcode-select --install
  echo "Waiting for Xcode Command Line Tools installation to complete..."
  until xcode-select -p >/dev/null 2>&1; do
    sleep 5
  done
fi

# Homebrew
BREW_BIN=""
if command -v brew >/dev/null 2>&1; then
  BREW_BIN="$(command -v brew)"
elif [ -x /opt/homebrew/bin/brew ]; then
  BREW_BIN="/opt/homebrew/bin/brew"
elif [ -x /usr/local/bin/brew ]; then
  BREW_BIN="/usr/local/bin/brew"
fi

if [ -n "$BREW_BIN" ]; then
  echo "[skip] Homebrew already installed ($BREW_BIN)"
else
  echo "[install] Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  if [ -x /opt/homebrew/bin/brew ]; then
    BREW_BIN="/opt/homebrew/bin/brew"
  elif [ -x /usr/local/bin/brew ]; then
    BREW_BIN="/usr/local/bin/brew"
  elif command -v brew >/dev/null 2>&1; then
    BREW_BIN="$(command -v brew)"
  else
    echo "[error] Homebrew installation finished, but brew binary was not found" >&2
    exit 1
  fi
fi

ZPROFILE="$ZDOTDIR_PATH/.zprofile"
BREW_SHELLENV_LINE="eval \"\$($BREW_BIN shellenv)\""
if [ -f "$ZPROFILE" ] && grep -Fq "brew shellenv" "$ZPROFILE"; then
  echo "[skip] brew shellenv already present in $ZPROFILE"
else
  printf '\n%s\n' "$BREW_SHELLENV_LINE" >> "$ZPROFILE"
  echo "[set]  added brew shellenv to $ZPROFILE"
fi
eval "$("$BREW_BIN" shellenv)"

install_brew_formula tmux
install_brew_formula gh
install_brew_formula gotop
install_brew_formula eza
install_brew_formula bat
install_brew_formula fzf

# fzf key bindings & completion (non-interactive; .zshrc already sources ~/.fzf.zsh)
if [ -f "$HOME/.fzf.zsh" ]; then
  echo "[skip] $HOME/.fzf.zsh already exists"
elif [ -x "$(brew --prefix)/opt/fzf/install" ]; then
  echo "[set]  configuring fzf shell integration"
  "$(brew --prefix)/opt/fzf/install" --key-bindings --completion --no-update-rc
fi

# starship (Homebrew formula avoids sudo and interactive curl installer prompts)
install_brew_formula starship starship

# tlrc is the official Homebrew replacement for the removed tldr formula
install_brew_formula tlrc tldr

# fastfetch replaces the archived/removed neofetch formula
install_brew_formula fastfetch
install_brew_formula asciiquarium
install_brew_formula cmatrix

# install zprezto
if [ -d "$ZDOTDIR_PATH/.zprezto" ]; then
  echo "[skip] zprezto already installed at $ZDOTDIR_PATH/.zprezto"
else
  echo "[install] zprezto"
  git clone --recursive https://github.com/sorin-ionescu/prezto.git "$ZDOTDIR_PATH/.zprezto"
fi
link_zprezto_runcoms

# ==============================
#  install GUI apps
# ==============================
install_brew_cask zoom "zoom.us.app"
if [ "$INDEED_MACHINE" = "1" ]; then
  echo "[skip] cask 'docker-desktop' (skipped on Indeed machines; use OrbStack instead)"
else
  install_brew_cask docker-desktop "Docker.app"
fi
install_brew_cask google-chrome "Google Chrome.app"
install_brew_cask visual-studio-code "Visual Studio Code.app"
install_brew_cask slack "Slack.app"
install_brew_cask google-japanese-ime "/Library/Input Methods/GoogleJapaneseInput.app"
install_brew_cask notion "Notion.app"
install_brew_cask raycast "Raycast.app"
install_brew_cask spotify "Spotify.app"
install_brew_cask wezterm "WezTerm.app"

# ==============================
#  github setting
# ==============================
set_git_config_if_unset user.name "ooyamatakehisa"
set_git_config_if_unset user.email "ooyamatakehisa@gmail.com"
set_git_config_if_unset core.editor "vim"

# ==============================
#  create symbolic link
# ==============================
link_dotfile "$DOTFILES_DIR/.vimrc" "$HOME/.vimrc"
link_dotfile "$DOTFILES_DIR/.vim" "$HOME/.vim"
link_dotfile "$DOTFILES_DIR/.wezterm.lua" "$HOME/.wezterm.lua"
link_dotfile "$DOTFILES_DIR/.tmux.conf" "$HOME/.tmux.conf"
link_dotfile "$DOTFILES_DIR/.zshrc" "$ZDOTDIR_PATH/.zshrc"
link_dotfile "$DOTFILES_DIR/.zsh_cd_shortcuts" "$HOME/.zsh_cd_shortcuts"

# Machine-local & sensitive settings (NOT tracked in Git)
if [ -e "$HOME/.zshrc.local" ] || [ -L "$HOME/.zshrc.local" ]; then
  echo "[skip] $HOME/.zshrc.local already exists"
else
  cp "$DOTFILES_DIR/.zshrc.local.example" "$HOME/.zshrc.local"
  chmod 600 "$HOME/.zshrc.local"
  echo "[set]  created $HOME/.zshrc.local from example"
fi

# ==============================
#  Indeed machine ONLY settings
# ==============================
# NOTE: The following settings are for Indeed machines only.
# Run with `INDEED_MACHINE=1 ./setup_mac.sh` or execute manually on Indeed machines.
if [ "$INDEED_MACHINE" = "1" ]; then
  link_dotfile "$DOTFILES_DIR/.zshrc.indeed" "$HOME/.zshrc.indeed"

  # override-command (Indeed machine only):
  # Provide GNU versions of find/grep/sed/xargs under ~/override-command
  install_brew_formula findutils
  install_brew_formula grep
  install_brew_formula gnu-sed

  BREW_PREFIX="$(brew --prefix)"
  mkdir -p "$HOME/override-command"
  for pair in gfind:find ggrep:grep gsed:sed gxargs:xargs; do
    gnu_bin="${pair%%:*}"
    target_name="${pair##*:}"
    if [ -x "$BREW_PREFIX/bin/$gnu_bin" ]; then
      link_dotfile "$BREW_PREFIX/bin/$gnu_bin" "$HOME/override-command/$target_name"
    else
      echo "[warn] $BREW_PREFIX/bin/$gnu_bin not found; skipping override-command/$target_name" >&2
    fi
  done
fi

# ==============================
#  ssh setting
# ==============================
if [ -d "$HOME/.ssh" ]; then
  echo "[skip] $HOME/.ssh already exists"
else
  mkdir -p -m 700 "$HOME/.ssh"
  echo "[set]  created $HOME/.ssh"
fi

if (( ${#FAILED_ITEMS[@]} > 0 )); then
  echo "" >&2
  echo "Completed with failures:" >&2
  printf '  - %s\n' "${FAILED_ITEMS[@]}" >&2
  exit 1
fi

echo ""
echo "Setup completed successfully."
