-- Code runner + run-file picker (logic in lua/config/runner.lua).
-- Hangs off snacks.nvim's spec (pack.lua dedupes the URL) so the picker's
-- dependency is guaranteed to be on the runtimepath; snacks.lua's higher
-- priority means Snacks.setup() has already run when this config() does.
return {
  "folke/snacks.nvim",
  config = function()
    require("config.runner").setup()
  end,
}
