export PATH="$HOME/.dotfiles/tmux:$PATH"

if command -v eza >/dev/null 2>&1; then
  alias ls='eza'
  alias ll='eza -lh --icons --git'
  alias lla='eza -lah --icons --git'
  alias tree='eza --tree --icons=auto'
  compdef eza=ls
else
  alias ll='ls -lh'
  alias lla='ls -lah'
fi

if command -v bat >/dev/null 2>&1; then
  alias cat='bat'
elif command -v batcat >/dev/null 2>&1; then
  alias cat='batcat'
fi

alias precum='pre-commit run -a'
alias grep='rg --color=auto'
alias diff='diff --color=auto'
alias -- -='cd -'
alias vim='nvim'
alias activate="source .venv/bin/activate"
alias time="/usr/bin/time -f $'\n\033[1;34mreal\033[0m %E\n\033[1;32muser\033[0m %U\n\033[1;31msys \033[0m %S'"

krate() {
  if (( $# != 2 )); then
    print -u2 "usage: krate <delay-ms> <rate-hz>"
    return 1
  fi
  if [[ $1 != <-> || $2 != <-> ]]; then
    print -u2 "krate: delay and rate must be integers"
    return 1
  fi
  hyprctl eval "hl.config({ input = { repeat_delay = $1, repeat_rate = $2 } })"
}
