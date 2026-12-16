-- grug-far.nvim: project-wide search & replace (replaces spectre).
-- The results list is a normal editable buffer: `dd` drops a match from the
-- replacement, `u` brings it back. Applied replacements are written to disk,
-- so "undo" after replacing is git (Neogit discard / :Gitsigns reset_buffer),
-- or send to quickfix (<C-q>) and do `:cfdo %s/a/b/g` + `:cfdo undo`.
return {
  "MagicDuck/grug-far.nvim",
  config = function()
    require("grug-far").setup({
      -- IDE-style single keys for the common actions. Anything not listed
      -- keeps its default <localleader> chord (localleader is `\`; `g?` lists
      -- them all).
      keymaps = {
        openNextLocation = { n = "<C-j>" }, -- next match, previewed
        openPrevLocation = { n = "<C-k>" },
        gotoLocation = { n = "<CR>" }, -- jump to the match
        -- Replace this match, go to next. <C-n> natively just duplicates `j`;
        -- <C-r> would shadow redo and <C-l> is vim-tmux-navigator.
        applyNext = { n = "<C-n>" },
        -- Replace ALL: a deliberate two-key chord (the default `\r`), not
        -- <C-a> -- select-all muscle memory would rewrite the whole project.
        replace = { n = "<localleader>r" },
        qflist = { n = "<C-q>" }, -- results -> quickfix
        close = { n = "q" },
      },
    })

    local map = vim.keymap.set
    map("n", "<leader>sr", function() require("grug-far").open() end, { desc = "Search & replace (project)" })
    map("x", "<leader>sr", function() require("grug-far").with_visual_selection() end, { desc = "Search & replace (selection)" })
  end,
}
