# Source from an interactive zsh prompt to enable Atuin for this session.
[[ -o interactive ]] || return 0

() {
  if ! command -v atuin >/dev/null 2>&1; then
    print -u2 'Atuin not found on PATH. Run dotfiles -t atuin first.'
    return 1
  fi

  if (( ! ${+widgets[atuin-search-viins]} || ! ${+widgets[atuin-search-vicmd]} )); then
    # Atuin prepends its own strategy. Keep that change local to this function.
    local -a ZSH_AUTOSUGGEST_STRATEGY=("${ZSH_AUTOSUGGEST_STRATEGY[@]}")
    local -a atuin_args=(init zsh --disable-ctrl-r --disable-up-arrow)
    # The init forks `atuin uuid` for a session id, ~5 ms before the first
    # prompt. Build the same UUIDv7 (hex, no dashes) here instead: 48-bit ms
    # timestamp, version 7, variant 10xx, then random bits and the pid.
    if [[ -z ${ATUIN_SESSION-} || ${ATUIN_SHLVL-} != $SHLVL ]]; then
      zmodload zsh/datetime
      local -i ms=$(( epochtime[1] * 1000 + epochtime[2] / 1000000 ))
      printf -v ATUIN_SESSION '%012x7%03x%x%03x%06x%06x' $ms \
        $(( RANDOM & 0xfff )) $(( 8 | (RANDOM & 3) )) $(( RANDOM & 0xfff )) \
        $(( $$ & 0xffffff )) $(( (RANDOM << 9 ^ RANDOM) & 0xffffff ))
      export ATUIN_SESSION ATUIN_SHLVL=$SHLVL
    fi
    # Reuse the dotfiles .zshrc cache when present; plain eval otherwise.
    if (( ${+functions[_cached_init]} )); then
      _cached_init atuin atuin "${atuin_args[@]}" || return 1
      source "$REPLY" || return 1
    else
      local atuin_init
      atuin_init=$(atuin "${atuin_args[@]}") || return 1
      eval "$atuin_init" || return 1
    fi
  fi

  # Atuin's preexec hook waits for `atuin history start` (~15 ms of client
  # startup) before every command runs. Record history in the background
  # instead: preexec forks `history start`, which drops the id in a file, and
  # precmd forks a job that picks the id up and runs `history end`. Neither
  # hook waits on atuin. Keep the stock hooks for output capture, versions
  # whose generated hooks don't use --hook, and unavailable runtime dirs.
  local atuin_runtime=${XDG_RUNTIME_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}}/dotfiles-atuin
  if [[ ${__atuin_pty_proxy_owns_tty-} != 1 &&
        ${functions[_atuin_preexec]-} == *'history start '*--hook* &&
        ${functions[_atuin_precmd]-} == *'history end '*--hook* ]] &&
     { [[ -d $atuin_runtime ]] || mkdir -p -m 700 -- "$atuin_runtime" 2>/dev/null; } &&
     [[ -w $atuin_runtime && -x $atuin_runtime ]]; then
    typeset -g _dotfiles_atuin_dir=$atuin_runtime
    typeset -g _dotfiles_atuin_pending= _dotfiles_atuin_t0=
    typeset -gi _dotfiles_atuin_seq=0

    _atuin_preexec() {
      local f=$_dotfiles_atuin_dir/$$.$(( ++_dotfiles_atuin_seq ))
      _dotfiles_atuin_pending=$f
      _dotfiles_atuin_t0=$EPOCHREALTIME
      {
        local id
        id=$(ATUIN_SHELL=zsh atuin history start --hook -- "$1" 2>/dev/null) || return
        zmodload -F zsh/files b:zf_mv
        print -r -- "$id" >| "$f.tmp" && zf_mv -f "$f.tmp" "$f.id"
      } >/dev/null 2>&1 &!
    }

    _atuin_precmd() { _dotfiles_atuin_end $?; }

    _dotfiles_atuin_end() {
      local exit=$1 f=$_dotfiles_atuin_pending duration
      [[ -n $f ]] || return 0
      _dotfiles_atuin_pending=
      printf -v duration %.0f $(( (EPOCHREALTIME - _dotfiles_atuin_t0) * 1e9 ))
      (( duration < 0 )) && duration=0
      {
        zmodload zsh/zselect
        zmodload -F zsh/files b:zf_rm
        local i=0 id
        # history start may still be running for very short commands.
        while [[ ! -e $f.id ]] && (( i++ < 500 )); do zselect -t 1; done
        [[ -r $f.id ]] || return
        id=$(<"$f.id")
        zf_rm -f "$f.id"
        [[ -n $id ]] && atuin history end --hook --exit $exit --duration=$duration -- "$id"
      } >/dev/null 2>&1 &!
    }
    # `exit` runs preexec but never reaches precmd; finish its entry too.
    # Subshells like `(exit 1)` run zshexit as well, so skip those.
    _dotfiles_atuin_zshexit() {
      local exit=$?
      (( ZSH_SUBSHELL )) || _dotfiles_atuin_end $exit
    }
    add-zsh-hook zshexit _dotfiles_atuin_zshexit
  fi

  _dotfiles_atuin_bindkeys() {
    bindkey -M emacs '^R' atuin-search
    bindkey -M viins '^R' atuin-search-viins
    bindkey -M vicmd '^R' atuin-search-vicmd
    bindkey -M viins '^X^A' atuin-search-viins
    bindkey -M vicmd '^X^A' atuin-search-vicmd
  }

  # Apply again after zsh-vi-mode sets its own history bindings.
  if (( ${+functions[zvm_init]} && ! ${zvm_after_init_commands[(I)_dotfiles_atuin_bindkeys]:-0} )); then
    zvm_after_init_commands+=(_dotfiles_atuin_bindkeys)
  fi
  _dotfiles_atuin_bindkeys
}
