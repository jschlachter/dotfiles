# ==============================================
# Setup Brew
# ==============================================
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

#=============================================================
# Add .NET Core SDK tools
# ============================================================
if [[ -d /usr/local/share/dotnet ]]; then
  export DOTNET_ROOT=/usr/local/share/dotnet
  export PATH="$DOTNET_ROOT:$HOME/.dotnet/tools:$PATH"
fi


#=============================================================
# User binaries
# ============================================================
# .zshenv adds this too, but path_helper in /etc/zprofile moves it to the end
typeset -U path  # keep PATH entries unique
path=("$HOME/.local/bin" $path)
