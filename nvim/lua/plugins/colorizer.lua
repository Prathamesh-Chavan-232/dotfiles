-- Highlight color codes (#rrggbb, css colors, tailwind) inline.
--
-- colorizer turns off Neovim's own LSP document colors in the buffers it
-- handles (display.disable_document_color defaults to true), so colors are
-- never painted twice -- colorizer is the only painter.
return {
  "NvChad/nvim-colorizer.lua",
  config = function()
    require("colorizer").setup({
      user_default_options = {
        css = true,
        names = false,
        -- "both": built-in Tailwind palette everywhere, plus colors reported
        -- by the tailwindcss language server, so custom theme colors from
        -- the project's Tailwind config get painted too.
        tailwind = "both",
      },
    })
  end,
}
