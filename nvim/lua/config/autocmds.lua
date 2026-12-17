-- Autocommands shared across the config.
local augroup = function(name)
  return vim.api.nvim_create_augroup("config_" .. name, { clear = true })
end

-- Highlight yanked text.
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  callback = function()
    (vim.hl or vim.highlight).on_yank()
  end,
})

-- Show the cursorline only in the focused window, so it's obvious which
-- split you're in. Only windows WE turned off get it back (vim.w flag), so
-- floats (hover, picker input) and panels that never had it stay untouched.
local cursorline = augroup("active_cursorline")
vim.api.nvim_create_autocmd("WinLeave", {
  group = cursorline,
  callback = function()
    if vim.wo.cursorline and vim.api.nvim_win_get_config(0).relative == "" then
      vim.w.auto_cursorline = true
      vim.wo.cursorline = false
    end
  end,
})
vim.api.nvim_create_autocmd("WinEnter", {
  group = cursorline,
  callback = function()
    if vim.w.auto_cursorline then
      vim.w.auto_cursorline = nil
      vim.wo.cursorline = true
    end
  end,
})

-- Return to the last cursor position when reopening a file.
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup("last_loc"),
  callback = function(event)
    local exclude = { "gitcommit" }
    local buf = event.buf
    if vim.tbl_contains(exclude, vim.bo[buf].filetype) then
      return
    end
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    local lcount = vim.api.nvim_buf_line_count(buf)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Run ESLint's fix-all before writing JS/TS files, if an eslint client is
-- attached. Formatting (prettier/stylua) is handled by conform's format_on_save.
vim.api.nvim_create_autocmd("BufWritePre", {
  group = augroup("eslint_fix"),
  pattern = { "*.js", "*.jsx", "*.ts", "*.tsx", "*.mjs", "*.cjs", "*.vue", "*.svelte" },
  callback = function(event)
    local clients = vim.lsp.get_clients({ bufnr = event.buf, name = "eslint" })
    if #clients > 0 then
      -- nvim-lspconfig registers this buffer-local command on the eslint client.
      pcall(vim.cmd, "LspEslintFixAll")
    end
  end,
})

-- Close some utility buffers with `q`.
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = { "help", "qf", "man", "checkhealth" },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true })
  end,
})

-- Fix Kitty.conf reload issue.
vim.api.nvim_create_autocmd("BufWritePost", {
  pattern = vim.fn.expand("~") .. "/.config/kitty/kitty.conf",
  command = "silent !pkill -USR1 -x kitty",
})
