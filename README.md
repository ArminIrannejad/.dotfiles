Dotfiles 

Install:
```bash
sudo bash -c "$(curl -fsSL https://raw.githubusercontent.com/ArminIrannejad/.dotfiles/master/bin/dotfiles)"
```

Install specific roles only:
```bash
# Neovim only 
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ArminIrannejad/.dotfiles/master/bin/dotfiles)" -- -t neovim

# Neovim and tmux
bash -c "$(curl -fsSL https://raw.githubusercontent.com/ArminIrannejad/.dotfiles/master/bin/dotfiles)" -- -t neovim,tmux
```

On WSL, `dotfiles` replaces the packaged Windows Terminal `settings.json` with
[`roles/windows/files/terminal/settings.json`](roles/windows/files/terminal/settings.json).
It uses Stable if installed, otherwise Preview, and backs up the old file before
replacing it. Run `dotfiles -t windows` to apply only the Windows role.

