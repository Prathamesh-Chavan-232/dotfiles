-- Neogit: full magit-style git UI. Uses codediff for diffs.
--
-- setup() is deferred to first use: it validates Neogit's whole config and
-- costs ~650 ms of startup. Every entry point runs ensure_setup() first:
--   neogit.open()    <- <leader>gg, :Neogit
--   neogit.action()  <- :NeogitLogCurrent, and plugins calling Neogit actions
--   :NeogitCommit    <- builds its buffer directly, so it is redefined below
-- Otherwise they'd run with no highlights/signs, or (open) with DEFAULTS,
-- losing the mappings below. Requiring the module itself is cheap.
return {
  "NeogitOrg/neogit",
  dependencies = { "nvim-lua/plenary.nvim", "esmuellert/codediff.nvim", "folke/snacks.nvim" },
  config = function()
    local neogit = require("neogit")

    local did_setup = false
    local function ensure_setup()
      if did_setup then
        return
      end
      did_setup = true
      neogit.setup({
        integrations = { codediff = true, snacks = true },
        diff_viewer = "codediff",
        -- Free `l` and `$` for cursor movement in the status buffer. Neogit's
        -- log popup and command history move to `gl` / `g$` (both unused).
        mappings = {
          popup = { ["l"] = false, ["gl"] = "LogPopup" },
          status = { ["$"] = false, ["g$"] = "CommandHistory" },
        },
      })
    end

    for _, name in ipairs({ "open", "action" }) do
      local original = neogit[name]
      neogit[name] = function(...)
        ensure_setup()
        return original(...)
      end
    end

    -- Neogit's plugin/ file defines :NeogitCommit AFTER this config runs
    -- (vim.pack sources plugin/ files later in startup), so redefine it once
    -- startup is done.
    vim.api.nvim_create_autocmd("VimEnter", {
      once = true,
      callback = function()
        vim.api.nvim_create_user_command("NeogitCommit", function(args)
          ensure_setup()
          require("neogit.buffers.commit_view").new(args.fargs[1] or "HEAD"):open()
        end, { nargs = "?", desc = "Open git commit view for specified commit, or HEAD" })
      end,
    })

    vim.keymap.set("n", "<leader>gg", function() neogit.open() end, { desc = "Neogit" })
  end,
}
