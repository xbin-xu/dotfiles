-- mason (mason-core/installer/linker.lua) and npm's cmd-shim end their Windows
-- shims with
--   ... 2>NUL || title %COMSPEC% & "<target>" %*
-- and `title` calls SetConsoleTitle() on the console Nvim shares with its
-- children, so one spawned LSP renames the whole session. 'titlestring' cannot
-- repair that: Nvim only pushes the title when the option changes. Deleting the
-- statement beats rewriting LSP argv because `:!` and `:terminal` need it too.

local WIN = vim.fn.has("win32") == 1

-- .cmd files are case-insensitive
local TITLE_STMT = "||%s*[Tt][Ii][Tt][Ll][Ee]%s+%%[Cc][Oo][Mm][Ss][Pp][Ee][Cc]%%%s*&%s*"

---@param file string
---@param seen table<string, true>
local function strip(file, seen)
  local path = vim.fs.normalize(file)
  if seen[path] or not vim.uv.fs_stat(path) then
    return
  end
  seen[path] = true

  -- binary mode: cmd.exe wants the CRLF endings these files already use
  local raw = table.concat(vim.fn.readfile(path, "b"), "\n")
  local patched = raw:gsub(TITLE_STMT, "|| ")
  if patched ~= raw then
    vim.fn.writefile(vim.split(patched, "\n", { plain = true }), path, "b")
  end

  -- npm's shims live in the package dir and chain to each other
  local dir = vim.fs.dirname(path)
  for target in patched:gmatch('"([^"]+%.[cC][mM][dD])"') do
    strip((target:gsub("%%dp0%%", dir)), seen)
  end
end

-- mason's default install_root; revisit if you ever override it
local function strip_all()
  local shims = vim.fn.glob(vim.fn.stdpath("data") .. "/mason/bin/*.cmd", false, true)
  local seen = {}
  for _, shim in ipairs(shims) do
    strip(shim, seen)
  end
  return #shims
end

-- Only `linker.link` writes these files and it is hooked below, so sweeping at
-- startup does nothing but burn time after the first run. Bump to re-sweep.
local STAMP = vim.fn.stdpath("state") .. "/mason-shim-title.v1"

local function sweep_once()
  if vim.uv.fs_stat(STAMP) then
    return
  end
  if strip_all() == 0 then
    return -- mason not installed yet; the hook covers everything from here on
  end
  vim.fn.writefile({ "shims under " .. vim.fn.stdpath("data") .. "/mason/bin are clean" }, STAMP)
end

---@return boolean hooked
local function hook_linker()
  local ok, linker = pcall(require, "mason-core.installer.linker")
  if not ok or type(linker.link) ~= "function" then
    return false
  end
  local link = linker.link
  ---@diagnostic disable-next-line: duplicate-set-field
  linker.link = function(...)
    local result = link(...)
    vim.schedule(strip_all) -- the shim has just been written
    return result
  end
  return true
end

return {
  {
    "mason-org/mason.nvim",
    init = WIN and sweep_once or nil,
    -- mason's modules reach 'runtimepath' only once lazy.nvim loads the plugin
    opts = function(_, opts)
      if WIN and not hook_linker() then
        pcall(vim.uv.fs_unlink, STAMP) -- no hook: fall back to sweeping every start
        vim.notify("[mason] linker hook unavailable, shims are only cleaned at startup", vim.log.levels.WARN)
      end
      return opts
    end,
  },
}
