local M = {}

local async = vim.async

---@alias Build.Action { label: string, flag: string }

---@class Build.Job A resolved request: which project file, and the chosen action/target.
---@field builder Build.Builder
---@field name string Display name, e.g. "Keil flash".
---@field file string Absolute project file path.
---@field dir string Project directory; the command runs here.
---@field target? string
---@field action? Build.Action

---@class Build.Builder A build tool: how to find a project, run it, and parse its output.
---@field name string
---@field glob string
---@field efm string
---@field command fun(job: Build.Job): string Shell command, run inside `job.dir`.
---@field parse_targets? fun(content: string): string[]
---@field actions? Build.Action[]
---@field pick? "auto"|"prompt" "auto": a unique top-level match wins; "prompt": always ask.
---@field warn_exit? integer Exit code meaning "warnings only", not failure.

---@param items string[]
---@param prompt string
---@return string? item nil when the user cancels
local function select_async(items, prompt)
  local opts = { prompt = prompt }
  ---@param cb fun(item: string?, idx: integer?)
  local function select(cb)
    if _G.Snacks and _G.Snacks.picker then
      _G.Snacks.picker.select(items, opts, cb)
    else
      vim.ui.select(items, opts, cb)
    end
  end
  -- LuaLS cannot infer the variadic `R...` generic of `vim.async.await()` from the
  -- callback's parameters, hence the explicit cast.
  return async.await(1, select) --[[@as string?]]
end

---Take the only item, ask when there are several, `nil` when empty or cancelled.
---@param items string[]
---@param prompt string
---@return string? item
local function pick_one(items, prompt)
  if #items == 1 then
    return items[1]
  elseif #items > 1 then
    return select_async(items, prompt)
  end
end

---@param content string
---@return string[]
local function keil_targets(content)
  local targets = {}
  for name in content:gmatch("<TargetName>([^<]+)</TargetName>") do
    targets[#targets + 1] = name
  end
  return targets
end

---@type Build.Action[]
local KEIL_ACTIONS = {
  { label = "Build", flag = "-b" },
  { label = "Rebuild", flag = "-r" },
  { label = "Flash", flag = "-f" },
}

---@type table<string, Build.Builder>
local BUILDERS = {
  make = {
    name = "Make",
    glob = "**/[Mm]akefile",
    efm = "%f:%l:%c:\\ %t%*[^:]:\\ %m,%f:%l:\\ %t%*[^:]:\\ %m",
    command = function(job)
      return job.target and ("make " .. job.target .. " 2>&1") or "make 2>&1"
    end,
    parse_targets = function(content)
      local targets = {}
      for _, line in ipairs(vim.split(content, "\n")) do
        local t = line:match("^(%a[%w_.-]-)%s*:[^=]-$")
        if t then
          targets[#targets + 1] = t
        end
      end
      return targets
    end,
    pick = "auto",
  },
  keil = {
    name = "Keil",
    glob = "**/*.{uvproj,uvproj[xw]}",
    efm = "%f(%l):\\ %t%*[^:]:\\ \\ %m,%f(%l):\\ %t%*[A-Za-z]\\ %m",
    parse_targets = keil_targets,
    actions = KEIL_ACTIONS,
    -- uv4 exit codes: 0 = ok, 1 = warnings only, 2 = errors, 3 = fatal errors.
    warn_exit = 1,
    -- Call uv4 directly: the `keil` shell function re-selects project/target with
    -- `fd | fzf`, which hangs and corrupts the terminal when spawned by vim.system.
    command = function(job)
      local uv4 = ("uv4 %s %s %s -j0"):format(
        job.action and job.action.flag or "",
        job.target and ('-t"' .. job.target .. '"') or "",
        vim.fn.shellescape(job.file)
      )
      if job.action and job.action.flag == "-f" then
        return uv4 .. " 2>&1"
      end
      -- uv4 only writes its build log to `-l`, so dump it through `strings`. Restore
      -- uv4's own exit code: `strings` would otherwise become the shell's last status.
      local log = vim.fn.shellescape(vim.fn.tempname())
      return ("%s -l %s 2>&1; status=$?; strings -n 1 %s; exit $status"):format(uv4, log, log)
    end,
    pick = "auto",
  },
}

---Run a shell command in `dir`.
---@param cmd string
---@param dir string
---@return vim.SystemCompleted
local function exec_cmd(cmd, dir)
  -- `-i` on purpose: the toolchain (uv4, armcc, make) lives on the PATH that the
  -- interactive shell sets up. The command runs with `cwd`, so no `cd` quoting.
  local opts = { cwd = dir, text = true }
  local results = async.await(3, vim.system, { "bash", "-ic", cmd }, opts) --[[@as vim.SystemCompleted]]
  -- Resuming from the process callback happens inside a libuv callback; yield once
  -- through `vim.schedule` so quickfix/trouble work on a clean main-loop tick.
  async.await(1, vim.schedule)
  return results
end

---Parse `output` into the quickfix list, resolving relative names against `dir`.
local function load_qflist(output, efm, dir)
  local saved_cwd = vim.fn.getcwd()
  vim.fn.chdir(dir)
  vim.fn.setqflist({}, " ", { lines = vim.split(output, "\n"), efm = efm })
  vim.fn.chdir(saved_cwd)
  return vim.fn.getqflist()
end

local function count(items)
  local errors, warnings = 0, 0
  for _, item in ipairs(items) do
    if item.valid == 1 then
      local t = item.type:lower()
      if t == "e" then
        errors = errors + 1
      elseif t == "w" then
        warnings = warnings + 1
      end
    end
  end
  return errors, warnings
end

local function report(job, result, items)
  local trouble_ok, trouble = pcall(require, "trouble")
  local errors, warnings = count(items)
  local name = job.name

  if result.code == 0 and errors == 0 and warnings == 0 then
    if trouble_ok then
      trouble.close("qflist")
    end
    vim.notify(("%s success"):format(name), vim.log.levels.INFO)
    return
  end

  if trouble_ok then
    trouble.open("qflist")
  end

  if errors > 0 or warnings > 0 then
    vim.notify(
      ("%s: %d error(s), %d warning(s)"):format(name, errors, warnings),
      errors > 0 and vim.log.levels.ERROR or vim.log.levels.WARN
    )
    return
  end

  -- The tool failed without producing diagnostics we understand. Never swallow its
  -- output: the quickfix list already holds the raw lines.
  vim.notify(
    ("%s failed (exit %d), no diagnostics parsed; see :copen"):format(name, result.code),
    result.code == job.builder.warn_exit and vim.log.levels.WARN or vim.log.levels.ERROR
  )
end

---Sort shallowest paths first: a project file at the top level is the project, deeper
---ones are usually vendored copies.
local function by_depth(paths)
  local function depth(path)
    return select(2, path:gsub("[/\\]", ""))
  end
  table.sort(paths, function(a, b)
    local da, db = depth(a), depth(b)
    if da ~= db then
      return da < db
    end
    return a < b
  end)
  return paths
end

---Prompt for project / action / target.
---@param builder Build.Builder
---@return Build.Job? job nil when nothing was found or the user cancelled
local function resolve(builder)
  local files = by_depth(vim.fn.glob(builder.glob, false, true))
  if #files == 0 then
    vim.notify(("Not found: `%s`"):format(builder.glob), vim.log.levels.WARN)
    return
  end

  -- Sorted shallowest-first, so the leading entries without a path separator are the
  -- top-level candidates.
  local top = {}
  for _, path in ipairs(files) do
    if path:find("[/\\]") then
      break
    end
    top[#top + 1] = path
  end

  local file
  if builder.pick ~= "prompt" and #top == 1 then
    -- One top-level project file: use it, deeper matches are usually vendored copies.
    file = top[1]
  else
    file = pick_one(files, "Select: " .. builder.glob)
  end
  if not file then
    return
  end

  local name = builder.name
  local action
  if builder.actions then
    local labels = vim.tbl_map(function(a)
      return a.label
    end, builder.actions)
    local picked = pick_one(labels, "Select action:")
    if not picked then
      return
    end
    action = vim.tbl_filter(function(a)
      return a.label == picked
    end, builder.actions)[1]
    name = ("%s %s"):format(name, picked:lower())
  end

  local target
  if builder.parse_targets then
    local content = table.concat(vim.fn.readfile(file), "\n")
    local targets = builder.parse_targets(content)
    if #targets > 0 then
      target = pick_one(targets, "Select target:")
      if not target then
        return
      end
    end
  end

  local path = vim.fn.fnamemodify(file, ":p")
  ---@type Build.Job
  return {
    builder = builder,
    name = name,
    file = path,
    dir = vim.fn.fnamemodify(path, ":h"),
    target = target,
    action = action,
  }
end

local function execute(job)
  local cmd = job.builder.command(job)
  local results = exec_cmd(cmd, job.dir)
  local items = load_qflist(results.stdout or "", job.builder.efm, job.dir)
  report(job, results, items)
end

---@type vim.async.Task<any>?
local running

local function run(builder)
  if running and not running:completed() then
    vim.notify(("%s: still running"):format(builder.name), vim.log.levels.WARN)
    return
  end

  ---@type async fun()
  local main = function()
    local job = resolve(builder)
    if job then
      execute(job)
    end
  end

  local task = async.run(main)
  running = task
  task:on_complete(function()
    if running == task then
      running = nil
    end
  end)
end

function M.make()
  run(BUILDERS.make)
end

function M.keil()
  run(BUILDERS.keil)
end

vim.keymap.set("n", "<leader>mm", M.make, { desc = "Make build" })
vim.keymap.set("n", "<leader>mk", M.keil, { desc = "Keil build / rebuild / flash" })

return {
  {
    "folke/which-key.nvim",
    optional = true,
    opts = {
      spec = {
        { "<leader>m", icon = { icon = "", color = "cyan" }, group = "make" },
      },
    },
  },
  {
    "folke/trouble.nvim",
    optional = true,
    opts = { auto_preview = false },
  },
}
