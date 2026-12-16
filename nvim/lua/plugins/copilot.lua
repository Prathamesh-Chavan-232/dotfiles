-- GitHub Copilot as inline ghost text (not a blink menu item): it shows the
-- whole multi-line suggestion and lets you take it piece by piece.
-- Hidden while the blink menu is open (autocmds below). Node taken from $PATH.
-- Run :Copilot auth once. Alt keys need Option-as-Alt (WezTerm's left
-- Option does this by default).
return {
  "zbirenbaum/copilot.lua",
  config = function()
    require("copilot").setup({
      suggestion = {
        enabled = true,
        auto_trigger = true,
        keymap = {
          accept = "<C-l>", -- whole suggestion
          accept_word = "<M-l>",
          accept_line = "<M-L>", -- Alt-Shift-l
          next = "<M-]>",
          prev = "<M-[>",
          dismiss = "<C-]>",
        },
      },
      panel = { enabled = false },
      filetypes = { ["*"] = true, gitcommit = false, gitrebase = false, help = false },
    })

    -- Hide ghost text while blink's menu is open. Copilot's own
    -- hide_during_completion only checks pumvisible(), and blink draws its
    -- menu as a float, so without this both overlap and <C-l>/<CR> are
    -- ambiguous. The flag stops new suggestions; dismiss() clears the shown one.
    local group = vim.api.nvim_create_augroup("config_copilot_blink", { clear = true })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "BlinkCmpMenuOpen",
      callback = function()
        vim.b.copilot_suggestion_hidden = true
        require("copilot.suggestion").dismiss()
      end,
    })
    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "BlinkCmpMenuClose",
      callback = function() vim.b.copilot_suggestion_hidden = false end,
    })
  end,
}
