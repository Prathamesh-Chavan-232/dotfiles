# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Personal Linux dotfiles repo, primarily for Fedora 43/44 (Ubuntu/Arch supported as manifest data only). Configs are managed via GNU Stow and deployed through an interactive install script.

**Manual-first policy:** the install script is NOT for fresh systems. Fresh installs are done by hand so upstream method drift gets noticed; the script only re-provisions throwaway users/VMs after being validated against that manual install. Only plain distro-repo packages auto-install — repo+key / curl|bash / flatpak / pipx / venv / language-runtime methods are flagged `MANUAL` instead. There is deliberately no `--all` or run-everything path.

## Key Commands

```bash
# Interactive looping menu (no "all" option)
./scripts/install.sh

# Explicit actions (combine freely)
./scripts/install.sh --dotfiles        # Symlink dotfiles only
./scripts/install.sh --plugins         # Install plugin managers (TPM, Zap)
./scripts/install.sh --system-packages # Select + install CLI tools
./scripts/install.sh --dev-tools       # Repo dev packages (runtimes stay manual)
./scripts/install.sh --repos           # RPM Fusion / openh264 / Flathub (Fedora)
./scripts/install.sh --docker          # Docker Engine (explicit opt-in, Fedora)
./scripts/install.sh --apps            # VS Code/Chrome/Brave/Spotify (opt-in only)
./scripts/install.sh --hyprland        # Handoff to upstream JaKoolit rice installer

# Global flags
./scripts/install.sh --dry-run ...         # Print packages/methods/commands; run nothing
./scripts/install.sh --force-runtimes ...  # Echo (never run) upstream runtime commands
./scripts/install.sh --distro fedora ...   # Override distro detection (testing)

# See all flags
./scripts/install.sh --help
```

## Architecture

### Dotfile Packages (Stow-based)

Each top-level directory is a stow package. `scripts/common/link-dotfiles.sh` uses `stow -vt <target> <package>` to symlink them:

| Package | Target |
|---------|--------|
| `zsh` | `$HOME` (contains `.zshrc`) |
| `vim` | `$HOME` |
| `nvim` | `~/.config/nvim` |
| `tmux` | `~/.config/tmux` |
| `wezterm` | `~/.config/wezterm` |
| `starship` | `~/.config` (holds `starship.toml`) |
| `github-ssh` | SSH config for GitHub |

WezTerm only runs on **Windows** (WSL host). Windows WezTerm reads `wezterm/wezterm.lua` straight from the repo through the Windows user env var `WEZTERM_CONFIG_FILE=\\wsl.localhost\Ubuntu\home\prath\coding\dotfiles\wezterm\wezterm.lua`; there is no Windows-side copy. Windows-only settings sit behind `is_windows`.

`windows/autohotkey/window-keys.ahk` (AutoHotkey v2, run on Windows from the same `\\wsl.localhost` path) adds Win+M = minimize active window and Win+Alt+S = swap with the next window. No tiling WM (komorebi/GlazeWM) is used on Windows.

### Neovim Config (`nvim/`)

Hand-rolled config on **`vim.pack`** (Neovim's built-in package manager) — requires **Neovim 0.12+**; `init.lua` bails with an error on older versions. No LazyVim, no lazy.nvim.

- `init.lua` — sets leader, loads `config.options` → `config.keymaps` → `config.autocmds` → `config.pack`, then applies the persisted colorscheme
- `lua/config/pack.lua` — file-based loader: every `lua/plugins/*.lua` returns one lazy.nvim-*style* spec or a list (`"owner/repo"`, `dependencies`, `name`, `version`, `priority`, `build`, `config`). It does ONE `vim.pack.add()` of all sources (deps deduped), runs `build` on the `PackChanged` event, then calls `config()` in descending `priority` (default 50). There is **no lazy-loading** (`event`/`ft`/`keys`/`opts` are ignored — put setup in `config`) and no luarocks support.
- `lua/config/theme.lua`, `themes.lua` — persisted colorscheme selection (used with themery)
- `lua/plugins/` — flat, one file per plugin (or small group). Lockfile is `~/.config/nvim/nvim-pack-lock.json` (not in the repo).
- `~/.config/nvim` is stowed **per file** (it's a real dir because the lockfile lives there), so a NEW top-level file (e.g. `.stylua.toml`) needs a restow: `./scripts/install.sh --dotfiles`. Buffers opened through those links have the link path — resolve with `vim.uv.fs_realpath` before passing it to git.
- `lua/config/tabs.lua` — tab-page keymaps (`<leader><tab>`) + reopen-closed-tab with layout rebuild; set up from `init.lua`. `lua/config/runner.lua` — the F5–F8 / `<leader>r` code runner.
- Messages/cmdline use Neovim 0.12's experimental **ui2** (enabled, pcall'd, in `options.lua`; `cmdheight=0` only when it starts). Notifications are snacks.notifier.
- Neogit's `setup()` is deferred to first use (~650 ms of startup): `plugins/neogit.lua` wraps `open`/`action` and redefines `:NeogitCommit`.
- Treesitter runs on the `main` branch (master is broken on 0.12); highlighting/indent are enabled in its own `FileType` autocmd, see `plugins/treesitter.lua`.
- Databases: `dadbod.lua` = vim-dadbod + dadbod-ui (`<leader>D*`) + dadbod-completion (a blink `per_filetype` source for sql in `blink.lua`). dadbod shells out to the CLI clients (`PSQL`, `SQLITE`, `MARIADB_CLIENT` in `manifest.sh`); saved connections live in `stdpath("data")/db_ui`, never in the repo.
- Notebooks: `jupytext.lua` opens `.ipynb` as markdown (needs the `jupytext` CLI, `pipx install jupytext`); `molten.lua` runs cells against a Jupyter kernel with image output via `image.nvim` (kitty graphics protocol). Molten is a Python remote plugin — `vim.g.python3_host_prog` points at `~/.local/share/nvim/molten-venv` (set in `options.lua`), which must exist (with `pynvim jupyter_client nbformat`) before `:UpdateRemotePlugins`. Both are MANUAL entries in `manifest.sh` (`JUPYTEXT`, `MOLTEN_VENV`); `<leader>jc` finds the cell via `cell_range()` in `molten.lua`.

### Install Scripts (`scripts/`)

- `scripts/install.sh` — unified entry: distro detection (`/etc/os-release`), policy banner, `action_*` dispatch shared by the arg loop and the no-args looping menu
- `scripts/lib/` — the shared, data-driven core:
  - `manifest.sh` — logical tool → per-package-manager name (`PKG_<ID>`) + install method (`M_<ID>`); adding a tool = one `PKG_` line (+ method) + one `SELECTABLE` line. Method names are free-form: anything but `repo` is just printed as MANUAL, so pick a descriptive one (`script`, `pipx`, `venv`, ...) and document it in the file header
  - `pm.sh` — `install_pkg`/`install_group` with the method gate (only `repo` items auto-install; everything else prints `MANUAL`), `--dry-run` support, end-of-run summary
  - `select.sh` — confirm-driven selection UI over `SELECTABLE`
  - `menu.sh` — interactive looping menu
  - `ui.sh` — all output styling: palette, Nerd-Font glyphs with ASCII fallback, `NO_COLOR`/non-TTY auto-disable, ANSI-stripped logging, banner, boxes
- `scripts/fedora/` — the only wired backend (dnf5 syntax, Fedora 41+): `repos.sh`, `packages.sh` (bspwm stack), `dev-env.sh`, `docker.sh`, `apps.sh`
- `scripts/common/` — cross-distro: dotfile linking, plugin managers, GNOME settings, GitHub SSH keys, Hyprland upstream handoff
- `scripts/utils/` — `loggers.sh` (back-compat shim over `lib/ui.sh`), `confirm.sh` (y/n prompts), `system-link.sh` (stow wrapper)
- `scripts/ubuntu/` — legacy Ubuntu functions, kept as reference but NOT sourced by `install.sh`
- `scripts/install-*.old.sh` — legacy flat scripts, kept until the new Fedora path is validated on a real machine

The install script uses a `confirm()` function before each step; language runtimes (pyenv, nvm, SDKMAN, rustup) are never installed by the script — `--force-runtimes` only echoes the upstream commands.
