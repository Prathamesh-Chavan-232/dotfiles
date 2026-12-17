-- neo-tree file explorer.
return {
  "nvim-neo-tree/neo-tree.nvim",
  dependencies = { "nvim-lua/plenary.nvim", "MunifTanjim/nui.nvim" },
  config = function()
    require("neo-tree").setup({
      -- close_if_last_window makes neo-tree quit ALL of nvim when a buffer is
      -- deleted while the tree is open (it briefly sees itself as the last
      -- window), so :bd / <leader>bd killed the whole session. Keep it off.
      close_if_last_window = false,
      -- Tell the LSP about renames/moves so it updates imports.
      event_handlers = (function()
        local events = require("neo-tree.events")
        local function on_move(data) Snacks.rename.on_rename_file(data.source, data.destination) end
        return {
          { event = events.FILE_MOVED, handler = on_move },
          { event = events.FILE_RENAMED, handler = on_move },
        }
      end)(),
      filesystem = {
        follow_current_file = { enabled = true },
        use_libuv_file_watcher = true,
        filtered_items = { visible = false, hide_dotfiles = false, hide_gitignored = true },
      },
      window = {
        width = 32,
        mappings = {
          ["<space>"] = "none", -- keep leader free inside the tree
        },
      },
    })

    vim.keymap.set("n", "<leader>e", "<cmd>Neotree toggle<cr>", { desc = "Explorer (toggle)" })
    vim.keymap.set("n", "<leader>E", "<cmd>Neotree reveal<cr>", { desc = "Explorer (reveal file)" })
  end,
}
