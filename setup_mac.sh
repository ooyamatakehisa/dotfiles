#! /bin/zsh

# ==============================
#  change default shell to zsh
# ==============================
chsh -s /bin/zsh



# ==============================
#  install command line tools
# ==============================
# install homebrew
xcode-select --install
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
(echo; echo 'eval "$(/opt/homebrew/bin/brew shellenv)"') >> /Users/toyama/.zprofile
eval "$(/opt/homebrew/bin/brew shellenv)"

brew install tmux
brew install gh
brew install gotop
brew install eza
brew install bat
brew install fzf
$(brew --prefix)/opt/fzf/install
curl -sS https://starship.rs/install.sh | sh

brew install tldr

# install zprezto
git clone --recursive https://github.com/sorin-ionescu/prezto.git "${ZDOTDIR:-$HOME}/.zprezto"
setopt EXTENDED_GLOB
for rcfile in "${ZDOTDIR:-$HOME}"/.zprezto/runcoms/^README.md(.N); do
  ln -s "$rcfile" "${ZDOTDIR:-$HOME}/.${rcfile:t}"
done


brew install neofetch
brew install asciiquarium
brew install cmatrix

# ==============================
#  install GUI apps
# ==============================
brew install zoom
brew install docker
brew install google-chrome
brew install visual-studio-code
brew install slack
brew install google-japanese-ime
brew install notion
brew install raycast
brew install spotify

brew tap wez/wezterm
brew install --cask wez/wezterm/wezterm



# ==============================
#  github setting
# ==============================
git config --global user.name "ooyamatakehisa"
git config --global user.email "ooyamatakehisa@gmail.com"
git config --global core.editor vim



# ==============================
#  create symbolic link
# ==============================
DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"

ln -sf "$DOTFILES_DIR/.vimrc" ~/.vimrc
ln -sf "$DOTFILES_DIR/.vim" ~/.vim
ln -sf "$DOTFILES_DIR/.wezterm.lua" ~/.wezterm.lua
ln -sf "$DOTFILES_DIR/.tmux.conf" ~/.tmux.conf
ln -sf "$DOTFILES_DIR/.zshrc" ~/.zshrc
ln -sf "$DOTFILES_DIR/.zsh_cd_shortcuts" ~/.zsh_cd_shortcuts

# Machine-local & sensitive settings (NOT tracked in Git)
if [ ! -f ~/.zshrc.local ]; then
  cp "$DOTFILES_DIR/.zshrc.local.example" ~/.zshrc.local
  chmod 600 ~/.zshrc.local
fi

# ==============================
#  Indeed machine ONLY settings
# ==============================
# NOTE: The following settings are for Indeed machines only.
# Run with `INDEED_MACHINE=1 ./setup_mac.sh` or execute manually on Indeed machines.
if [ "${INDEED_MACHINE:-0}" = "1" ]; then
  ln -sf "$DOTFILES_DIR/.zshrc.indeed" ~/.zshrc.indeed

  # override-command (Indeed machine only):
  # Provide GNU versions of find/grep/sed/xargs under ~/override-command
  brew install findutils grep gnu-sed
  mkdir -p ~/override-command
  ln -sf /opt/homebrew/bin/gfind ~/override-command/find
  ln -sf /opt/homebrew/bin/ggrep ~/override-command/grep
  ln -sf /opt/homebrew/bin/gsed ~/override-command/sed
  ln -sf /opt/homebrew/bin/gxargs ~/override-command/xargs
fi

# ==============================
#  ssh setting
# ==============================
mkdir -p ~/.ssh
