#!/usr/bin/env bash
# Isolated startup checks; no plugin downloads or real history writes.
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/.." && pwd)
zsh=$(command -v zsh)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
export HOME="$tmp/home" ZDOTDIR="$tmp/home/.config/zsh" XDG_CONFIG_HOME="$tmp/home/.config"
export XDG_CACHE_HOME="$tmp/cache" XDG_STATE_HOME="$tmp/state" XDG_RUNTIME_DIR="$tmp/run"
export DOTFILES_TEST_REPO="$repo" DOTFILES_TEST_ROOT="$tmp"
mkdir -p "$ZDOTDIR" "$XDG_RUNTIME_DIR" "$tmp/first bin" "$tmp/second bin" "$tmp/tail"

for dir in first second; do
  printf '#!/bin/sh\nprintf "%%s\\n" "init_result=%s"\nprintf "%%s\\n" "%s" >> "$DOTFILES_TEST_ROOT/init.log"\n' \
    "$dir" "$dir" >"$tmp/$dir bin/dotfiles-test-init"
  touch -t 200001010000 "$tmp/$dir bin/dotfiles-test-init"
done
printf '#!/bin/sh\nexit 0\n' >"$tmp/tail/dotfiles-test-sentinel"
for tool in zoxide fzf; do
  cp "$tmp/tail/dotfiles-test-sentinel" "$tmp/first bin/$tool"
done
chmod +x "$tmp/first bin/"* "$tmp/second bin/"* "$tmp/tail/"*
export PATH="$tmp/first bin:$PATH:$tmp/tail" SHELL=/bin/sh

"$zsh" -fi /dev/stdin <<'ZSH'
  set -e
  source "$DOTFILES_TEST_REPO/roles/zsh/files/.zshrc"
  [[ $SHELL == */zsh && -x $SHELL ]]
  builtin hash -r
  _cached_init test dotfiles-test-init a "b c"
  [[ $(builtin hash -L) != *dotfiles-test-sentinel* ]] || { print -u2 "init scanned all of PATH"; exit 1; }
  source "$REPLY"
  [[ $init_result == first ]]
  _cached_init test dotfiles-test-init a "b c"
  [[ $(<"$DOTFILES_TEST_ROOT/init.log") == first ]]
  _cached_init test dotfiles-test-init "a b" c
  [[ $(<"$DOTFILES_TEST_ROOT/init.log") == $'first\nfirst' ]]
  export PATH="$DOTFILES_TEST_ROOT/second bin:$PATH"
  _cached_init test dotfiles-test-init "a b" c
  [[ $(<"$DOTFILES_TEST_ROOT/init.log") == $'first\nfirst\nsecond' ]]
  source "$REPLY"
  [[ $init_result == second ]]
ZSH

# Simulate the generated hooks from older and newer Atuin releases.
cat >"$tmp/first bin/atuin" <<'EOF'
#!/bin/sh
[ "$1" = init ] || exit 1
case "$DOTFILES_TEST_ATUIN" in
  legacy) flag='' ;;
  modern|proxy|blocked) flag=' --hook' ;;
  *) exit 1 ;;
esac
printf '%s\n' \
  'zle -N atuin-search-viins' 'zle -N atuin-search-vicmd' \
  '_atuin_preexec() { atuin history start'"$flag"' -- "$1"; }' \
  '_atuin_precmd() { atuin history end'"$flag"' --exit $? -- "$ATUIN_HISTORY_ID"; }' \
  'autoload -Uz add-zsh-hook'
[ "$DOTFILES_TEST_ATUIN" != proxy ] || printf '%s\n' '__atuin_pty_proxy_owns_tty=1'
EOF
chmod +x "$tmp/first bin/atuin"
for mode in legacy modern proxy blocked; do
  DOTFILES_TEST_ATUIN=$mode "$zsh" -fi /dev/stdin <<'ZSH'
    set -e
    unset __atuin_pty_proxy_owns_tty
    if [[ $DOTFILES_TEST_ATUIN == blocked ]]; then
      export XDG_RUNTIME_DIR="$DOTFILES_TEST_ROOT/tail/dotfiles-test-sentinel"
    fi
    source "$DOTFILES_TEST_REPO/roles/atuin/files/enable.zsh"
    [[ $(bindkey -M viins "^R") == *atuin-search-viins ]]
    if [[ $DOTFILES_TEST_ATUIN == modern ]]; then
      (( $+functions[_dotfiles_atuin_end] ))
    else
      (( ! $+functions[_dotfiles_atuin_end] ))
    fi
ZSH
done
printf '%s\n' 'zsh startup checks passed'
