-- Show npm package versions inline in package.json + update helpers.
return {
  "vuki656/package-info.nvim",
  dependencies = { "MunifTanjim/nui.nvim" },
  config = function()
    require("package-info").setup()
    local pi = require("package-info")
    vim.keymap.set("n", "<leader>ns", pi.show, { desc = "Package: show versions" })
    vim.keymap.set("n", "<leader>nu", pi.update, { desc = "Package: update" })
    vim.keymap.set("n", "<leader>np", pi.change_version, { desc = "Package: change version" })
    -- Nearest package.json (upward from the current file) in a centered float.
    vim.keymap.set("n", "<leader>nj", function()
      local found = vim.fs.find("package.json", { upward = true, path = vim.fn.expand("%:p:h") })[1]
      if not found then
        return vim.notify("No package.json found", vim.log.levels.WARN)
      end
      Snacks.win({ file = found, width = 0.8, height = 0.8, keys = { q = "close", ["<Esc>"] = "close" } })
    end, { desc = "Package: open package.json" })
  end,
}
