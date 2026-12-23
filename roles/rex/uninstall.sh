#!/bin/bash
set -e

REX="${HOME}/.local/bin/rex"

if [ -x "$REX" ]; then
  __task "Removing Rex server units"
  _cmd "systemctl --user disable --now rex.service rex.socket || true"
  _cmd "rm -rf ${HOME}/.config/systemd/user/rex.service.d"
  _cmd "$REX server uninstall || true"
  _task_done

  __task "Removing Rex binary"
  _cmd "rm -f $REX ${HOME}/.local/bin/rex-open ${HOME}/.local/bin/rex-net-*"
  _task_done
fi
