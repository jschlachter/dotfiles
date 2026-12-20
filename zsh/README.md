# zsh

Minimal zsh configuration

## Dependencies

### Ubuntu

```sh
sudo apt install zsh neovim eza bat fd-find fzf ripgrep
# install zoxide and starship separately
curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
curl -sS https://starship.rs/install.sh | sh
# Ubuntu installs bat and fd under different names — symlink them so everything works
ln -s $(which batcat) ~/.local/bin/bat
ln -s $(which fdfind) ~/.local/bin/fd
```

### Fedora

```sh
sudo dnf install zsh neovim eza bat fd-find fzf ripgrep zoxide
# starship isn't in the Fedora repos — install it separately
curl -sS https://starship.rs/install.sh | sh
```

### macOS

```sh
brew install zsh neovim eza bat fd fzf zoxide starship ripgrep
```

## Setup

**Point zsh at the config directory**

Add the following to the system zshenv — `/etc/zsh/zshenv` on Ubuntu, `/etc/zshenv` on Fedora and macOS:

```sh
if [[ -z "$XDG_CONFIG_HOME" ]]
then
    export XDG_CONFIG_HOME="$HOME/.config"
fi

if [[ -d "$XDG_CONFIG_HOME/zsh" ]]
then
    export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
```

On Fedora, the `zsh` package already ships an `/etc/zshenv`, so append to it rather than replacing it:

```sh
sudo tee -a /etc/zshenv > /dev/null << 'EOF'

if [[ -z "$XDG_CONFIG_HOME" ]]
then
    export XDG_CONFIG_HOME="$HOME/.config"
fi

if [[ -d "$XDG_CONFIG_HOME/zsh" ]]
then
    export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
fi
EOF
```

**Set zsh as your default shell**

```sh
chsh -s $(which zsh)
```

**Create required directories**

```sh
mkdir -p ~/.local/state/zsh   # history
mkdir -p ~/.cache/zsh         # completion cache
```
