return {
  -- markdown preview
  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    init = function()
      if vim.env.REX_BLOCK and vim.fn.executable("rex") == 1 then
        vim.g.mkdp_browserfunc = "RexMkdpOpenBrowser"
        vim.cmd([[
          function! RexMkdpOpenBrowser(url) abort
            call jobstart(['rex', 'open', a:url])
          endfunction
        ]])
      end
    end,
    -- Install without yarn or npm
    build = function()
      require("lazy").load({ plugins = { "markdown-preview.nvim" } })
      local need_restore = vim.fn.has("win32") == 1 and vim.o.shell ~= "cmd.exe"
      if need_restore then
        local saved_shell = vim.o.shell
        vim.o.shell = "cmd.exe"
        vim.fn["mkdp#util#install"]()
        vim.o.shell = saved_shell
      else
        vim.fn["mkdp#util#install"]()
      end
    end,
    -- Install with yarn or npm
    -- build = "cd app && npm install",
    -- init = function()
    --   vim.g.mkdp_filetypes = { "markdown" }
    -- end,
  },

  {
    "mzlogin/vim-markdown-toc",
    ft = { "markdown" },
    config = function() end,
  },

  {
    "dhruvasagar/vim-table-mode",
    keys = {
      { "<leader>tm", ft = "markdown", "<cmd>TableModeToggle<cr>", desc = "Toggle Markdown Table Mode" },
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.nvim' }, -- if you use the mini.nvim suite
    dependencies = { "nvim-treesitter/nvim-treesitter", "nvim-mini/mini.icons" }, -- if you use standalone mini plugins
    -- dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-tree/nvim-web-devicons' }, -- if you prefer nvim-web-devicons

    ---@module 'render-markdown'
    ---@type render.md.UserConfig
    opts = {
      enabled = false,
    },
  },
}
