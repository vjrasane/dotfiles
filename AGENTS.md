- This repo manages dotfiles using home manager. do not modify existing config files directly

## Applying configuration — NEVER do this yourself
- NEVER run `home-manager switch` or any alias/wrapper of it (e.g. `just switch`, `hms`, `switch`). The user applies all configuration changes manually.
- Each host has its own flake target (`.#<username>@<host>`, see `hosts/*/meta.nix`). Applying the wrong target silently drops another host's role-specific config. Only the user, on the machine itself, knows and selects the correct target.
- After editing nix files, stop at the edit. Tell the user to switch; do not build, activate, or switch.

## Preferences
- Keep changes minimal and focused
- Refrain from adding unnecessary comments. Write self documenting code. Only explain patterns that deviate from best practices.
- Prefer editing existing files over creating new ones
- Follow existing code patterns and conventions

## Development Environment

This project uses **devenv** to manage development tools and dependencies. The environment activates automatically via direnv when you enter the project directory.

- Install CLI tools and system-level dependencies via `devenv.nix` (under `packages`)
- Do NOT use devenv for language-specific libraries — use the project's native package manager instead (npm, uv, pip, cargo, go modules, etc.)
- To add a new tool: edit `devenv.nix`, then let direnv reload or run `devenv shell`

## System-level config

- keyd (homerow mods) is a system daemon bootstrapped with `just setup-keyd`; its config is managed in `modules/keyd.nix` and symlinked to `/etc/keyd/default.conf`. After changing it: `home-manager switch`, then `sudo keyd.rvaiya reload` (`keyd.rvaiya`, not `keyd`, is the binary name on Debian/Ubuntu).

## Version Control

This project uses **jj (Jujutsu)** for version control with git colocated mode. NEVER use git commands unless absolutely necessary (e.g., a tool has no jj support, or jj lacks the needed functionality). If you must use git, explain why.

jj quick reference:
- `jj new` — start new work on top of current change
- `jj describe -m "message"` — describe the current change
- `jj commit -m "message"` — snapshot working copy and start a new change
- `jj log` — view change history
- `jj diff` — view uncommitted changes
- `jj bookmark create <name>` — create a bookmark (branch equivalent)
- `jj git fetch` — fetch from remote
- `jj git push` — push to remote

Do NOT use `git add`, `git commit`, `git push`, `git pull`, `git checkout`, `git switch`, `git branch`, or any other git porcelain command.

## Agent Configuration

Agents and skills are defined in `claude/agents/` and `claude/skills/` in this repo. Home Manager symlinks them to `~/.claude/agents/` and `~/.claude/skills/` via `modules/agents.nix`. Edit the source files here, not the symlinked copies.

Global MCP servers (context7, sequential-thinking) are configured in `modules/agents.nix` via `programs.mcp.servers` and wired into Claude Code with `programs.claude-code.enableMcpIntegration`. Project-specific MCPs should be added per-project using `/add-mcp`.

## MCP Usage
- **context7**: Use for library/API documentation, code generation, setup or configuration steps without me having to explicitly ask
- **sequential-thinking**: Use for complex architectural decisions, multi-step problem solving, or system design tasks
