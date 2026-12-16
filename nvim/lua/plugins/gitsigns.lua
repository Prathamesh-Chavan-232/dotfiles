-- gitsigns: inline hunks, stage/reset, blame.
return {
  "lewis6991/gitsigns.nvim",
  config = function()
    -- Open this file as it was in the commit that last touched the cursor
    -- line, in a new tab, on that line's original position.
    local function open_at_line_commit()
      -- Real path: files opened via stow links (~/.config/nvim/...) are
      -- "outside repository" to git.
      local name = vim.api.nvim_buf_get_name(0)
      local file = vim.uv.fs_realpath(name) or name
      local lnum = vim.api.nvim_win_get_cursor(0)[1]
      -- --porcelain line 1: "<sha> <orig_line> <final_line> [<count>]"
      local out = vim.fn.systemlist({ "git", "-C", vim.fs.dirname(file), "blame", "--porcelain", "-L", lnum .. "," .. lnum, "--", file })
      local sha, orig = (out[1] or ""):match("^(%x+) (%d+)")
      if vim.v.shell_error ~= 0 or not sha then
        return vim.notify("git blame failed: " .. (out[1] or "not a git file"), vim.log.levels.WARN)
      end
      if sha:match("^0+$") then
        return vim.notify("This line isn't committed yet")
      end
      vim.cmd("tab split")
      require("gitsigns").show(sha, function()
        pcall(vim.api.nvim_win_set_cursor, 0, { tonumber(orig), 0 })
        vim.cmd("normal! zz")
      end)
    end

    require("gitsigns").setup({
      on_attach = function(buf)
        local gs = require("gitsigns")
        local function map(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = "Git: " .. desc })
        end
        map("]h", function() gs.nav_hunk("next") end, "Next hunk")
        map("[h", function() gs.nav_hunk("prev") end, "Prev hunk")
        map("<leader>hs", gs.stage_hunk, "Stage/unstage hunk")
        map("<leader>hS", gs.stage_buffer, "Stage buffer")
        map("<leader>hr", gs.reset_hunk, "Reset hunk")
        map("<leader>hp", gs.preview_hunk, "Preview hunk")
        map("<leader>hi", gs.preview_hunk_inline, "Preview hunk inline")
        -- "Overlay": tint changed lines and highlight the changed words.
        map("<leader>hw", function()
          gs.toggle_linehl()
          gs.toggle_word_diff()
        end, "Toggle diff overlay")
        map("<leader>hb", function() gs.blame_line({ full = true }) end, "Blame line")
        map("<leader>hB", gs.blame, "Blame buffer")
        map("<leader>hd", gs.diffthis, "Diff this")
        map("<leader>ht", gs.toggle_current_line_blame, "Toggle line blame")
        map("<leader>go", open_at_line_commit, "Open file at line's commit")
      end,
    })
  end,
}
