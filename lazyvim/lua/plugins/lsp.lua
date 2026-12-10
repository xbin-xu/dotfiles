return {
  require("plugins.lang.cmake"),
  require("plugins.lang.shell"),
  require("plugins.lang.markdown"),
  {
    "neovim/nvim-lspconfig",
    opts = {
      inlay_hints = { enabled = false },
      servers = {
        ["*"] = {
          -- stylua: ignore
          keys = {
            { "<leader>ci", function() Snacks.picker.lsp_incoming_calls() end, desc = "Incoming calls", has = "callHierarchy" },
            { "<leader>co", function() Snacks.picker.lsp_outgoing_calls() end, desc = "Outgoing calls", has = "callHierarchy" },
          },
        },
        vimls = {},
      },
    },
  },
}
