return {
  {
    "mfussenegger/nvim-dap",
    -- stylua: ignore
    keys = {
      -- vscode like keymaps
      { "<F5>", function() require("dap").continue() end, desc = "Debug: continue" },
      { "<F10>", function() require("dap").step_over() end, desc = "Debug: step over" },
      { "<F11>", function() require("dap").step_into() end, desc = "Debug: step into" },
      { "<S-F11>", function() require("dap").step_out() end, desc = "Debug: step out" },
      { "<C-S-F5>", function() require("dap").run_last() end, desc = "Dabug: run last" },
      { "<S-F5>", function() require("dap").terminate() end, desc = "Dabug: terminate" },
    },
    dependencies = {
      "jedrzejboczar/nvim-dap-cortex-debug",
    },
  },

  -- Cortex-Debug
  {
    "jedrzejboczar/nvim-dap-cortex-debug",
    lazy = true,
    specs = {
      {
        "mason-org/mason.nvim",
        optional = true,
        opts = function(_, opts)
          vim.list_extend(opts.ensure_installed, {
            "cortex-debug",
          })
        end,
      },
    },
    config = true,
    opts = {
      debug = false, -- log debug messages
      -- path to cortex-debug extension, supports vim.fn.glob
      -- by default tries to guess: mason.nvim or VSCode extensions
      extension_path = nil,
      lib_extension = nil, -- shared libraries extension, tries auto-detecting, e.g. 'so' on unix
      node_path = "node", -- path to node.js executable
      dapui_rtt = true, -- register nvim-dap-ui RTT element
      -- make :DapLoadLaunchJSON register cortex-debug for C/C++, set false to disable
      dap_vscode_filetypes = { "c", "cpp" },
      rtt = {
        buftype = "Terminal", -- 'Terminal' or 'BufTerminal' for terminal buffer vs normal buffer
      },
    },
  },
}
