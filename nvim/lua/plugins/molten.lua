-- Run notebook cells against a Jupyter kernel and show outputs inline.
--
-- molten-nvim is a Python *remote plugin*: it needs the python3 host from
-- config/options.lua (~/.local/share/nvim/molten-venv with pynvim +
-- jupyter_client + nbformat) and `:UpdateRemotePlugins` after install.
-- image.nvim draws plots via the kitty graphics protocol (WezTerm needs
-- enable_kitty_graphics; tmux needs allow-passthrough) and shells out to the
-- ImageMagick CLI, so no luarocks are needed (vim.pack can't install them).
--
-- Pairs with jupytext.lua: notebooks open as markdown, cells are ```python
-- fences, and on open/save the outputs are imported from/exported to the
-- .ipynb.
return {
  {
    "3rd/image.nvim",
    priority = 60, -- before molten picks its image provider
    config = function()
      -- Partial opts: setup() deep-merges them over image.nvim's defaults.
      ---@diagnostic disable-next-line: missing-fields
      require("image").setup({
        backend = "kitty",
        processor = "magick_cli",
        max_width = 100,
        max_height = 12,
        max_height_window_percentage = math.huge,
        max_width_window_percentage = math.huge,
        window_overlap_clear_enabled = true,
        window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
      })
    end,
  },
  {
    "benlubas/molten-nvim",
    build = ":UpdateRemotePlugins",
    config = function()
      vim.g.molten_image_provider = "image.nvim"
      vim.g.molten_output_win_max_height = 20
      vim.g.molten_auto_open_output = false -- float only on <leader>jo
      vim.g.molten_wrap_output = true
      vim.g.molten_virt_text_output = true -- short outputs as virtual lines
      vim.g.molten_virt_lines_off_by_1 = true -- put them below the closing ```

      -- Returns the 1-indexed first/last lines of the code INSIDE the fenced
      -- block under the cursor, or nil when the cursor isn't in one.
      local function cell_range()
        local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
        local cur = vim.fn.line(".")
        -- Walk up to the opening fence (```python). Hitting a bare ``` first
        -- means we're between cells; the cursor's own line is exempt so a
        -- cursor on the closing fence still counts as inside.
        local open
        for i = cur, 1, -1 do
          if lines[i]:match("^```%s*%S") then
            open = i
            break
          elseif lines[i]:match("^```%s*$") and i ~= cur then
            return nil
          end
        end
        if not open then
          return nil
        end
        for i = open + 1, #lines do
          if lines[i]:match("^```%s*$") then
            if i - 1 < open + 1 then
              return nil -- empty cell
            end
            return open + 1, i - 1
          end
        end
      end

      local function map(lhs, rhs, desc, mode)
        vim.keymap.set(mode or "n", lhs, rhs, { silent = true, desc = "Molten: " .. desc })
      end
      map("<leader>ji", "<cmd>MoltenInit<cr>", "init kernel")
      map("<leader>jc", function()
        local s, e = cell_range()
        if not s then
          return vim.notify("Not inside a code cell", vim.log.levels.WARN)
        end
        vim.fn.MoltenEvaluateRange(s, e)
      end, "run cell")
      map("<leader>jl", "<cmd>MoltenEvaluateLine<cr>", "run line")
      map("<leader>jr", "<cmd>MoltenReevaluateCell<cr>", "re-run cell")
      map("<leader>jv", ":<C-u>MoltenEvaluateVisual<cr>gv<esc>", "run selection", "v")
      map("<leader>jo", "<cmd>noautocmd MoltenEnterOutput<cr>", "open output")
      map("<leader>jh", "<cmd>MoltenHideOutput<cr>", "hide output")
      map("<leader>jd", "<cmd>MoltenDelete<cr>", "delete cell")
      map("<leader>jx", "<cmd>MoltenInterrupt<cr>", "interrupt kernel")

      -- On opening an .ipynb: start the kernel named in its metadata (falling
      -- back to the active venv's name), then pull the saved outputs in.
      -- Adapted from molten-nvim's docs/Notebook-Setup.md.
      local group = vim.api.nvim_create_augroup("config_molten", { clear = true })
      local function init_notebook(ev)
        vim.schedule(function()
          local ok, kernels = pcall(vim.fn.MoltenAvailableKernels)
          if not ok then
            return -- remote plugin not registered yet (:UpdateRemotePlugins)
          end
          local kernel
          pcall(function()
            local f = assert(io.open(ev.file, "r"))
            kernel = vim.json.decode(f:read("a")).metadata.kernelspec.name
            f:close()
          end)
          if not vim.tbl_contains(kernels, kernel) then
            local venv = os.getenv("VIRTUAL_ENV") or os.getenv("CONDA_PREFIX")
            kernel = venv and venv:match("/.+/(.+)") or nil
          end
          if kernel and vim.tbl_contains(kernels, kernel) then
            vim.cmd("MoltenInit " .. kernel)
            pcall(vim.api.nvim_command, "MoltenImportOutput")
          end
        end)
      end
      vim.api.nvim_create_autocmd("BufAdd", { group = group, pattern = "*.ipynb", callback = init_notebook })
      -- BufAdd doesn't fire for files passed on the command line.
      vim.api.nvim_create_autocmd("BufEnter", {
        group = group,
        pattern = "*.ipynb",
        callback = function(ev)
          if vim.v.vim_did_enter ~= 1 then
            init_notebook(ev)
          end
        end,
      })
      -- Write outputs back into the notebook alongside jupytext's save.
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = group,
        pattern = "*.ipynb",
        callback = function()
          if require("molten.status").initialized() == "Molten" then
            pcall(vim.api.nvim_command, "MoltenExportOutput!")
          end
        end,
      })
    end,
  },
}
