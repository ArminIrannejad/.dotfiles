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

### Komorebi on Windows

[Try the standalone Komorebi port](roles/windows/files/komorebi/README.md).
It leaves GlazeWM and its config alone.

### Pi

Run `ansible-playbook main.yml -t pi` to set up Pi. In Pi, `/session` shows
session stats; `/usage` shows subscription quota and reset times for the active
provider.

For the `openai` provider, quota lookup also needs `/login openai-codex` with
the same ChatGPT account and workspace. Keep your `openai` model selected.
Claude quota appears after Claude Code sends a usage report via `pi-claude-bridge`.

Common examples:
```bash
dotfiles                    # Pull latest repo changes and run default_roles
dotfiles -t tmux -vvv       # Run one role with Ansible verbosity
dotfiles --check            # Dry run
dotfiles --list-tags        # List available role tags
dotfiles --uninstall emacs  # Run a role uninstall script, if present
dotfiles --delete old_role  # Uninstall, remove from all.yml, and delete the role directory
```

