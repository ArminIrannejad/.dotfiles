#!/bin/bash
set -e

if command -v tailscale >/dev/null 2>&1; then
  __task "Disconnecting Tailscale"
  _cmd "sudo tailscale down || true"
  _task_done
fi

if command -v systemctl >/dev/null 2>&1; then
  if systemctl --user is-enabled omarchy-tailscale-receive.service >/dev/null 2>&1; then
    __task "Disabling Taildrop receiver"
    _cmd "systemctl --user disable --now omarchy-tailscale-receive.service"
    _task_done
  fi
  if systemctl is-enabled tailscaled.service >/dev/null 2>&1; then
    __task "Disabling tailscaled"
    _cmd "sudo systemctl disable --now tailscaled.service"
    _task_done
  fi
fi

if command -v omarchy-plugin-disable >/dev/null 2>&1; then
  __task "Removing Tailscale from the bar"
  _cmd "omarchy-plugin-disable omarchy.tailscale || true"
  _task_done
fi

if [ -f /etc/os-release ]; then
  . /etc/os-release
  case "$ID" in
    ubuntu|debian)
      if dpkg -s tailscale >/dev/null 2>&1; then
        __task "Removing tailscale via apt"
        _cmd "sudo apt-get remove -y tailscale"
        _task_done
      fi
      if [ -f /etc/apt/sources.list.d/tailscale.list ]; then
        __task "Removing Tailscale apt repository"
        _cmd "sudo rm -f /etc/apt/sources.list.d/tailscale.list /usr/share/keyrings/tailscale-archive-keyring.gpg"
        _task_done
      fi
      ;;
    fedora)
      if rpm -q tailscale >/dev/null 2>&1; then
        __task "Removing tailscale via dnf"
        _cmd "sudo dnf remove -y tailscale"
        _task_done
      fi
      if [ -f /etc/yum.repos.d/tailscale-stable.repo ]; then
        __task "Removing Tailscale dnf repository"
        _cmd "sudo rm -f /etc/yum.repos.d/tailscale-stable.repo"
        _task_done
      fi
      ;;
    arch|archlinux|cachyos)
      if pacman -Q tailscale >/dev/null 2>&1; then
        __task "Removing tailscale via pacman"
        _cmd "sudo pacman -R --noconfirm tailscale"
        _task_done
      fi
      ;;
  esac
fi
