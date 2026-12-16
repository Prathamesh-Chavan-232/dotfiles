-- LSP via Neovim's native vim.lsp.config/enable API (0.11+), mason for installs,
-- nvim-lspconfig for default server configs. priority 80 (after blink.cmp).
return {
  "neovim/nvim-lspconfig",
  dependencies = {
    "mason-org/mason.nvim",
    "mason-org/mason-lspconfig.nvim",
    "b0o/SchemaStore.nvim",
    "WhoIsSethDaniel/mason-tool-installer.nvim",
  },
  priority = 80,
  config = function()
    require("mason").setup({ ui = { border = "rounded" } })

    -- Non-LSP tools (formatters). mason-lspconfig below only installs
    -- servers; without these, conform silently fell back to LSP formatting.
    -- Installed once on start, never auto-updated.
    require("mason-tool-installer").setup({
      ensure_installed = { "stylua", "prettierd", "prettier", "shfmt" },
      auto_update = false,
      run_on_start = true,
    })

    -- blink.cmp capabilities for every server, plus file-rename support:
    -- Neovim advertises willRename/didRename = false by default, so servers
    -- may skip import updates when neo-tree/oil/<leader>cR rename a file.
    vim.lsp.config("*", {
      capabilities = require("blink.cmp").get_lsp_capabilities({
        workspace = { fileOperations = { didRename = true, willRename = true } },
      }),
    })

    vim.lsp.config("lua_ls", {
      settings = {
        Lua = {
          workspace = { checkThirdParty = false },
          completion = { callSnippet = "Replace" },
          diagnostics = { globals = { "vim" } },
          hint = { enable = true },
        },
      },
    })

    vim.lsp.config("vtsls", {
      settings = {
        vtsls = {
          autoUseWorkspaceTsdk = true, -- the project's TypeScript, not vtsls' bundled one
          experimental = { maxInlayHintLength = 30 },
        },
        typescript = {
          updateImportsOnFileMove = { enabled = "always" }, -- no prompt on moves

          inlayHints = {
            parameterNames = { enabled = "literals" },
            variableTypes = { enabled = false },
            propertyDeclarationTypes = { enabled = true },
            functionLikeReturnTypes = { enabled = true },
          },
        },
      },
    })

    -- Python: basedpyright for types/navigation, ruff for lint + quick fixes.
    -- Both offer hover; let basedpyright's (richer) win.
    vim.lsp.config("ruff", {
      on_attach = function(client) client.server_capabilities.hoverProvider = false end,
    })

    -- JSON / YAML schemas from SchemaStore.
    vim.lsp.config("jsonls", {
      settings = { json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } } },
    })
    vim.lsp.config("yamlls", {
      settings = { yaml = { schemaStore = { enable = false, url = "" }, schemas = require("schemastore").yaml.schemas() } },
    })

    require("mason-lspconfig").setup({
      ensure_installed = {
        "vtsls",
        "eslint",
        "lua_ls",
        "html",
        "cssls",
        "tailwindcss",
        "jsonls",
        "yamlls",
        "emmet_language_server",
        "basedpyright",
        "ruff", -- also provides the `ruff` binary conform's ruff_format uses
      },
      automatic_enable = true,
    })

    vim.diagnostic.config({
      virtual_text = { spacing = 2, source = "if_many" },
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = " ",
          [vim.diagnostic.severity.WARN] = " ",
          [vim.diagnostic.severity.HINT] = " ",
          [vim.diagnostic.severity.INFO] = " ",
        },
      },
      underline = true,
      update_in_insert = false,
      severity_sort = true,
      float = { border = "rounded", source = true },
    })

    vim.api.nvim_create_autocmd("LspAttach", {
      group = vim.api.nvim_create_augroup("config_lsp_attach", { clear = true }),
      callback = function(event)
        local buf = event.buf
        local P = Snacks.picker
        -- nowait: 0.11+ has built-in grr/grn/gra/gri/grt, so a plain `gr`
        -- would otherwise wait 'timeoutlen' to see if one is being typed.
        local function nmap(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = "LSP: " .. desc, nowait = true })
        end

        nmap("gd", function() P.lsp_definitions() end, "Goto definition")
        nmap("gD", vim.lsp.buf.declaration, "Goto declaration")
        nmap("gr", function() P.lsp_references() end, "References")
        nmap("gi", function() P.lsp_implementations() end, "Goto implementation")
        nmap("gy", function() P.lsp_type_definitions() end, "Goto type definition")
        nmap("K", vim.lsp.buf.hover, "Hover")
        nmap("<leader>rn", vim.lsp.buf.rename, "Rename")
        nmap("<leader>cR", function() Snacks.rename.rename_file() end, "Rename file (update imports)")
        nmap("<leader>cl", function() P.lsp_config() end, "LSP info")
        -- TypeScript: jump to the real source instead of the .d.ts type
        -- declaration (vtsls command). Other languages: implementation.
        nmap("gI", function()
          local ts = vim.lsp.get_clients({ bufnr = buf, name = "vtsls" })[1]
          if not ts then
            return P.lsp_implementations()
          end
          local params = vim.lsp.util.make_position_params(0, ts.offset_encoding)
          ts:exec_cmd({
            title = "Go to source definition",
            command = "typescript.goToSourceDefinition",
            arguments = { params.textDocument.uri, params.position },
          }, { bufnr = buf }, function(err, result)
            if err then
              return vim.notify("Source definition: " .. err.message, vim.log.levels.ERROR)
            end
            if not result or #result == 0 then
              return vim.notify("No source definition found")
            end
            vim.lsp.util.show_document(result[1], ts.offset_encoding, { focus = true })
          end)
        end, "Goto source definition")
        nmap("<leader>ca", vim.lsp.buf.code_action, "Code action")
        nmap("<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
        nmap("[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Prev diagnostic")
        nmap("]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")

        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if client and client:supports_method("textDocument/inlayHint") then
          nmap("<leader>uh", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
          end, "Toggle inlay hints")
        end
      end,
    })
  end,
}
