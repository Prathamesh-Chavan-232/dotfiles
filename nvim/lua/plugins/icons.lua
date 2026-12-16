-- mini.icons: the one icon provider for every plugin (replaces
-- nvim-web-devicons). mock_nvim_web_devicons() registers a fake
-- `nvim-web-devicons` module, so plugins that require it (lualine,
-- bufferline, neo-tree, trouble, alpha, render-markdown, dropbar) get
-- mini.icons underneath. snacks uses mini.icons directly.
--
-- Same repo as plugins/mini.lua (the loader dedupes the source); a separate
-- spec only so it can run early: priority 900 puts the mock in place before
-- any of those plugins' config() requires the module (snacks is 1000 and
-- looks icons up lazily, at render time).
return {
  "echasnovski/mini.nvim",
  priority = 900,
  config = function()
    require("mini.icons").setup()
    require("mini.icons").mock_nvim_web_devicons()
  end,
}
