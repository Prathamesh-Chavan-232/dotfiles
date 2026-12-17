-- snacks.nvim: picker (replaces fzf-lua), notifier (replaces nvim-notify),
-- indent (replaces indent-blankline), statuscolumn and words.
-- The cmdline/message UI is Neovim's built-in ui2 (config/options.lua), so
-- noice is gone too. Only the modules enabled below are active.
--
-- priority 1000: the notifier swaps in vim.notify during setup(), so it must
-- run before any other plugin's config() can notify.
return {
  "folke/snacks.nvim",
  priority = 1000,
  config = function()
    require("snacks").setup({
      picker = {
        enabled = true,
        ui_select = true, -- vim.ui.select (code actions, etc.) -> snacks picker
        sources = {
          files = { hidden = true },
          grep = { hidden = true },
          -- If the buffer is already visible in a window of this tab, jump
          -- there instead of opening it a second time in the current window.
          buffers = { jump = { reuse_win = true } },
          -- Notification history: <c-y> (input) / y (list) copies the raw
          -- message of the selected notification to the system clipboard.
          notifications = {
            -- Custom action: the built-in "yank" copies item.text, which
            -- here is "level title msg"; the raw message is item.item.msg.
            actions = {
              yank_clipboard = function(_, item)
                if item then
                  vim.fn.setreg("+", item.item.msg)
                  -- history=false: don't clutter the history being browsed.
                  vim.notify("Notification copied to clipboard", vim.log.levels.INFO, { history = false })
                end
              end,
            },
            win = {
              input = { keys = { ["<c-y>"] = { "yank_clipboard", mode = { "i", "n" } } } },
              list = { keys = { ["y"] = "yank_clipboard" } },
            },
          },
        },
      },
      notifier = { enabled = true, timeout = 2500 },
      -- Indent guides + current scope (replaces indent-blankline).
      indent = { enabled = true },
      -- Gutter: signs | fold marker (treesitter folds) | git signs.
      -- setup() sets 'statuscolumn' itself.
      statuscolumn = { enabled = true },
      -- Highlight other uses of the word under the cursor (LSP
      -- documentHighlight, so only in buffers with a language server).
      words = { enabled = true },
      -- Lazygit float: theme synced with the colorscheme, and `e` on a file
      -- opens it in this Neovim instead of a nested one.
      lazygit = { configure = true },
    })

    local P = Snacks.picker
    local map = vim.keymap.set

    -- Find.
    map("n", "<leader><space>", function() P.files() end, { desc = "Find files" })
    map("n", "<leader>ff", function() P.files() end, { desc = "Find files" })
    map("n", "<leader>fg", function() P.grep() end, { desc = "Live grep" })
    map({ "n", "x" }, "<leader>fw", function() P.grep_word() end, { desc = "Grep word/selection" })
    map("n", "<leader>fb", function() P.buffers() end, { desc = "Buffers" })
    map("n", "<leader>fr", function() P.recent() end, { desc = "Recent files" })
    map("n", "<leader>fh", function() P.help() end, { desc = "Help tags" })
    map("n", "<leader>fd", function() P.diagnostics_buffer() end, { desc = "Document diagnostics" })
    map("n", "<leader>fD", function() P.diagnostics() end, { desc = "Workspace diagnostics" })
    map("n", "<leader>fk", function() P.keymaps() end, { desc = "Keymaps" })
    map("n", "<leader>fc", function() P.resume() end, { desc = "Resume last picker" })
    map("n", "<leader>fs", function() P.lsp_symbols() end, { desc = "Document symbols" })
    map("n", "<leader>fn", function() P.notifications() end, { desc = "Notification history" })

    -- Git.
    map("n", "<leader>gc", function() P.git_log() end, { desc = "Git commits" })
    map("n", "<leader>gC", function() P.git_log_file() end, { desc = "Git buffer commits" })
    map("n", "<leader>gl", function() Snacks.lazygit() end, { desc = "Lazygit" })
    -- Link to the current line / selected range on GitHub, GitLab, ...
    -- Remotes using an SSH host alias (git@github.com-personal:..., see the
    -- github-ssh package) come out as https://github.com-personal/...; map
    -- them back to github.com. Only that pattern: real hosts can contain "-".
    -- Known limit: fails on files opened through stow links (~/.config/nvim),
    -- since snacks asks git about the link path (outside the repo).
    local function real_host(url)
      return (url:gsub("^https://github%.com%-[^/]+/", "https://github.com/"))
    end
    map({ "n", "x" }, "<leader>gy", function()
      Snacks.gitbrowse({
        what = "permalink", -- pinned to the commit, so the link never drifts
        open = function(url)
          url = real_host(url)
          vim.fn.setreg("+", url)
          vim.notify("Copied " .. url)
        end,
        notify = false,
      })
    end, { desc = "Copy git link" })
    map({ "n", "x" }, "<leader>gY", function()
      Snacks.gitbrowse({ open = function(url) vim.ui.open(real_host(url)) end, notify = false })
    end, { desc = "Open git link in browser" })
    -- Every changed hunk in the repo (gitsigns' <leader>h maps are per-file).
    map("n", "<leader>hl", function() P.git_diff() end, { desc = "List hunks (repo)" })

    -- LSP word references (snacks.words). Not ]]/[[: filetype plugins
    -- (python, rust, ...) map those buffer-locally to section jumps and win.
    map("n", "]r", function() Snacks.words.jump(vim.v.count1) end, { desc = "Next reference" })
    map("n", "[r", function() Snacks.words.jump(-vim.v.count1) end, { desc = "Prev reference" })

    -- Notifications.
    map("n", "<leader>un", function() Snacks.notifier.hide() end, { desc = "Dismiss notifications" })
  end,
}
