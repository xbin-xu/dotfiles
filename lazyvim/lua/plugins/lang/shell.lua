local shellcheck = "shellcheck"
if vim.fn.has("win32") == 1 then
  local exe = vim.fn.stdpath("data") .. "/mason/packages/shellcheck/shellcheck.exe"
  if vim.fn.executable(exe) == 1 then
    shellcheck = exe
  end
end

return {
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      vim.list_extend(opts.ensure_installed, {
        "shellcheck",
      })
    end,
  },

  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        bashls = {
          settings = { bashIde = { shellcheckPath = shellcheck } },
        },
      },
    },
  },
}
