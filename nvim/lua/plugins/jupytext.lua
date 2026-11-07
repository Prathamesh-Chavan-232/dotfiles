-- Open .ipynb notebooks as readable text instead of raw JSON.
--
-- Hooks BufReadCmd/BufWriteCmd for *.ipynb and round-trips through the
-- `jupytext` CLI (must be on $PATH: `pipx install jupytext`). Saving updates
-- the notebook in place and keeps existing cell outputs.
--
-- Cells are shown as a markdown document (```python fences), so
-- render-markdown.nvim draws them and treesitter injects python highlighting.
return {
  "GCBallesteros/jupytext.nvim",
  config = function()
    require("jupytext").setup({
      style = "markdown",
      output_extension = "md",
      force_ft = "markdown",
    })
  end,
}
