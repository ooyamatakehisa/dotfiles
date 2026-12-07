# How to set up
`cd ~`
`./Code/dotfiles/setup_mac.sh`

For Indeed machines (also links `.zshrc.indeed` and sets up `~/override-command`):
`INDEED_MACHINE=1 ./Code/dotfiles/setup_mac.sh`


# Local & Sensitive Settings (`~/.zshrc.local`)
This repository is **public**. Do **not** commit secrets, credentials, private endpoints, or machine-specific keys here.

Instead, put sensitive or machine-local settings (API keys, credential file paths, private DB port-forwarding functions, etc.) in `~/.zshrc.local`, which is automatically sourced by `.zshrc` if present and is not tracked by Git.

A placeholder template is provided at [`.zshrc.local.example`](./.zshrc.local.example):
```sh
cp ~/Code/dotfiles/.zshrc.local.example ~/.zshrc.local
chmod 600 ~/.zshrc.local
```

# Indeed Machine Only Settings
- **`.zshrc.indeed`**: Indeed-specific shell setup (e.g. `INDEED_ENV_DIR`, `indeedrc`, AWS CLI completion). Automatically sourced by `.zshrc` when `~/.zshrc.indeed` exists. Link only on Indeed machines (`ln -sf ~/Code/dotfiles/.zshrc.indeed ~/.zshrc.indeed`).
- **`~/override-command/`**: GNU `find`/`grep`/`sed`/`xargs` symlinks created by `setup_mac.sh` only when `INDEED_MACHINE=1` is set.


# What setup.sh does
- change default shell to `zsh`
- install apps listed below
- create symbolic link to dotfiles in this directory like `.zshrc`
- configure git user name, email, and default editor
- create `~/.ssh` directory and copy config file into it


# GUI apps to be installed.
- alfred
- chrome
- docker
- google-japanese-ime (google日本語入力)
- notion
- slack
- spotify
- vscode
- wezterm
- zoom


# CUI apps to be installed.
- brew
- exa
- fzf
- gh (github command line tool)
- gotop
- powerline fonts
- starship
- tmux
- tldr
- zprezto


# 自分でぽちぽちするインストール・設定等
- LINEのインストール
- タップでクリック
- タッチパッドスピードあげる
- dock小さく
- spotlightのショートカットをctrl + spaceにかえる
- terminalでpreference -> keyboardからoptionをmetakeyに指定
- キーバインド変更 環境設定 -> 入力ソース -> capslock等
- https://www.youtube.com/watch?v=rdhPFD2iGIk
- https://www.youtube.com/watch?v=9YRXpWQHJuc
