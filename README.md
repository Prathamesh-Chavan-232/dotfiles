# Dotfiles

My Linux setup, mainly for **Fedora 43/44**. Each config is a [GNU Stow](https://www.gnu.org/software/stow/) package, and an interactive install script deploys them.

- [Repository layout](#repository-layout)
- [Installing](#installing)
- [Neovim](#neovim)
- [Shell, terminal and tmux](#shell-terminal-and-tmux)
- [Desktop (GNOME)](#desktop-gnome)
- [Helpful links](#helpful-links)

---

## Repository layout

| Package      | Stowed to           | What                                   |
| ------------ | ------------------- | -------------------------------------- |
| `nvim`       | `~/.config/nvim`    | Neovim 0.12 config on `vim.pack`       |
| `zsh`        | `$HOME`             | `.zshrc`                               |
| `tmux`       | `~/.config/tmux`    | `tmux.conf`                            |
| `wezterm`    | `~/.config/wezterm` | `wezterm.lua`                          |
| `kitty`      | `~/.config/kitty`   | Kitty terminal (not linked by the script yet) |
| `starship`   | `~/.config`         | `starship.toml` prompt                 |
| `vim`        | `$HOME`             | Fallback Vim config                    |
| `github-ssh` | `~/.ssh/config`     | SSH host aliases for GitHub accounts (copied, not stowed) |
| `scripts/`   | n/a                 | Install script and its library         |

[`RICING.md`](RICING.md) is the runbook for building a Fedora dev box and ricing it afterwards.

## Installing

> [!IMPORTANT]
> **Manual first.** The script is not meant for a fresh system. I do fresh installs by hand so I notice when an upstream install method changes. The script only re-provisions throwaway users and VMs. It installs nothing but plain distro-repo packages. Anything else (a repo with a key, `curl | bash`, flatpak, pipx, language runtimes) gets printed as `MANUAL`.

```bash
./scripts/install.sh                     # interactive menu
./scripts/install.sh --dotfiles          # just symlink the configs
./scripts/install.sh --dry-run --system-packages   # show what would happen
./scripts/install.sh --help              # every flag
```

### Prerequisites

- A [Nerd Font](https://www.nerdfonts.com/) for the terminal and Neovim icons. Unzip the font into `~/.local/share/fonts`, then run `fc-cache -v`.
- Back up and remove your old dotfiles first, since Stow won't overwrite real files.

---

## Neovim

<!-- Screenshot: dashboard or editor overview -->
![Neovim overview](docs/screenshots/nvim/overview.png)

A hand-written config with no distro. It runs on **Neovim 0.12's built-in `vim.pack`** and doesn't use LazyVim or lazy.nvim. It's tuned for working alongside AI coding agents: an agent writes the code, and Neovim is where I read it, review it and commit it.

The refactor to `vim.pack` follows Takuya Matsuyama's [Effective Neovim setup for agentic coding (towards 2027)](https://www.devas.life/effective-neovim-setup-for-agentic-coding-towards-2027/). It's built on my earlier config: harpoon, neo-tree, the code runner, DAP, neotest, Jupyter notebooks and the theme picker all carried over.

### Highlights

- **No plugin manager.** About 50 plugins load through a single `vim.pack.add()`. Each file in `lua/plugins/` returns a small lazy.nvim-*style* spec.
- **Built-in ui2** for messages and the cmdline, with `cmdheight=0`. snacks.nvim handles the picker, notifier, indent guides, statuscolumn and lazygit.
- **Review-first git:** codediff side-by-side diffs and history, gitsigns hunks with an inline overlay, Neogit and lazygit.
- **Agent helpers:** copy `path#L12-L20` or a fenced code block tagged with its file, or send the selection straight to Claude Code.
- **Inline Copilot** ghost text, hidden while the completion menu is open.
- **Per-project overrides** through `exrc` (`.nvim.lua`). Neovim asks before it runs a new or changed one (`:trust`).
- **Extras:** a competitive-programming-style code runner, Jupyter notebooks with inline images, a database client, a test runner, a debugger, and a persisted theme switcher.

### Requirements

- **Neovim 0.12+.** `init.lua` stops with an error on older versions.
- `git`, a C compiler and the `tree-sitter` CLI, for the Treesitter `main` branch parsers.
- `ripgrep` and `fd` for the picker, `lazygit` for the git UI, Node.js and npm for the JS/TS servers.
- A Nerd Font and a terminal with the kitty graphics protocol (kitty or WezTerm), for notebook images.
- Optional: `pipx install jupytext`, plus the `molten-venv` for notebooks (see [Notebooks](#notebooks)).
- Optional: `psql`, `sqlite3` or the `mariadb` client for the database UI (see [Databases](#databases)).

Plugins install on first launch, after `vim.pack` asks you to confirm. The lockfile is `~/.config/nvim/nvim-pack-lock.json`, which isn't in this repo. Update with `:lua vim.pack.update()` or `u` on the dashboard.

### Structure

```text
nvim/
├── init.lua                 # version guard → options → keymaps → tabs → autocmds → pack → theme
├── .stylua.toml             # 2-space Lua
└── lua/
    ├── config/
    │   ├── options.lua      # options + ui2 setup
    │   ├── keymaps.lua      # core maps + agent helpers
    │   ├── autocmds.lua
    │   ├── pack.lua         # the vim.pack loader
    │   ├── tabs.lua         # tab pages + reopen closed tab
    │   ├── runner.lua       # F5–F8 code runner
    │   ├── theme.lua        # persisted colorscheme
    │   └── themes.lua       # list of selectable themes
    └── plugins/             # one file per plugin (or small group)
```

`pack.lua` deliberately stays small. It collects every spec and its dependencies (deduplicated), installs them all in one `vim.pack.add()`, runs `build` hooks on `PackChanged`, and then calls each `config()` in descending `priority`. There's **no lazy-loading**: specs have no `event`, `ft`, `keys` or `opts`. The one expensive plugin, Neogit (~650 ms), defers its own `setup()` until first use.

### Look and feel

<!-- Screenshot: bufferline tabs + lualine -->
![Tabline and statusline](docs/screenshots/nvim/look.png)

- **Colorschemes:** solarized-osaka (vivid, the default), Tokyo Night, Catppuccin, Gruvbox and more. Pick one with `<leader>uc` ([themery](https://github.com/zaldih/themery.nvim), with live preview on `<C-j>`/`<C-k>`). The choice and the transparency setting persist between sessions.
- **bufferline** with Chrome-style slanted tabs, accented from the current theme.
- **lualine:** mode, branch, project root, file, macro recording, search count `[3/10]` (needed because `cmdheight=0`), diagnostics and diff counts.
- **mini.icons**, standing in for nvim-web-devicons.
- **dropbar** breadcrumbs (`<leader>;` to pick one), **treesitter-context** for sticky scopes, and **alpha** for the dashboard.
- **snacks** for indent guides, the statuscolumn with fold markers, the notifier, and LSP word references (`]r`/`[r`).
- **colorizer** paints color codes, Tailwind classes included (read from the LSP). **todo-comments** highlights TODOs and **render-markdown** renders Markdown in the buffer.
- The cursorline shows only in the focused window, yanks flash briefly, and diff gaps are filled with `╱`.

<!-- Screenshot: ui2 message popup / pager -->
![ui2 messages](docs/screenshots/nvim/ui2.png)

**Messages:** Neovim 0.12's experimental **ui2** replaces noice and nvim-notify. Short messages pop up in a corner. Errors, shell output and `:messages` go to a pager, which is an ordinary buffer, so you can yank an error from it. Output from a command you typed stays at the bottom. ui2 is loaded inside `pcall`: if a Neovim update breaks it, the classic cmdline comes back.

### Navigating

<!-- Screenshot: snacks picker (files / grep) -->
![Snacks picker](docs/screenshots/nvim/picker.png)

| Key                            | Action                                      |
| ------------------------------ | ------------------------------------------- |
| `<leader><space>` / `<leader>ff` | Find files                                |
| `<leader>fg` / `<leader>fw`    | Live grep / grep word or selection          |
| `<leader>fb` / `<leader>fr`    | Buffers / recent files                      |
| `<leader>fc`                   | Resume last picker                          |
| `<leader>fs` / `<leader>fk` / `<leader>fh` | Symbols / keymaps / help        |
| `<leader>fd` / `<leader>fD`    | Diagnostics (buffer / workspace)            |
| `<leader>fn`                   | Notification history (`<c-y>` copies)       |
| `<leader>ft`                   | TODO comments                               |
| `<leader>e` / `<leader>E`      | neo-tree toggle / reveal current file       |
| `<leader>o`                    | oil.nvim in a float with preview            |
| `<leader>ha` / `<leader>hh` / `<leader>1..` | Harpoon add / menu / jump      |
| `<C-h/j/k/l>`                  | Move between windows and tmux panes         |
| `<S-h>` / `<S-l>`              | Previous / next buffer                      |
| `<leader>bd` / `<leader>bo`    | Delete buffer / close hidden buffers (unsaved ones are kept) |

<!-- Screenshot: oil float with preview -->
![oil float](docs/screenshots/nvim/oil.png)

Renaming or moving a file in **oil** or **neo-tree**, or with `<leader>cR`, asks the language server to update its imports.

**Tab pages** live under `<leader><tab>`: `<tab>` new, `]`/`[` next/previous, `l` last used, `d` close, `o` close the others, `m` move the window to a new tab, `r` rename the tab, and **`u` reopens the last closed tab with its split layout**.

### Search and replace

<!-- Screenshot: grug-far -->
![grug-far](docs/screenshots/nvim/grug-far.png)

- `<leader>sr`: project-wide search and replace with [grug-far](https://github.com/MagicDuck/grug-far.nvim), seeded from the visual selection if there is one. Keys work like an IDE: `<C-j>`/`<C-k>` preview the next or previous match, `<CR>` jumps to it, `<C-n>` applies the next replacement, `\r` replaces all, and `<C-q>` sends the results to quickfix.
- `<leader>sw` replaces the word under the cursor in this file. `inccommand=split` previews every `:s` live.

### Code intelligence

<!-- Screenshot: completion menu + hover / diagnostics -->
![LSP and completion](docs/screenshots/nvim/lsp.png)

- **LSP:** nvim-lspconfig, mason and mason-lspconfig set up vtsls (using the workspace TypeScript), eslint, lua_ls (with lazydev), html, cssls, tailwindcss, jsonls and yamlls (both with SchemaStore), emmet, and basedpyright with ruff for Python. Servers advertise file-rename support, so imports follow renamed files.
- **Completion:** [blink.cmp](https://github.com/saghen/blink.cmp). `<CR>` accepts, `<Tab>`/`<S-Tab>` select items and jump through snippets.
- **Formatting:** [conform](https://github.com/stevearc/conform.nvim) formats on save with stylua, prettierd (falling back to prettier), ruff_format and shfmt. mason-tool-installer installs the formatters. ESLint fix-all runs before saving JS/TS files. Set `vim.g.disable_autoformat = true` in a project's `.nvim.lua` to turn formatting off for that project.
- **Treesitter** tracks the `main` branch (`master` is broken on 0.12) and provides highlighting, indent and folds. Textobjects add `]f`/`[f` for functions and `]c`/`[c` for classes (in diff windows these jump between changes instead). mini.ai, mini.surround, mini.pairs, autotag, template-string and context-aware comments fill in the rest.

| Key                         | Action                                         |
| --------------------------- | ---------------------------------------------- |
| `gd` / `gD` / `gy` / `gi`   | Definition / declaration / type / implementation |
| `gr`                        | References (picker)                            |
| `gI`                        | Go to source definition (TS)                   |
| `K`                         | Hover                                          |
| `<leader>ca`                | Code action                                    |
| `<leader>rn` / `<leader>cR` | Rename symbol / rename file (updates imports) |
| `<leader>cf`                | Format                                         |
| `<leader>cd`, `]d` / `[d`   | Line diagnostics, next / previous              |
| `<leader>cl`                | LSP info                                       |
| `<leader>xx` / `<leader>xs` | Trouble diagnostics / symbols                  |

### Git: reviewing what the agent wrote

<!-- Screenshot: codediff side-by-side with file explorer -->
![codediff](docs/screenshots/nvim/codediff.png)

Most of the agentic workflow happens here.

- **[codediff](https://github.com/esmuellert/codediff.nvim)** shows side-by-side diffs with a file tree, and Neogit uses it as its diff viewer too. `<leader>gd` diffs the working tree, `<leader>gD` the staged changes, `<leader>gh` shows the file's history (in visual mode, the history of the selected lines), and `<leader>gH` the repo's history.
- **gitsigns** for hunks: `]h`/`[h` to move between them, `<leader>hs` stage, `<leader>hr` reset, `<leader>hp`/`<leader>hi` preview in a float or inline. `<leader>hw` toggles a **diff overlay** that tints changed lines and words. `<leader>hb`/`<leader>hB` blame the line or buffer, and `<leader>go` opens the file as it was at the commit that last touched the current line.
- `<leader>hl` lists every changed hunk in the repo in the picker.
- **Neogit** on `<leader>gg`, **lazygit** on `<leader>gl`, and git log pickers on `<leader>gc`/`<leader>gC`.
- `<leader>gy` copies a GitHub permalink for the line or selection, and `<leader>gY` opens it in the browser. Both work with the `github.com-<alias>` SSH hosts from the `github-ssh` package.
- **git-conflict** resolves merge conflicts, with `]x`/`[x` to move between them.

<!-- Screenshot: gitsigns overlay / inline hunk preview -->
![gitsigns overlay](docs/screenshots/nvim/gitsigns.png)

### AI and agentic coding

<!-- Screenshot: agent in a tmux split next to Neovim -->
![Agent next to Neovim](docs/screenshots/nvim/agent.png)

I run the agent in a tmux pane next to Neovim, then review its changes with codediff and gitsigns.

| Key                       | Action                                                                  |
| ------------------------- | ----------------------------------------------------------------------- |
| `<leader>ap`              | Copy `path/to/file.lua#L12` (or `#L10-L20` for a selection), relative to the cwd |
| `<leader>aP`              | Same, with the absolute path                                            |
| `<leader>ay` (visual)     | Copy the selection as a fenced block: ` ```tsx filename="src/App.tsx" line=12 ` |
| `<leader>ac` / `<leader>af` | Toggle / focus [claudecode.nvim](https://github.com/coder/claudecode.nvim) (in a snacks terminal) |
| `<leader>as` (visual)     | Send the selection to Claude Code                                       |
| `<leader>ab`              | Add the current buffer to Claude Code's context                         |
| `<leader>nj`              | Open the project's `package.json` in a float                            |

**Copilot** ([copilot.lua](https://github.com/zbirenbaum/copilot.lua)) shows inline ghost text: `<C-l>` accepts it, `<M-l>` accepts one word, `<M-L>` one line, `<M-]>`/`<M-[>` cycle suggestions and `<C-]>` dismisses.

<!-- Screenshot: Copilot ghost text -->
![Copilot ghost text](docs/screenshots/nvim/copilot.png)

### Code runner

<!-- Screenshot: runner with IO panel -->
![Code runner](docs/screenshots/nvim/runner.png)

`lua/config/runner.lua` compiles and runs the current file. It handles C, C++, Python, JS, TS, Java and Go. Input is read from `<git root>/input.txt`, and stdout, stderr and compile errors go to `output.txt` and `error.txt`. It's built for competitive programming.

| Key                      | Action                                         |
| ------------------------ | ---------------------------------------------- |
| `<F5>` / `<leader>rr`    | Run the current file                           |
| `<F6>` / `<leader>rp`    | Pick a file to run (a picker that can move between directories) |
| `<F7>` / `<leader>rl`    | Re-run the last file                           |
| `<F8>` / `<leader>ri`    | Toggle the input/output panel                  |
| `<leader>re`             | Edit `input.txt`                               |

### Notebooks

<!-- Screenshot: molten output with an inline plot -->
![Jupyter in Neovim](docs/screenshots/nvim/molten.png)

[jupytext.nvim](https://github.com/GCBallesteros/jupytext.nvim) opens `.ipynb` files as Markdown. [molten-nvim](https://github.com/benlubas/molten-nvim) runs the cells on a Jupyter kernel, and [image.nvim](https://github.com/3rd/image.nvim) renders plots inline. Under `<leader>j`: `i` starts a kernel, `c` runs the cell, `l` runs the line, `v` runs the selection, `r` re-runs, `o`/`h` show or hide output, `x` interrupts.

One-time setup:

```bash
pipx install jupytext
python3 -m venv ~/.local/share/nvim/molten-venv
~/.local/share/nvim/molten-venv/bin/pip install pynvim jupyter_client nbformat
nvim +UpdateRemotePlugins +qa
```

### Databases

<!-- Screenshot: dadbod-ui sidebar with a query result -->
![Database UI](docs/screenshots/nvim/dadbod.png)

[vim-dadbod](https://github.com/tpope/vim-dadbod) runs queries through the database's own CLI, [vim-dadbod-ui](https://github.com/kristijanhusak/vim-dadbod-ui) adds a sidebar of connections, tables and saved queries, and [vim-dadbod-completion](https://github.com/kristijanhusak/vim-dadbod-completion) feeds table and column names to blink in SQL buffers.

| Key | Action |
|---|---|
| `<leader>Du` | Toggle the DB UI sidebar |
| `<leader>Da` | Add a connection |
| `<leader>Df` | Find the current query buffer in the sidebar |
| `<leader>Dr` / `<leader>Dl` | Rename the query buffer / show the last query's info |
| `<leader>S` / `<leader>W` | In a query buffer: run the buffer or selection / save the query |

Connections come from `:DBUIAddConnection` (saved under `~/.local/share/nvim/db_ui`, never in this repo), `$DBUI_URL`, or `$DATABASE_URL`, which shows up named after the directory Neovim started in:

```bash
DATABASE_URL=postgres://me@localhost:5432/app nvim   # password from ~/.pgpass
DATABASE_URL=sqlite:./dev.db nvim
```

Install the client for each database you use: `psql`, `sqlite3` and `mariadb` are the `PSQL`, `SQLITE` and `MARIADB_CLIENT` entries in `./scripts/install.sh --system-packages`.

### Testing, debugging and more

- **neotest** (Jest): `<leader>tt` runs the nearest test, `<leader>tT` the file, `<leader>ts` toggles the summary, `<leader>to`/`<leader>tp` show output.
- **nvim-dap** with dap-ui and virtual text: `<leader>db` toggles a breakpoint, `<leader>dc` continues, `<leader>di`/`do`/`dO` step, `<leader>du` toggles the UI.
- **toggleterm:** `<leader>tf` opens a float, `<leader>th` a horizontal split, `<leader>tl` lets you pick a terminal. `<Esc><Esc>` leaves terminal mode.
- **package-info** for `package.json`: `<leader>ns` shows versions, `<leader>nu` updates, `<leader>np` changes a version.
- **undotree** (`<leader>uu`), **zen-mode** with twilight (`<leader>uz`), **which-key** groups for every `<leader>` prefix.

### Core editing

Leader is `Space`, and local leader is `\`.

- `jk` leaves insert mode. `<C-d>`/`<C-u>`/`n`/`N` keep the cursor centered.
- `<A-j>`/`<A-k>` move lines. Visual `<`/`>` keep the selection.
- Nothing touches the system clipboard by default (`clipboard` is unset). `<leader>y`/`<leader>Y` yank to it explicitly. `<leader>p` pastes the last *yank*, even after deletes, and visual `p` doesn't overwrite the register.
- `x` deletes without yanking. `<C-a>` selects all, so `+`/`-` increment and decrement.
- `<leader>s{h,v,e,x}` manage splits, `<C-arrows>` resize them.
- `<leader>q*` and `<leader>l*` navigate the quickfix and location lists.
- Files reopen at the last cursor position. `q` closes help, quickfix and man windows. Folds come from Treesitter and start open.

---

## Shell, terminal and tmux

*Coming soon:* zsh, starship, tmux, WezTerm and kitty.

<!-- Screenshot: terminal + prompt -->

---

## Desktop (GNOME)

- To theme legacy GNOME apps and the shell, copy the theme folder to `~/.themes`.
- For GTK 4 apps, copy the `gtk-4.0` folder to `~/.config/`.

Extensions:

- Just Perfection
- User Themes
- No overview at startup
- Forge
- Blur my Shell
- Media Controls

## Helpful links

### Cloudflare DNS

- IPv4: `1.1.1.1`, `1.0.0.1`
- IPv6: `2606:4700:4700::1111`, `2606:4700:4700::1001`

## Credits

- [Takuya Matsuyama (craftzdog)](https://www.devas.life/effective-neovim-setup-for-agentic-coding-towards-2027/) inspired the `vim.pack` layout, ui2 setup, solarized-osaka vivid, the slanted tabs, codediff and gitsigns review flow, inline Copilot keys and the agent copy helpers.
