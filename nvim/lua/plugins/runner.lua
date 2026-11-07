-- Code runner + run-file picker (logic in lua/config/runner.lua).
-- Hangs off fzf-lua's spec (pack.lua dedupes the URL) so the picker's
-- dependency is guaranteed to be on the runtimepath.
return {
  "ibhagwan/fzf-lua",
  config = function()
    require("config.runner").setup()
  end,
}
