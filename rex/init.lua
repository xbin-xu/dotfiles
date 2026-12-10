-- Rex configuration: `rex config check` and `rex keymap`.

local nvim_data = os.getenv("LOCALAPPDATA")
  .. "/nvim-data/lazy/vim-rex-navigator/rex/?.lua;"
package.path = nvim_data .. package.path

require("keys")
require("vim-rex-navigator").setup({
  close = false,
  focus_wrap = false,
  resize_amount = 5,
  focus_left = "ctrl+h",
  focus_down = "ctrl+j",
  focus_up = "ctrl+k",
  focus_right = "ctrl+l",
  move_left = "ctrl+shift+h",
  move_down = "ctrl+shift+j",
  move_up = "ctrl+shift+k",
  move_right = "ctrl+shift+l",
  resize_left = "ctrl+alt+h",
  resize_down = "ctrl+alt+j",
  resize_up = "ctrl+alt+k",
  resize_right = "ctrl+alt+l",
})
