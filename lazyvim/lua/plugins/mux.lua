local dirs = { h = "left", j = "down", k = "up", l = "right" }

-- LazyVim's snacks term_nav only runs `wincmd`, so at the edge Rex never hears
-- about the chord; its maps come from Snacks' own terminal.win.keys, and floats
-- keep the chord for the program inside.
local function snacks_terminal_nav(_, opts)
  if vim.env.REX_BLOCK == nil then
    return opts
  end
  opts.terminal = opts.terminal or {}
  opts.terminal.win = opts.terminal.win or {}
  opts.terminal.win.keys = opts.terminal.win.keys or {}
  for key, dir in pairs(dirs) do
    opts.terminal.win.keys["nav_" .. key] = {
      "<C-" .. key .. ">",
      function(self)
        if self:is_floating() then
          return "<c-" .. key .. ">"
        end
        vim.schedule(function()
          require("vim-rex-navigator").focus(dir)
        end)
      end,
      desc = "Focus " .. dir,
      expr = true,
      mode = "t",
    }
  end
  return opts
end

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

  -- Rex
  {
    "pankrashin/vim-rex-navigator",
    cond = vim.env.REX_BLOCK ~= nil,
    event = "VeryLazy",
    -- lazy.nvim runs a function build in nvim's cwd, not the plugin dir, and only
    -- reports an error that is raised.
    build = function(plugin)
      local function env(name)
        return vim.env[name] ~= "" and vim.env[name] or nil
      end
      local base = env("APPDATA") or env("XDG_CONFIG_HOME") or ((vim.env.HOME or "") .. "/.config")
      local patch = base .. "/rex/vim-rex-navigator.patch"
      vim.fn.system({ "git", "-C", plugin.dir, "apply", "--reverse", "--check", patch })
      if vim.v.shell_error == 0 then
        return
      end
      local out = vim.fn.system({ "git", "-C", plugin.dir, "apply", patch })
      if vim.v.shell_error ~= 0 then
        error("vim-rex-navigator: failed to apply " .. patch .. ":\n" .. out)
      end
    end,
    opts = { focus = false, move = false, resize = false, close = false },
    specs = {
      { "snacks.nvim", optional = true, opts = snacks_terminal_nav },
    },
    config = function(_, opts)
      require("vim-rex-navigator").setup(opts)

      -- the patch keeps the Rex side's bindings; nvim hands the chord over only
      -- once nav.focus has nowhere left to move inside nvim.
      vim.schedule(function()
        for key, dir in pairs(dirs) do
          local lhs = "<C-" .. key .. ">"
          vim.keymap.set({ "n", "t" }, lhs, function()
            require("vim-rex-navigator").focus(dir)
          end, { desc = "Focus " .. dir })
          vim.keymap.set({ "n", "t" }, "<C-S-" .. key .. ">", function()
            require("vim-rex-navigator").move(dir)
          end, { desc = "Move " .. dir })
          vim.keymap.set({ "n", "t" }, "<C-M-" .. key .. ">", function()
            require("vim-rex-navigator").resize(dir)
          end, { desc = "Resize " .. dir })
        end
      end)
    end,
  },
}
