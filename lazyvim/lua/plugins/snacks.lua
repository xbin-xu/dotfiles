-- Pasting in place always fails upstream: `copy_file` errors on an existing
-- target, and `copy_dir` reports one error per entry. So a duplicate has to be
-- numbered instead: `foo.c` -> `foo_1.c`, `sub/` -> `sub_1/`.

-- Windows paths are case insensitive.
local win = vim.fn.has("win32") == 1

---@param path string
---@return string
local function norm(path)
  path = vim.fs.normalize(path)
  return win and path:lower() or path
end

---@param child string
---@param parent string
---@return boolean
local function is_inside(child, parent)
  child, parent = norm(child), norm(parent)
  return child == parent or child:sub(1, #parent + 1) == parent .. "/"
end

---@param dir string
---@param from string
---@return string # a path that does not exist yet
local function copy_target(dir, from)
  local name = vim.fs.basename((from:gsub("[/\\]+$", "")))
  local stem, ext = name:match("^(.*)(%.[^./]+)$")
  if not stem or stem == "" or vim.fn.isdirectory(from) == 1 then
    stem, ext = name, ""
  end
  local target = vim.fs.joinpath(dir, name)
  -- A directory copied into itself must not reuse its own name.
  if norm(dir) == norm(from) or vim.uv.fs_stat(target) then
    local n = 0
    repeat
      n = n + 1
      target = vim.fs.joinpath(dir, ("%s_%d%s"):format(stem, n, ext))
    until not vim.uv.fs_stat(target)
  end
  return target
end

---@param from string
---@param to string
local function copy_tree(from, to)
  if vim.fn.isdirectory(from) == 0 then
    Snacks.picker.util.copy_file(from, to)
    return
  end
  -- Entries must be listed before the target exists, otherwise `A` -> `A/A_1`
  -- sees `A_1` as an entry and recurses forever.
  local entries = {}
  for name in vim.fs.dir(from, { follow = false }) do
    entries[#entries + 1] = name
  end
  vim.fn.mkdir(to, "p")
  for _, name in ipairs(entries) do
    copy_tree(vim.fs.joinpath(from, name), vim.fs.joinpath(to, name))
  end
end

-- Snacks' own `unique_file` transform is case sensitive, so on Windows the same
-- repo shows up once per casing it was opened with.
---@type snacks.picker.transform
local function unique_project(item, ctx)
  local path = item.file and item.file:lower()
  if not path then
    return
  end
  ctx.meta.seen = ctx.meta.seen or {} ---@type table<string, boolean>
  if ctx.meta.seen[path] then
    return false
  end
  ctx.meta.seen[path] = true
end

return {
  {
    "folke/snacks.nvim",
    ---@type snacks.Config
    opts = {
      -- terminal = {
      --   auto_insert = false,
      -- },
      picker = {
        win = {
          input = {
            keys = {
              ["<C-n>"] = { "history_forward", mode = { "i", "n" } },
              ["<C-p>"] = { "history_back", mode = { "i", "n" } },
              -- ["<c-x>"] = { "edit_vsplit", mode = { "i", "n" } },
              ["<C-v>"] = { "edit_split", mode = { "n" } },
              ["-"] = { "edit_split", mode = { "n" } },
              ["|"] = { "edit_vsplit", mode = { "n" } },
            },
          },
        },
        sources = {
          explorer = {
            auto_close = true,
            hidden = true,
            watch = false,
            actions = {
              -- Upstream keeps only `filereadable()` entries, which is 0 for
              -- directories, and refuses collisions; this makes `y` + `p`
              -- duplicate a file or a directory in place.
              ---@param picker snacks.Picker
              explorer_paste = function(picker)
                local register = vim.v.register or "+"
                local paths = vim.tbl_filter(function(path)
                  return vim.uv.fs_stat(path) ~= nil
                end, vim.split(vim.fn.getreg(register) or "", "\n", { plain = true, trimempty = true }))
                if #paths == 0 then
                  return Snacks.notify.warn(("The `%s` register does not contain any files"):format(register))
                end
                local tree = require("snacks.explorer.tree")
                local actions = require("snacks.explorer.actions")
                -- An expanded directory under the cursor means "into it", a
                -- collapsed one "next to it" -- the rule upstream's
                -- `explorer_close` uses. The tree node wins over the item
                -- snapshot, which can lag behind the tree.
                local dir = picker:dir()
                local item = picker:current()
                local node = tree:node(dir)
                if vim.fn.isdirectory(dir) == 1 and not ((node and node.open) or (item and item.open)) then
                  dir = vim.fs.dirname(dir)
                end
                ---@type string
                local dest
                for _, from in ipairs(paths) do
                  -- Only a direct child of the source is safe: anything deeper
                  -- would be copied into its own output.
                  local into = dir
                  if is_inside(dir, from) and dir ~= from then
                    into = vim.fs.dirname(from)
                  end
                  dest = copy_target(into, from)
                  copy_tree(from, dest)
                  tree:refresh(into)
                end
                -- `refresh` must be forced: otherwise `update` falls back to
                -- `reveal`, which does nothing for a path that is not in the
                -- list yet -- and a new directory never is.
                actions.update(picker, { target = dest, refresh = true })
              end,
            },
            win = {
              list = {
                keys = {
                  -- ["o"] = "explorer_open", -- open with system application
                  ["o"] = "confirm",
                  ["O"] = {
                    "O",
                    function()
                      local picker = Snacks.picker.get({ source = "explorer" })[1]
                      local item = picker and picker:current()
                      if not item or not item.file then
                        return
                      end
                      local path = item.file:gsub("/", "\\")
                      local arg = item.dir and path or "/select," .. path
                      vim.fn.jobstart({ "cmd.exe", "/c", "start", "", "explorer.exe", arg }, { detach = true })
                    end,
                    desc = "open_explorer",
                  },
                  ["-"] = { "edit_split", mode = { "i", "n" } },
                  ["|"] = { "edit_vsplit", mode = { "i", "n" } },
                },
              },
            },
          },
          files = {
            hidden = true,
          },
          grep = {
            hidden = false,
          },
          projects = win and { transform = unique_project } or {},
        },
      },
    },
  },
}
