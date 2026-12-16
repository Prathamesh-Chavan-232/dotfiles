-- oil.nvim: a directory as an editable buffer. Rename/move/delete files by
-- editing lines, then :w. Used as a float next to neo-tree (the sidebar),
-- which keeps `nvim .` / directory opening.
return {
  "stevearc/oil.nvim",
  config = function()
    require("oil").setup({
      default_file_explorer = false, -- neo-tree owns directory buffers
      columns = {
        "icon",
        { "permissions", highlight = "Type" },
        { "size", highlight = "String" },
        { "mtime", highlight = "Keyword" },
      },
      keymaps = {
        ["h"] = { "actions.parent", mode = "n" },
        ["q"] = { "actions.close", mode = "n" },
      },
      view_options = { show_hidden = true },
      float = { max_width = 200, win_options = { winblend = 0 } }, -- border: 'winborder'
      preview_win = { update_on_cursor_moved = true },
      -- Renames/moves tell the LSP so imports get updated, and save those edits.
      lsp_file_methods = { enabled = true, timeout_ms = 1000, autosave_changes = true },
    })

    vim.keymap.set("n", "<leader>o", function()
      require("oil").open_float(nil, { preview = {} })
    end, { desc = "Oil (float)" })
  end,
}
