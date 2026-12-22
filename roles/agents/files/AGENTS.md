# Global agent instructions

- Git: never add Co-authored-by lines for non-human authors.
- Git: keep commits scoped to logical change hunks; do not mix unrelated changes.
- Git: inspect the repository history and follow its existing commit message style.
- Dotfiles: ~/.dotfiles (an Ansible repo, one role per tool) is the source of truth for configs. When changing any config, package list, or install (pi, shell, editor, desktop, etc.), make the change in the matching role in ~/.dotfiles too, then apply it live, and commit it there.
- Plan mode: always write to PLAN.scratch.md when prompted with "plan mode" instead of rendering in the UI.
- Task mode: always write to TASKS.scratch.md when prompted with delegating tasks.
