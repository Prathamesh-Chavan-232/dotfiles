-- Start screen / dashboard.
return {
  "goolord/alpha-nvim",
  config = function()
    local dashboard = require("alpha.themes.dashboard")
    dashboard.section.header.val = {
      "                                                     ",
      "  ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗ ",
      "  ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║ ",
      "  ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║ ",
      "  ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║ ",
      "  ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║ ",
      "  ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝ ",
      "                                                     ",
    }
    dashboard.section.buttons.val = {
      dashboard.button("f", "  Find file", "<cmd>lua Snacks.picker.files()<cr>"),
      dashboard.button("r", "  Recent files", "<cmd>lua Snacks.picker.recent()<cr>"),
      dashboard.button("g", "  Live grep", "<cmd>lua Snacks.picker.grep()<cr>"),
      dashboard.button("e", "  File explorer", "<cmd>Neotree toggle<cr>"),
      dashboard.button("c", "  Config", "<cmd>lua Snacks.picker.files({ cwd = vim.fn.stdpath('config') })<cr>"),
      dashboard.button("u", "  Update plugins", "<cmd>lua vim.pack.update()<cr>"),
      dashboard.button("q", "  Quit", "<cmd>qa<cr>"),
    }
    require("alpha").setup(dashboard.opts)
  end,
}
