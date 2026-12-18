-- Database client: vim-dadbod (query engine) + dadbod-ui (sidebar of
-- connections / tables / saved queries) + dadbod-completion (table/column
-- completion in SQL buffers, wired into blink in plugins/blink.lua).
--
-- dadbod shells out to the real CLI for each adapter, so the client must be on
-- $PATH: psql (postgres), sqlite3, mariadb/mysql, ... (manifest.sh: PSQL,
-- SQLITE, MARIADB_CLIENT).
--
-- Connections come from three places, all merged in the DBUI sidebar:
--   1. :DBUIAddConnection  -> saved to <data>/db_ui/connections.json
--   2. vim.g.dbs           -> $DATABASE_URL, via load_project_dbs() below
--   3. $DBUI_URL / $DBUI_NAME env vars (read by dadbod-ui itself)
-- URL format: postgres://user:pass@host:5432/db, sqlite:path/to.db,
-- mysql://user@host/db. Keep passwords out of this repo.
return {
  "kristijanhusak/vim-dadbod-ui",
  dependencies = { "tpope/vim-dadbod", "kristijanhusak/vim-dadbod-completion" },
  config = function()
    vim.g.db_ui_use_nerd_fonts = 1
    vim.g.db_ui_show_database_icon = 1
    vim.g.db_ui_save_location = vim.fn.stdpath("data") .. "/db_ui"
    vim.g.db_ui_win_position = "left"
    vim.g.db_ui_winwidth = 35
    -- Run only on demand (<leader>S in a query buffer), never on :w.
    vim.g.db_ui_execute_on_save = 0
    vim.g.db_ui_auto_execute_table_helpers = 1
    -- Notifications go through snacks.notifier instead of DBUI's own popup.
    vim.g.db_ui_use_nvim_notify = 1

    -- $DATABASE_URL (the common app convention, e.g. via direnv) shows up in
    -- the sidebar named after the directory nvim was started in.
    local function load_project_dbs()
      local url = vim.env.DATABASE_URL
      if not url or url == "" then
        return
      end
      local name = vim.fn.fnamemodify(vim.fn.getcwd(), ":t")
      vim.g.dbs = { { name = name, url = url } }
    end
    load_project_dbs()

    local map = vim.keymap.set
    map("n", "<leader>Du", "<cmd>DBUIToggle<cr>", { desc = "DB UI toggle" })
    map("n", "<leader>Df", "<cmd>DBUIFindBuffer<cr>", { desc = "DB find buffer in UI" })
    map("n", "<leader>Da", "<cmd>DBUIAddConnection<cr>", { desc = "DB add connection" })
    map("n", "<leader>Dr", "<cmd>DBUIRenameBuffer<cr>", { desc = "DB rename query buffer" })
    map("n", "<leader>Dl", "<cmd>DBUILastQueryInfo<cr>", { desc = "DB last query info" })

    -- Query buffers: DBUI maps <leader>S (execute buffer / visual selection)
    -- and <leader>W (save query). Dadbod-completion needs omnifunc for
    -- non-blink fallbacks.
    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("user_dadbod", { clear = true }),
      pattern = { "sql", "mysql", "plsql" },
      callback = function()
        vim.bo.omnifunc = "vim_dadbod_completion#omni"
      end,
    })
  end,
}
