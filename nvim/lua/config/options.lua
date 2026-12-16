-- General editor options.
local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.mouse = "a"
opt.showmode = false -- statusline shows the mode
-- No 'clipboard': y/d/c stay in Vim's registers. The system clipboard is
-- explicit: <leader>y to copy, "+p (or the terminal's paste) to paste.

opt.breakindent = true
opt.undofile = true
opt.ignorecase = true
opt.smartcase = true
opt.signcolumn = "yes"
opt.updatetime = 250
opt.timeoutlen = 400
-- Wait briefly after <Esc> for the rest of a terminal key code. 0 can split
-- Alt-keys (<M-l>, <A-j>) into <Esc>+key over SSH or slow links.
opt.ttimeoutlen = 10

opt.splitright = true
opt.splitbelow = true
opt.inccommand = "split" -- live preview of :substitute
opt.cursorline = true -- active window only, see autocmds.lua
opt.scrolloff = 8
opt.sidescrolloff = 8
opt.termguicolors = true
opt.title = true -- terminal/tmux title shows the file
opt.winborder = "rounded" -- default border for every floating window

-- Brief jump to the matching bracket when typing a closing one.
opt.showmatch = true
opt.matchtime = 2

-- :find searches subfolders; nicer :-completion; skip build junk.
opt.path:append("**")
opt.wildmode = "longest:full,full"
opt.wildignore:append({ "*/node_modules/*", "*.o", "*.obj", "*.pyc", "*.class", "*.jar" })

-- Folds from treesitter, all open on load (zc/zo/zM/zR to use them).
opt.foldmethod = "expr"
opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
opt.foldlevel = 99
opt.foldcolumn = "1" -- snacks.statuscolumn only draws fold markers when this is on

-- Indentation: 2 spaces by default.
opt.expandtab = true
opt.shiftwidth = 2
opt.tabstop = 2
opt.softtabstop = 2
opt.smartindent = true

opt.wrap = false
opt.list = true
-- Indentation is spaces everywhere, so a stray tab is worth seeing ("» ").
opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

opt.pumheight = 12 -- max items shown in the completion popup
opt.pumblend = 10 -- slightly transparent completion popup
-- Per-project settings: load .nvim.lua (or .nvimrc) from the cwd. Neovim asks
-- before running a new/changed one (:trust), so a cloned repo can't run code.
-- E.g. a team project without format-on-save: vim.g.disable_autoformat = true
opt.exrc = true
opt.confirm = true -- ask to save instead of failing on :q with unsaved changes
opt.fillchars = { eob = " ", diff = "╱" } -- diagonal fill for diff gaps

-- Built-in cmdline/message UI (replaces noice). Experimental in 0.12, so
-- both loading AND enabling are pcall'd: if an update changes the API, the
-- rest of the config still loads and we keep the classic cmdline.
-- Notification history lives in snacks (<leader>fn, <c-y> copies); an error
-- shown in the pager is a normal buffer, so `"+yy` copies it there.
local ok_ui2 = pcall(function()
  require("vim._core.ui2").enable({
    msg = {
      -- Where messages go (`:h ui-messages`): "cmd" = the cmdline area,
      -- "msg" = corner popup that fades after `timeout`, "pager" = scrollable
      -- window that stays until closed. Unlisted kinds use `target`. A
      -- trigger ("typed_cmd") beats a kind. Prompts, the search count and
      -- wildmenu are routed by ui2 itself, so they need no entry.
      target = "msg",
      targets = {
        -- Output of a command you typed stays at the bottom where you're
        -- looking; <CR> moves it into the pager if it's long.
        typed_cmd = "cmd",
        -- Long or worth reading/copying: pager.
        emsg = "pager",
        echoerr = "pager",
        lua_error = "pager",
        rpc_error = "pager",
        shell_out = "pager",
        shell_err = "pager",
        list_cmd = "pager",
        verbose = "pager",
      },
      msg = { height = 0.3, timeout = 4000 },
      pager = { height = 0.5 },
    },
  })
end)
-- ui2 shows the cmdline/messages on demand; without it, keep a real cmdline.
-- (The search count [3/10] is in lualine, since cmdheight=0 hides it.)
opt.cmdheight = ok_ui2 and 0 or 1

-- Python provider for remote plugins (molten-nvim). A dedicated venv keeps
-- pynvim/jupyter_client out of project envs. Set here, not in the plugin's
-- config(), because :UpdateRemotePlugins can run from vim.pack's build hook
-- before any config() callback has executed.
local py_host = vim.fn.stdpath("data") .. "/molten-venv/bin/python"
if vim.uv.fs_stat(py_host) then
  vim.g.python3_host_prog = py_host
end
