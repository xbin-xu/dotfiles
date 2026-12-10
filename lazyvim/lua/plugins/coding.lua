return {
  -- bookmark
  {
    "kshenoy/vim-signature",
    event = "VeryLazy",
  },

  -- scrollbar
  {
    "petertriho/nvim-scrollbar",
    event = "VeryLazy",
    opts = {},
  },

  -- comment
  {
    "folke/ts-comments.nvim",
    event = "VeryLazy",
    opts = {
      lang = {
        json = "// %s",
      },
    },
  },

  -- align
  {
    "nvim-mini/mini.align",
    event = "VeryLazy",
    opts = {},
  },

  -- surround
  {
    "nvim-mini/mini.surround",
    opts = {
      -- nvim-surround like keymaps
      mappings = {
        add = "ys", -- Add surrounding in Normal and Visual modes
        delete = "ds", -- Delete surrounding
        find = "gsf", -- Find surrounding (to the right)
        find_left = "gsF", -- Find surrounding (to the left)
        highlight = "gsh", -- Highlight surrounding
        replace = "cs", -- Replace surrounding
        update_n_lines = "gsn", -- Update `n_lines`
      },
    },
  },

  -- neogen
  {
    "danymat/neogen",
    config = true,
    opts = {
      languages = {
        c = {
          template = {
            annotation_convention = "doxygen",
          },
        },
      },
    },
  },
}
