# zmodload zsh/zprof
# foot launches zsh via /bin/sh and exports SHELL=/bin/sh; fix it so nvim
# :terminal (tarminal) and other $SHELL users get zsh + starship.
# $commands[...] can populate the entire command hash, including Windows PATH
# directories under WSL. Look up only the binary we need.
if _zsh_bin=$(builtin whence -p -- zsh); then
  export SHELL=${_zsh_bin:a}
fi
unset _zsh_bin
export PATH="$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH"
HISTFILE="$XDG_STATE_HOME/zsh/history"
HISTSIZE=100000
SAVEHIST=100000

setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY

setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_FIND_NO_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_REDUCE_BLANKS
setopt EXTENDED_HISTORY

setopt AUTOCD
setopt NOBEEP
setopt NUMERIC_GLOB_SORT

# Byte-compile a sourced file; `source` picks up file.zwc when it is newer.
_zcompile_if_stale() {
  if [[ -s $1 && ( ! -s $1.zwc || $1 -nt $1.zwc ) ]]; then
    zcompile -R -- "$1"
  fi
}

_zsh_cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
[[ -d $_zsh_cache_dir ]] || mkdir -p "$_zsh_cache_dir"

# Cache a tool's generated init script instead of running the tool on every
# start. Invalidate when the resolved binary, its mtime, or the args change.
# Sets REPLY to the script path; the caller sources it at its own scope.
# Usage: _cached_init <name> <command> [args...] && source "$REPLY"
_cached_init() {
  local cache="$_zsh_cache_dir/init-$1.zsh" bin key stamp out
  bin=$(builtin whence -p -- "$2") || return 1
  bin=${bin:a}
  shift 2
  key="# ${(q)bin} ${(j: :)${(q)@}}"
  [[ -s $cache && $cache -nt $bin ]] && IFS= read -r stamp < "$cache"
  if [[ $stamp != "$key" ]]; then
    out="$("$bin" "$@")" || return 1
    print -r -- "$key"$'\n'"$out" >| "$cache" || return 1
  fi
  _zcompile_if_stale "$cache"
  REPLY=$cache
}

_cached_init zoxide zoxide init zsh && source "$REPLY"

autoload -Uz compinit

zcompdump="$_zsh_cache_dir/zcompdump"

if [[ -z "$_COMPINIT_DONE" ]]; then # to avoid multiple calls, 186ms -> 54ms
  typeset -g _COMPINIT_DONE=1

  if [[ -f "$zcompdump" ]]; then
    compinit -C -d "$zcompdump"
  else
    compinit -d "$zcompdump"
  fi
  _zcompile_if_stale "$zcompdump"
fi

zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

_cached_init fzf fzf --zsh && source "$REPLY"

for zsh_config in fzf aliases bindings plugins prompt; do
  [[ -f "$ZDOTDIR/${zsh_config}.zsh" ]] || continue
  _zcompile_if_stale "$ZDOTDIR/${zsh_config}.zsh"
  source "$ZDOTDIR/${zsh_config}.zsh"
done

[ -f "$HOME/.ghcup/env" ] && . "$HOME/.ghcup/env"
export PATH="$HOME/.cargo/bin:$PATH"

# Optional roles can add shell setup here without editing this checkout.
if [[ -r "$ZDOTDIR/local.zsh" ]]; then
  source "$ZDOTDIR/local.zsh"
fi
