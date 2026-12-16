-- Buffer tabs, styled like craftzdog's tabline: Chrome-style trapezoids on a
-- transparent row. Buffers on the left (active = the theme's main accent),
-- tab pages on the right (active = a second accent), so they never look alike.
--
-- Colors come from the active theme's highlight groups, not a fixed palette,
-- so this follows Themery. bufferline calls `highlights` again on every
-- ColorScheme, which re-reads them.
return {
  "akinsho/bufferline.nvim",
  config = function()
    -- The "slope" style draws its edges in the GAP color on the tab's
    -- background, which needs a solid row and breaks with transparency.
    -- Swap in the complementary glyphs (lower-left / lower-right triangle) so
    -- each edge is drawn in the TAB color on a transparent gap instead, like
    -- craftzdog's. Keeping the "slope" name keeps bufferline's per-state
    -- separator highlights. [1] = right edge, [2] = left edge.
    require("bufferline.constants").sep_chars.slope = { "\u{e0b8}", "\u{e0ba}" }

    local function color(group, attr)
      local v = vim.api.nvim_get_hl(0, { name = group, link = false })[attr]
      return v and ("#%06x"):format(v) or nil
    end

    local function highlights(defaults)
      local gap = color("Normal", "bg") or "NONE" -- NONE when transparent
      local dark = color("Normal", "bg") or "#1c1c1c" -- text on accents
      local idle = color("CursorLine", "bg") or color("StatusLine", "bg") or "#303030"
      -- Function = the theme's primary accent (same as lualine's NORMAL block
      -- in 8 of 9 themes); Statement is a second accent that differs from it
      -- in every theme. Diagnostic colors were yellow/cyan everywhere.
      local buf_accent = color("Function", "fg") or "#5f87d7"
      local tab_accent = color("Statement", "fg") or "#af87d7"

      local hl = vim.deepcopy(defaults.highlights)
      for name, def in pairs(hl) do
        local selected = name:find("_selected$") ~= nil
        local bg = selected and buf_accent or idle
        if name:find("^tab") then
          bg = selected and tab_accent or idle
        end

        if name:find("separator") then
          -- Edge glyph: tab color on the gap.
          def.fg, def.bg = bg, gap
        elseif name == "fill" or name:find("^offset") or name:find("^group") or name == "trunc_marker" then
          def.bg = gap
        else
          def.bg = bg
          if selected then
            def.fg, def.bold, def.italic = dark, true, false
          elseif name == "background" or name == "tab" then
            def.fg = color("Comment", "fg")
          end
        end
        def.sp, def.underline = nil, nil -- no underline indicator
      end
      return hl
    end

    require("bufferline").setup({
      options = {
        separator_style = "slope",
        diagnostics = "nvim_lsp",
        offsets = { { filetype = "neo-tree", text = "Explorer", separator = true } },
        show_buffer_close_icons = false,
        show_close_icon = false,
        show_tab_indicators = true, -- tab pages on the right once there are 2+
      },
      highlights = highlights,
    })
  end,
}
