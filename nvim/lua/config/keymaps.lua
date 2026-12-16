-- General keymaps. LSP/plugin-specific maps live in their own modules.
local map = vim.keymap.set

-- Exit insert mode without reaching for Esc.
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })

-- Clear search highlight.
map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })

-- Window navigation handled by vim-tmux-navigator (<C-h/j/k/l>).

-- Splits.
map("n", "<leader>sh", "<cmd>split<cr>", { desc = "Horizontal split" })
map("n", "<leader>sv", "<cmd>vsplit<cr>", { desc = "Vertical split" })
map("n", "<leader>se", "<C-w>=", { desc = "Equalize splits" })
map("n", "<leader>sx", "<cmd>close<cr>", { desc = "Close split" })

-- Resize windows with arrows.
map("n", "<C-Up>", "<cmd>resize +2<cr>", { desc = "Increase window height" })
map("n", "<C-Down>", "<cmd>resize -2<cr>", { desc = "Decrease window height" })
map("n", "<C-Left>", "<cmd>vertical resize -2<cr>", { desc = "Decrease window width" })
map("n", "<C-Right>", "<cmd>vertical resize +2<cr>", { desc = "Increase window width" })

-- Buffers.
map("n", "<S-h>", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<S-l>", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<leader>bd", function()
  require("mini.bufremove").delete(0, false)
end, { desc = "Delete buffer" })

-- Close every listed buffer not shown in a window; unsaved ones are kept.
-- Only normal file buffers: a hidden terminal (dev server) is never
-- "modified", so without the buftype check it would be killed.
map("n", "<leader>bo", function()
  local visible = {}
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    visible[vim.api.nvim_win_get_buf(win)] = true
  end
  local closed, kept = 0, 0
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].buflisted and vim.bo[buf].buftype == "" and not visible[buf] then
      if vim.bo[buf].modified then
        kept = kept + 1
      else
        vim.api.nvim_buf_delete(buf, {})
        closed = closed + 1
      end
    end
  end
  vim.notify(("Closed %d hidden buffer(s)%s"):format(closed, kept > 0 and (", kept %d unsaved"):format(kept) or ""))
end, { desc = "Close hidden buffers" })

-- Move lines (VSCode-style).
map("n", "<A-j>", "<cmd>m .+1<cr>==", { desc = "Move line down" })
map("n", "<A-k>", "<cmd>m .-2<cr>==", { desc = "Move line up" })
map("v", "<A-j>", ":m '>+1<cr>gv=gv", { desc = "Move selection down" })
map("v", "<A-k>", ":m '<-2<cr>gv=gv", { desc = "Move selection up" })

-- Keep cursor centered on jumps.
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv")
map("n", "N", "Nzzzv")

-- Stay in indent mode.
map("v", "<", "<gv")
map("v", ">", ">gv")

-- (Line diagnostics float is on <leader>cd via LSP; <leader>e is neo-tree.)
-- Clear search highlights
map("n", "<leader>nh", ":nohl<CR>", { desc = "Clear search highlight" })

-- Replace current word in the file. (<leader>sr is grug-far's project-wide replace.)
map("n", "<leader>sw", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]], { desc = "Replace word in file" })

-- Yank to the system clipboard ('clipboard' is unset, so this is the only way
-- text leaves Neovim). <leader>yy copies a line, <leader>Y to end of line.
map({ "n", "x" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
map("n", "<leader>Y", '"+y$', { desc = "Yank to EOL (system clipboard)" })

-- Agent helpers: copy context to paste into an agent prompt (Codex, a web
-- chat, an issue). claudecode.nvim's <leader>as/<leader>ab send it directly.
-- Visual mode uses the selected lines; the line anchor is GitHub-style.
local function selected_lines()
  local l1, l2 = vim.fn.line("v"), vim.fn.line(".")
  if not vim.fn.mode():match("^[vV\22]") then
    l1 = l2
  end
  return math.min(l1, l2), math.max(l1, l2)
end

local function copy(text, what)
  vim.fn.setreg("+", text)
  vim.notify("Copied " .. what)
  if vim.fn.mode():match("^[vV\22]") then
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  end
end

-- "lua/config/keymaps.lua#L12" or "...#L10-L20"; absolute = full path.
local function copy_location(absolute)
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" then
    return vim.notify("Buffer has no file", vim.log.levels.WARN)
  end
  local path = absolute and name or vim.fn.fnamemodify(name, ":.")
  local l1, l2 = selected_lines()
  local loc = path .. "#L" .. l1 .. (l2 > l1 and ("-L" .. l2) or "")
  copy(loc, loc)
end

-- Selection as a fenced block tagged with its source, e.g.
--   ```tsx filename="src/App.tsx" line=12
local short_lang = { typescriptreact = "tsx", javascriptreact = "jsx", typescript = "ts", javascript = "js" }
local function copy_code_block()
  local l1, l2 = selected_lines()
  local lines = vim.api.nvim_buf_get_lines(0, l1 - 1, l2, false)
  local lang = short_lang[vim.bo.filetype] or vim.bo.filetype
  local file = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":.")
  local header = ("```%s filename=%q line=%d"):format(lang, file, l1)
  copy(table.concat({ header, table.concat(lines, "\n"), "```" }, "\n"), ("code block (%d lines)"):format(#lines))
end

map({ "n", "x" }, "<leader>ap", function() copy_location(false) end, { desc = "Copy path#line (relative)" })
map({ "n", "x" }, "<leader>aP", function() copy_location(true) end, { desc = "Copy path#line (absolute)" })
map("x", "<leader>ay", copy_code_block, { desc = "Copy selection as code block" })

-- Select all
map("n", "<C-a>", "gg<S-v>G")

-- Increment/decrement, since <C-a> is select-all above. The rhs is
-- non-recursive, so <C-a> here is the native increment, not select-all.
-- In visual mode each selected line's number changes.
map({ "n", "x" }, "+", "<C-a>", { desc = "Increment number" })
map({ "n", "x" }, "-", "<C-x>", { desc = "Decrement number" })

-- Delete a word backwards
map("n", "dw", 'vb"_d')

-- Do Yank, Cut, Delete without affecting the registers
map("n", "x", '"_x')

-- Visual paste without yanking the replaced text. Native `P` does exactly
-- this (unlike "_dP it doesn't misplace the paste at end of line).
map("x", "p", "P")

-- Paste the last *yank* (register 0). Deletes/changes overwrite "" but never
-- "0, so this still pastes what you copied after you've deleted things since.
map({ "n", "x" }, "<leader>p", '"0p', { desc = "Paste last yank" })
map("n", "<leader>P", '"0P', { desc = "Paste last yank (before)" })

-- Make bash script executable
map("n", "<leader>=", "<cmd>!chmod +x %<CR>", { silent = true, desc = "Make bash script executable" })

-- Quickfix maps
map("n", "<leader>qo", ":copen<CR>", { desc = "Open quickfix list" })
map("n", "<leader>qf", ":cfirst<CR>", { desc = "First quickfix item" })
map("n", "<leader>qn", ":cnext<CR>", { desc = "Next quickfix item" })
map("n", "<leader>qp", ":cprev<CR>", { desc = "Prev quickfix item" })
map("n", "<leader>ql", ":clast<CR>", { desc = "Last quickfix item" })
map("n", "<leader>qc", ":cclose<CR>", { desc = "Close quickfix list" })

map("n", "<C-m>", "<C-i>")
map("n", "<leader>lo", "<cmd>lopen<CR>", { desc = "Open location list" })
map("n", "<leader>lc", "<cmd>lclose<CR>", { desc = "Close location list" })
map("n", "<leader>ln", "<cmd>lnext<CR>", { desc = "Next location list item" })
map("n", "<leader>lp", "<cmd>lprev<CR>", { desc = "Previous location list item" })

-- Visual maps
-- map("v", "<C-s>", ":sort<CR>") -- Sort highlighted text in visual mode with Control+S

-- map("n", "<leader>r", function()
--   require("craftzdog.hsl").replaceHexWithHSL()
-- end)
