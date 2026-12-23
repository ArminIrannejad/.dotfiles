#!/bin/bash
# Post-run assertions. Exits non-zero if anything expected is missing.
fail=0
ok()   { printf '  OK    %s\n' "$1"; }
bad()  { printf '  FAIL  %s\n' "$1"; fail=1; }

check_cmd() {
  local label="$1" bin="$2"
  if p=$(PATH="$HOME/.cargo/bin:$HOME/.local/bin:$HOME/go/bin:/usr/local/go/bin:$PATH" command -v "$bin" 2>/dev/null); then
    ok "$label -> $p"
  else
    bad "$label ($bin not found)"
  fi
}

export PATH="$HOME/.cargo/bin:$HOME/.local/bin:$HOME/go/bin:/usr/local/go/bin:$PATH"

echo "== binaries =="
for b in bat btop cmake curl duckdb eza fastfetch fd fzf gh git go hyperfine java jq \
         lua mise nvim node npm pi python3 rg starship tmux tree unzip wget zoxide zsh uv terraform podman tailscale; do
  check_cmd "$b" "$b"
done
check_cmd "rustup" rustup
check_cmd "cargo"  cargo
check_cmd "rustc"  rustc

echo "== mise setup =="
mise_config="$HOME/.config/mise/conf.d/dotfiles.toml"
if [ -L "$mise_config" ]; then ok "mise settings linked"; else bad "mise settings not linked"; fi
if mise settings get idiomatic_version_file_enable_tools | grep -qw node; then
  ok "mise reads existing Node version files"
else
  bad "mise is not configured to read Node version files"
fi
if zsh -ic '(( $+functions[mise] ))'; then ok "mise activated in zsh"; else bad "mise not activated in zsh"; fi

echo "== pi setup =="
if node -e 'const [M,m,p]=process.versions.node.split(".").map(Number); process.exit(M>22||(M===22&&(m>19||(m===19&&p>=0)))?0:1)'; then
  ok "node satisfies Pi requirement: $(node --version)"
else
  bad "node is too old for Pi: $(node --version)"
fi
for f in AGENTS.md APPEND_SYSTEM.md; do
  if [ -L "$HOME/.pi/agent/$f" ]; then ok "$f linked"; else bad "$f is not linked"; fi
done
pi_packages=$(pi list 2>/dev/null)
for package in pi-claude-bridge @specode/pi-subscription-usage; do
  if grep -Fq "npm:$package" <<< "$pi_packages"; then
    ok "$package configured"
  else
    bad "$package missing"
  fi
done

echo "== duckdb autocomplete =="
# the CLI's Tab completion is the statically linked autocomplete extension
if [ "$(duckdb -noheader -list -c "SELECT count(*) > 0 FROM sql_auto_complete('SEL')" 2>/dev/null)" = true ]; then
  ok "duckdb autocomplete extension works"
else
  bad "duckdb autocomplete extension missing"
fi

echo "== rust toolchain =="
export PATH="$HOME/.cargo/bin:$PATH"
if [ -x "$HOME/.cargo/bin/rustup" ]; then
  ok "rustup: $(rustup --version 2>&1 | head -1)"
  ok "rustc:  $(rustc --version 2>&1)"
  ok "which cargo: $(command -v cargo)"
  for c in clippy rust-analyzer rustfmt; do
    if rustup component list --installed 2>/dev/null | grep -q "^$c"; then ok "component $c"; else bad "component $c"; fi
  done
  case "$(command -v cargo)" in
    "$HOME/.cargo/bin/cargo") ok "cargo resolves to rustup, not the distro package" ;;
    *) bad "cargo resolves to $(command -v cargo)" ;;
  esac
else
  bad "rustup not installed"
fi

echo "== distro rust removed =="
if   command -v pacman >/dev/null 2>&1; then pacman -Q rust  >/dev/null 2>&1 && bad "distro rust still installed"  || ok "no distro rust"
elif command -v rpm    >/dev/null 2>&1; then rpm -q rust     >/dev/null 2>&1 && bad "distro rust still installed"  || ok "no distro rust"
elif command -v dpkg   >/dev/null 2>&1; then dpkg -s rustc   >/dev/null 2>&1 && bad "distro rustc still installed" || ok "no distro rustc"
fi

echo "== Java toolchain =="
java_version=$(java -version 2>&1 | awk -F'"' 'NR == 1 { print $2 }')
if [ -r /etc/os-release ]; then
  . /etc/os-release
fi
if [ "${ID:-}" = fedora ]; then
  case "$java_version" in
    21.*) ok "Fedora Java is $java_version" ;;
    *)    bad "Fedora Java is $java_version, expected 21.x" ;;
  esac
  rpm -qa 'java-25-openjdk*' | grep -q . && bad "OpenJDK 25 packages remain" || ok "no OpenJDK 25 packages"
  [ ! -e /usr/lib/jvm/java-25-openjdk ] && ok "no stale OpenJDK 25 directory" || bad "stale OpenJDK 25 directory remains"
  java_home=$(env JAVA_HOME=/usr/lib/jvm/java-25-openjdk zsh -f -c 'source "$HOME/.zshenv"; print -r -- "$JAVA_HOME"')
  [ "$java_home" = /usr/lib/jvm/java-21-temurin-jdk ] && ok "zsh replaces inherited stale JAVA_HOME" || bad "zsh selected JAVA_HOME=$java_home"
else
  ok "Java is $java_version"
fi

echo "== login shell =="
shell=$(getent passwd "$(id -un)" | cut -d: -f7)
case "$shell" in
  */zsh) ok "login shell is $shell" ;;
  *)     bad "login shell is $shell" ;;
esac
grep -q zsh /etc/shells 2>/dev/null && ok "zsh listed in /etc/shells" || bad "zsh missing from /etc/shells"

echo "== dotfile links =="
for f in .zshrc .zshenv; do
  if [ -L "$HOME/$f" ]; then ok "$f -> $(readlink "$HOME/$f")"; else bad "$f is not a symlink (stale file survived)"; fi
done
[ -d "$HOME/.config/zsh/plugins/fzf-tab" ] && ok "zsh plugins cloned" || bad "zsh plugins missing"

echo "== Neovim Org workspace =="
org_dir=${ORG_DIR:-$HOME/org}
case "$org_dir" in
  '~/'*) org_dir="$HOME/${org_dir:2}" ;;
esac
[ -f "$org_dir/refile.org" ] && ok "Org inbox -> $org_dir/refile.org" || bad "Org inbox missing at $org_dir/refile.org"

echo "== upstream tarballs beat distro packages =="
# /usr/sbin and /usr/bin are the same directory on merged-usr distros, so
# resolve the link before judging where go came from.
case "$(readlink -f "$(command -v go 2>/dev/null)" 2>/dev/null)" in
  /usr/local/go/bin/go) ok "go from upstream tarball: $(go version)" ;;
  *) bad "go resolves to $(command -v go)" ;;
esac
nvim --version 2>/dev/null | head -1 | grep -q NVIM && ok "nvim: $(nvim --version | head -1)" || bad "nvim not runnable"

echo "== AUR helper =="
if command -v pacman >/dev/null 2>&1; then
  if paru --version >/dev/null 2>&1; then
    ok "paru: $(paru --version 2>&1 | head -1)"
  else
    bad "paru not usable: $(paru --version 2>&1 | head -1)"
  fi
else
  ok "not Arch, AUR helper not applicable"
fi

echo
[ $fail -eq 0 ] && echo "VERIFY: PASS" || echo "VERIFY: FAIL"
exit $fail
