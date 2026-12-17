-- Tab pages = layouts (e.g. "api + db dump", "debug"). Buffers are shared by
-- every tab; bufferline lists them on the left and tab pages on the right.
--
-- Neovim has no "reopen closed tab", so this keeps a snapshot of each tab's
-- window layout and pushes it onto a stack when the tab closes. <leader><tab>u
-- pops the stack into a new tab. Buffers survive a tab close (they're only
-- hidden), so the snapshot only needs buffer numbers, not file contents.
local M = {}

local snapshots = {} -- [tabpage handle] = layout tree (see snapshot())
local closed = {} -- stack of layout trees, most recently closed last
local MAX_CLOSED = 10

-- vim.fn.winlayout() describes a tab as a tree:
--   { "leaf", winid }                      a single window
--   { "row", { child, child, ... } }       children side by side (vsplit)
--   { "col", { child, child, ... } }       children stacked (split)
-- Window ids die with the tab, so store each leaf's BUFFER instead.
-- Special windows (neo-tree, terminals, quickfix: buftype ~= "") are dropped;
-- a split left with one child collapses into that child. Returns nil when
-- nothing restorable is left.
local function to_buffers(node)
  if node[1] == "leaf" then
    local buf = vim.api.nvim_win_get_buf(node[2])
    return vim.bo[buf].buftype == "" and { "leaf", buf } or nil
  end
  local children = {}
  for _, child in ipairs(node[2]) do
    children[#children + 1] = to_buffers(child) -- nil children are skipped
  end
  if #children <= 1 then
    return children[1]
  end
  return { node[1], children }
end

local function snapshot()
  local tab = vim.api.nvim_get_current_tabpage()
  snapshots[tab] = to_buffers(vim.fn.winlayout())
end

-- Close the current tab, snapshotting right before so layout changes that
-- fire none of the autocmds below (e.g. <C-w>H) are still captured.
local function close_tab()
  if #vim.api.nvim_list_tabpages() == 1 then
    return vim.notify("Only one tab")
  end
  snapshot()
  vim.cmd.tabclose()
end

-- Rebuild `node` inside the CURRENT window (a fresh tab starts with one).
--   leaf -> show its buffer here (skipped if it was wiped, e.g. a closed
--           terminal or neo-tree; the window then keeps the scratch buffer)
--   row  -> one window per child, side by side; col -> stacked
--
-- All sibling windows are created BEFORE recursing: each split is made from
-- the previous sibling, so they line up in order. Recursing into child 1
-- first would split child 1 internally, and the split for child 2 would then
-- land inside child 1's area instead of next to it.
local function build(node)
  if node[1] == "leaf" then
    if vim.api.nvim_buf_is_valid(node[2]) then
      vim.api.nvim_win_set_buf(0, node[2])
    end
    return
  end

  local split = node[1] == "row" and "rightbelow vsplit" or "rightbelow split"
  local wins = { vim.api.nvim_get_current_win() }
  for i = 2, #node[2] do
    vim.cmd(split) -- from the previous sibling, so the new one goes after it
    wins[i] = vim.api.nvim_get_current_win()
  end
  for i, child in ipairs(node[2]) do
    vim.api.nvim_set_current_win(wins[i])
    build(child)
  end
  vim.api.nvim_set_current_win(wins[1])
end

function M.reopen()
  local layout = table.remove(closed)
  if not layout then
    vim.notify("No closed tab to reopen")
    return
  end
  vim.cmd.tabnew()
  local scratch = vim.api.nvim_get_current_buf() -- the [No Name] tabnew made
  build(layout)
  vim.cmd("wincmd =") -- sizes aren't saved; share the space evenly
  -- Drop the [No Name] buffer only if no window shows it: deleting a
  -- displayed buffer CLOSES its windows (and could close the reopened tab).
  if vim.api.nvim_buf_is_valid(scratch) and vim.fn.bufwinid(scratch) == -1 then
    pcall(vim.api.nvim_buf_delete, scratch, {})
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("config_tabs", { clear = true })
  -- Keep the snapshot current. NOT TabLeave: :tabclose closes the tab's
  -- windows one at a time and fires TabLeave after the first is already gone,
  -- which would overwrite the full layout with a single window. None of these
  -- events fire mid-close, so the snapshot keeps the last complete layout.
  vim.api.nvim_create_autocmd({ "WinNew", "WinEnter", "BufWinEnter" }, {
    group = group,
    callback = snapshot,
  })
  vim.api.nvim_create_autocmd("TabClosed", {
    group = group,
    callback = function()
      for tab, layout in pairs(snapshots) do
        if not vim.api.nvim_tabpage_is_valid(tab) then
          closed[#closed + 1] = layout
          if #closed > MAX_CLOSED then
            table.remove(closed, 1) -- forget the oldest
          end
          snapshots[tab] = nil
        end
      end
    end,
  })

  local map = vim.keymap.set
  map("n", "<leader><tab><tab>", "<cmd>tabnew<cr>", { desc = "New tab" })
  map("n", "<leader><tab>]", "<cmd>tabnext<cr>", { desc = "Next tab" })
  map("n", "<leader><tab>[", "<cmd>tabprevious<cr>", { desc = "Previous tab" })
  map("n", "<leader><tab>l", "g<Tab>", { desc = "Last used tab" })
  map("n", "<leader><tab>d", close_tab, { desc = "Close tab" })
  map("n", "<leader><tab>o", "<cmd>tabonly<cr>", { desc = "Close other tabs" })
  map("n", "<leader><tab>u", M.reopen, { desc = "Reopen closed tab" })
  map("n", "<leader><tab>m", "<C-w>T", { desc = "Move window to new tab" })
  map("n", "<leader><tab>r", function()
    vim.ui.input({ prompt = "Tab name: " }, function(name)
      if name and name ~= "" then
        -- Set the tab var bufferline reads directly: :BufferLineTabRename
        -- treats a leading number as a tab index ("2 api" -> "api").
        vim.t.name = name
        pcall(function() require("bufferline.ui").refresh() end)
      end
    end)
  end, { desc = "Rename tab" })
end

return M
