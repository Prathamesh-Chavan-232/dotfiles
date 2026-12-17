-- Statusline: one global bar, layout after craftzdog's (style stays "auto").
--   a mode | b branch | c [root] icon path        x ●rec diagnostics diff | y progress | z line:col
return {
  "nvim-lualine/lualine.nvim",
  config = function()
    -- Project root name, shown only when it differs from cwd (e.g. you opened
    -- nvim in ~/projects and are editing ~/projects/api/src/x.ts -> "api").
    -- vim.fs.root() walks the disk, and lualine redraws on every cursor
    -- move, so cache per (file, cwd) -- a :cd changes the answer.
    local markers = { ".git", "package.json", "Makefile", "Cargo.toml", "go.mod", "pyproject.toml" }
    local root_cache = {}
    local function root_name()
      local key = vim.api.nvim_buf_get_name(0) .. "\0" .. vim.fn.getcwd()
      if root_cache[key] == nil then
        local root = vim.fs.root(0, markers)
        local same = not root or vim.fs.normalize(root) == vim.fs.normalize(vim.fn.getcwd())
        root_cache[key] = same and "" or ("󱉭 " .. vim.fs.basename(root))
      end
      return root_cache[key]
    end

    -- cmdheight=0 hides Neovim's own "recording @q", so show it here.
    local function recording()
      local reg = vim.fn.reg_recording()
      return reg ~= "" and ("󰑋 @" .. reg) or ""
    end

    require("lualine").setup({
      options = {
        theme = "auto",
        globalstatus = true,
        section_separators = "",
        component_separators = "",
        disabled_filetypes = { statusline = { "alpha" } },
        -- Redraw immediately on macro start/stop instead of waiting for the
        -- refresh timer. The full default list is repeated because a list
        -- passed here REPLACES the default list (vim.tbl_deep_extend on 0.12
        -- doesn't merge lists), so listing only the two new events would drop
        -- all the defaults.
        refresh = {
          events = {
            "WinEnter", "BufEnter", "BufWritePost", "SessionLoadPost", "FileChangedShellPost",
            "VimResized", "Filetype", "CursorMoved", "CursorMovedI", "ModeChanged",
            "RecordingEnter", "RecordingLeave",
          },
        },
      },
      sections = {
        lualine_a = { "mode" },
        -- Default b was branch+diff+diagnostics; diagnostics/diff live in x
        -- now, which is what previously showed diagnostics twice.
        lualine_b = { "branch" },
        lualine_c = {
          { root_name, color = "Special" },
          { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
          { "filename", path = 1, symbols = { modified = " ●", readonly = " 󰌾" } },
        },
        lualine_x = {
          { recording, color = "DiagnosticError" },
          "searchcount", -- [3/10]; cmdheight=0 hides Neovim's own
          "diagnostics",
          {
            "diff",
            -- gitsigns already tracks the hunks; reuse its counts.
            source = function()
              local g = vim.b.gitsigns_status_dict
              if g then
                return { added = g.added, modified = g.changed, removed = g.removed }
              end
            end,
          },
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
    })
  end,
}
