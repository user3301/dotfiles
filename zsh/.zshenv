# General environment variables
export EDITOR="nvim"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$HOME/go/bin:$PATH"
# reorder PATH to make sure Nix's home-manager PATH comes before
# system path, so it uses nix installed package first
export PATH="$HOME/.nix-profile/bin:$PATH"
export CLOUDSDK_PYTHON=/usr/bin/python3

# GPG TTY for commit signing. `tty` writes "not a tty" to stdout when stdin is
# not a terminal, so assign only on success and keep any inherited value.
if __tty=$(tty 2>/dev/null); then
  export GPG_TTY=$__tty
fi
unset __tty

# Load local-specific configuration if it exists
[[ -f "$HOME/dotfiles/zsh/.zshenv.local" ]] && source "$HOME/dotfiles/zsh/.zshenv.local"
