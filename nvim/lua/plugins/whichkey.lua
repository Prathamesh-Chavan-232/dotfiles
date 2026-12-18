-- which-key: shows pending keybindings + group labels.
return {
  "folke/which-key.nvim",
  config = function()
    local wk = require("which-key")
    wk.setup({ preset = "helix" })
    wk.add({
      { "<leader><tab>", group = "tabs" },
      { "<leader>a", group = "ai" },
      { "<leader>b", group = "buffer" },
      { "<leader>c", group = "code" },
      { "<leader>d", group = "debug" },
      { "<leader>D", group = "database" },
      { "<leader>f", group = "find" },
      { "<leader>g", group = "git" },
      { "<leader>h", group = "hunks / harpoon" },
      { "<leader>j", group = "jupyter" },
      { "<leader>l", group = "location list" },
      { "<leader>n", group = "npm / nohl" },
      { "<leader>q", group = "quickfix" },
      { "<leader>r", group = "run/rename" },
      { "<leader>s", group = "split/search" },
      { "<leader>t", group = "test/toggle" },
      { "<leader>u", group = "ui / toggles" },
      { "<leader>x", group = "diagnostics" },
    })
  end,
}
