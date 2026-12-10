return {
  -- Tmux
  {
    "christoomey/vim-tmux-navigator",
    cond = function()
      return vim.env.TMUX ~= nil
    end,
    cmd = {
      "TmuxNavigateLeft",
      "TmuxNavigateDown",
      "TmuxNavigateUp",
      "TmuxNavigateRight",
      "TmuxNavigatePrevious",
      "TmuxNavigatorProcessList",
    },
    keys = {
      { "<c-h>", "<cmd><C-U>TmuxNavigateLeft<cr>" },
      { "<c-j>", "<cmd><C-U>TmuxNavigateDown<cr>" },
      { "<c-k>", "<cmd><C-U>TmuxNavigateUp<cr>" },
      { "<c-l>", "<cmd><C-U>TmuxNavigateRight<cr>" },
      { "<c-\\>", "<cmd><C-U>TmuxNavigatePrevious<cr>" },
    },
  },

  -- Herdr
  {
    "xbin-xu/herdr-splits.nvim",
    -- dir = "/path/to/herdr-splits.nvim",
    branch = "feat/windows-support",
    build = "make build",
    cond = vim.env.HERDR_ENV == "1",
    event = "VeryLazy",
    specs = {
      -- VeryLazy + Herdr 'host_cursor = "native"' may cause flicker:
      -- noice's vim.ui_attach() forces a late full redraw, and ConPTY can show
      -- intermediate states. Fix it by loading noice at startup, so the redraw
      -- happens early.
      { "folke/noice.nvim", lazy = false },
    },
    opts = {
      -- nvim
      at_edge = "stop", -- 'wrap' | 'stop' | 'split' | function
      move_cursor_same_row = false,
      -- t-mode nav in snacks terminals
      terminal_nav = { filetypes = { "snacks_terminal" } },
      -- herdr
      overwrite_conf = false,
      unzoom_on_nav = false,
      nav_at_edge = "wrap", -- 'wrap' | 'stop'
      most_recently_focused = true,
    },
    -- stylua: ignore
    keys = {
      { "<C-h>", function() require("herdr-splits").move_cursor_left() end, desc = "Navigate left" },
      { "<C-j>", function() require("herdr-splits").move_cursor_down() end, desc = "Navigate down" },
      { "<C-k>", function() require("herdr-splits").move_cursor_up() end, desc = "Navigate up" },
      { "<C-l>", function() require("herdr-splits").move_cursor_right() end, desc = "Navigate right" },
      -- { "<C-M-h>", function() require("herdr-splits").resize_left() end, desc = "Resize left" },
      -- { "<C-M-j>", function() require("herdr-splits").resize_down() end, desc = "Resize down" },
      -- { "<C-M-k>", function() require("herdr-splits").resize_up() end, desc = "Resize up" },
      -- { "<C-M-l>", function() require("herdr-splits").resize_right() end, desc = "Resize right" },
    },
  },
}
