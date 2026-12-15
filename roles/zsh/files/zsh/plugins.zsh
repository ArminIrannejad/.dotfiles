ZPLUGINDIR="${ZDOTDIR:-$HOME/.config/zsh}/plugins"
_zplugin_load() {

  local plugin_path="${ZPLUGINDIR}/${2}"
  if [[ ! -d "$plugin_path" ]]; then
    mkdir -p "$ZPLUGINDIR"
    echo "Installing ${2}..."
    command -v git >/dev/null 2>&1 || return 1
    git clone --depth=1 "https://github.com/${1}/${2}" "$plugin_path" \
      || { echo "ERROR: failed to install ${2}" >&2; return 1; }
  fi
  # Compile what gets sourced; zsh-vi-mode alone is ~8k lines to parse.
  local f
  for f in "$plugin_path"/{*.zsh,fast-highlight,fast-string-highlight}(N.); do
    _zcompile_if_stale "$f"
  done
  [[ -f "${plugin_path}/${2}.plugin.zsh" ]] && source "${plugin_path}/${2}.plugin.zsh"
}

zplugin-update() {
  local dir
  for dir in "${ZPLUGINDIR}"/*/; do
    echo "Updating ${dir:t}..."
    git -C "$dir" pull --ff-only
  done
}


# Bind autosuggest widgets once instead of re-wrapping them on every prompt
# (~24 ms per Enter on this laptop).
ZSH_AUTOSUGGEST_MANUAL_REBIND=1

# Line-editing extras load right after the first prompt is drawn (~40 ms
# sooner prompt). Run `ZSH_NO_DEFER=1 zsh` to load them eagerly instead.
_zplugin_load_deferred() {
  _zplugin_load zdharma-continuum fast-syntax-highlighting
  _zplugin_load Aloxaf fzf-tab
  _zplugin_load zsh-users zsh-autosuggestions
  _zplugin_load zsh-users zsh-history-substring-search
}

if [[ -z $ZSH_NO_DEFER ]] && _zplugin_load romkatv zsh-defer \
  && (( $+functions[zsh-defer] )); then
  zsh-defer _zplugin_load_deferred
else
  _zplugin_load_deferred
fi

_zplugin_load jeffreytse zsh-vi-mode
