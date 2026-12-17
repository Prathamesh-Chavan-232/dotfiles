-- codediff.nvim: VSCode-style side-by-side diffs, history and merge-conflict
-- views, built for reviewing changes as an agent makes them (auto-refreshes).
-- Replaces diffview (unmaintained since 2024). The native diff library is
-- downloaded on first use (`:CodeDiff install!` to force). `q` closes a view.
return {
  "esmuellert/codediff.nvim",
  config = function()
    require("codediff").setup({
      diff = {
        compact_context_lines = 8, -- `gc` toggles compact mode (changes + context only)
      },
      explorer = {
        view_mode = "tree",
        width = 50,
        line_stats = { enabled = true }, -- +/- line counts per file
        auto_open_on_cursor = true, -- j/k in the explorer also opens the file
      },
    })
    local map = vim.keymap.set
    map("n", "<leader>gd", "<cmd>CodeDiff<cr>", { desc = "Diff: working tree" })
    map("n", "<leader>gD", "<cmd>CodeDiff --staged<cr>", { desc = "Diff: staged" })
    map("n", "<leader>gh", "<cmd>CodeDiff history %<cr>", { desc = "Diff: file history" })
    map("x", "<leader>gh", ":CodeDiff history<cr>", { desc = "Diff: history of selected lines" })
    map("n", "<leader>gH", "<cmd>CodeDiff history<cr>", { desc = "Diff: repo history" })
  end,
}
