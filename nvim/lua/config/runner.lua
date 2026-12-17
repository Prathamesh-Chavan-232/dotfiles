-- Code runner: compile/run the current file with stdin from <root>/input.txt,
-- stdout -> <root>/output.txt, stderr (and compile errors) -> <root>/error.txt.
-- <root> is the nearest .git ancestor of the file (fallback: cwd).
-- Also: a toggleable IO panel and a directory-navigating snacks.picker.
local M = {}

local TIMEOUT_MS = 10000
local cache_dir = vim.fn.stdpath("cache") .. "/runner"

-- Per-extension commands. `$src` = absolute source path, `$bin` = cached
-- binary path, `$dir` = source dir. Everything runs with cwd = source dir.
local langs = {
  cpp = { compile = { "g++", "-std=c++20", "-O2", "-Wall", "-DLOCAL", "$src", "-o", "$bin" }, run = { "$bin" } },
  c = { compile = { "gcc", "-O2", "-Wall", "$src", "-o", "$bin", "-lm" }, run = { "$bin" } },
  py = { run = { "python3", "$src" } },
  js = { run = { "node", "$src" } },
  ts = { run = { "node", "--disable-warning=ExperimentalWarning", "$src" } },
  java = { run = { "java", "$src" } },
  go = { compile = { "go", "build", "-o", "$bin", "$src" }, run = { "$bin" } },
}
langs.cc = langs.cpp
langs.mjs = langs.js
langs.cjs = langs.js
langs.mts = langs.ts

local signals = { [4] = "SIGILL", [6] = "SIGABRT", [8] = "SIGFPE", [9] = "SIGKILL", [11] = "SIGSEGV", [15] = "SIGTERM" }

local state = {
  run_id = 0, -- bumped per run; stale callbacks compare against it
  proc = nil, -- in-flight vim.system handle
  last = nil, -- last file run
  io_wins = {}, -- IO panel windows
  pick_dir = nil, -- last picker directory
}

local function notify(msg, level)
  vim.notify(msg, level or vim.log.levels.INFO, { title = "runner" })
end

local function root_of(path)
  return vim.fs.root(path, ".git") or vim.fn.getcwd()
end

local function io_paths(root)
  return {
    input = root .. "/input.txt",
    output = root .. "/output.txt",
    error = root .. "/error.txt",
  }
end

local function write_file(path, data)
  local f = io.open(path, "w")
  if f then
    f:write(data)
    f:close()
  end
end

local function read_file(path)
  local f = io.open(path, "r")
  if not f then
    return ""
  end
  local data = f:read("*a")
  f:close()
  return data
end

-- Write a loaded-and-modified buffer for `path` to disk (e.g. unsaved input.txt).
local function save_if_modified(path)
  local buf = vim.fn.bufnr(path)
  if buf > 0 and vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
    vim.api.nvim_buf_call(buf, function()
      vim.cmd("silent write")
    end)
  end
end

local function expand(argv, vars)
  return vim.tbl_map(function(arg)
    return (arg:gsub("%$(%w+)", function(k)
      return vars[k]
    end))
  end, argv)
end

local function ext_of(path)
  return vim.fn.fnamemodify(path, ":e"):lower()
end

local function is_runnable(name)
  return langs[ext_of(name)] ~= nil
end

function M.run(file)
  file = file and file ~= "" and file or vim.api.nvim_buf_get_name(0)
  if file == "" then
    return notify("No file to run", vim.log.levels.WARN)
  end
  local src = vim.fn.fnamemodify(file, ":p")
  local lang = langs[ext_of(src)]
  if not lang then
    return notify("No runner for ." .. ext_of(src) .. " files", vim.log.levels.WARN)
  end

  save_if_modified(src)
  local paths = io_paths(root_of(src))
  save_if_modified(paths.input)
  if vim.fn.filereadable(paths.input) == 0 then
    write_file(paths.input, "")
  end

  -- Cancel any run still in flight.
  if state.proc then
    pcall(function()
      state.proc:kill(9)
    end)
    state.proc = nil
  end
  state.run_id = state.run_id + 1
  local id = state.run_id
  state.last = src

  vim.fn.mkdir(cache_dir, "p")
  local vars = {
    src = src,
    dir = vim.fn.fnamemodify(src, ":h"),
    bin = cache_dir .. "/" .. vim.fn.sha256(src):sub(1, 16),
  }
  local name = vim.fn.fnamemodify(src, ":t")

  -- All on_exit handlers run in a fast context; hop back to the main loop.
  local function finish(output, err, msg, level)
    vim.schedule(function()
      if id ~= state.run_id then
        return
      end
      state.proc = nil
      write_file(paths.output, output)
      write_file(paths.error, err)
      vim.cmd("silent! checktime")
      notify(msg, level)
    end)
  end

  local function spawn(argv, opts, on_exit)
    local ok, proc = pcall(vim.system, argv, opts, on_exit)
    if not ok then
      finish("", tostring(proc) .. "\n", "Failed to start " .. argv[1], vim.log.levels.ERROR)
      return
    end
    state.proc = proc
  end

  local function execute()
    local start = vim.uv.hrtime()
    spawn(expand(lang.run, vars), {
      cwd = vars.dir,
      stdin = read_file(paths.input),
      timeout = TIMEOUT_MS,
      text = true,
    }, function(obj)
      local ms = math.floor((vim.uv.hrtime() - start) / 1e6)
      local err = obj.stderr or ""
      if err ~= "" and not err:match("\n$") then
        err = err .. "\n"
      end
      local footer, msg, level
      if obj.code == 124 and obj.signal == 9 then
        footer = ("[TIMEOUT after %ds · %s]"):format(TIMEOUT_MS / 1000, name)
        msg, level = "⏱ " .. name .. " timed out", vim.log.levels.ERROR
      elseif obj.signal and obj.signal ~= 0 then
        local sig = signals[obj.signal] or ("signal " .. obj.signal)
        footer = ("[killed by %s · %d ms · %s]"):format(sig, ms, name)
        msg, level = "✗ " .. name .. " crashed (" .. sig .. ")", vim.log.levels.ERROR
      else
        footer = ("[exit %d · %d ms · %s]"):format(obj.code, ms, name)
        if obj.code == 0 then
          msg, level = ("✓ %s (%d ms)"):format(name, ms), vim.log.levels.INFO
        else
          msg, level = ("✗ %s exited with %d"):format(name, obj.code), vim.log.levels.ERROR
        end
      end
      finish(obj.stdout or "", err .. footer .. "\n", msg, level)
    end)
  end

  if lang.compile then
    notify("Compiling " .. name .. "…")
    spawn(expand(lang.compile, vars), { cwd = vars.dir, text = true }, function(obj)
      if obj.code ~= 0 then
        local err = (obj.stderr or "") .. (obj.stdout or "")
        finish("", err .. ("[compile error · %s]\n"):format(name), "✗ Compile error: " .. name, vim.log.levels.ERROR)
        return
      end
      vim.schedule(function()
        if id == state.run_id then
          execute()
        end
      end)
    end)
  else
    execute()
  end
end

function M.run_last()
  if not state.last then
    return notify("Nothing run yet", vim.log.levels.WARN)
  end
  M.run(state.last)
end

-- IO panel ------------------------------------------------------------------

local function io_is_open()
  for _, w in ipairs(state.io_wins) do
    if vim.api.nvim_win_is_valid(w) then
      return true
    end
  end
  return false
end

function M.toggle_io()
  if io_is_open() then
    for _, w in ipairs(state.io_wins) do
      if vim.api.nvim_win_is_valid(w) then
        pcall(vim.api.nvim_win_close, w, false)
      end
    end
    state.io_wins = {}
    return
  end

  local file = vim.api.nvim_buf_get_name(0)
  local paths = io_paths(root_of(file ~= "" and file or vim.fn.getcwd()))
  for _, p in pairs(paths) do
    if vim.fn.filereadable(p) == 0 then
      write_file(p, "")
    end
  end

  local code_win = vim.api.nvim_get_current_win()
  state.io_wins = {}
  vim.cmd("botright vsplit " .. vim.fn.fnameescape(paths.input))
  vim.api.nvim_win_set_width(0, math.floor(vim.o.columns * 0.4))
  table.insert(state.io_wins, vim.api.nvim_get_current_win())
  vim.cmd("belowright split " .. vim.fn.fnameescape(paths.output))
  table.insert(state.io_wins, vim.api.nvim_get_current_win())
  vim.cmd("belowright split " .. vim.fn.fnameescape(paths.error))
  table.insert(state.io_wins, vim.api.nvim_get_current_win())

  local height = math.floor(vim.api.nvim_win_get_height(state.io_wins[1]) * 2 / 3)
  for _, w in ipairs(state.io_wins) do
    vim.wo[w].winfixwidth = true
    vim.wo[w].number = false
    vim.wo[w].relativenumber = false
    vim.bo[vim.api.nvim_win_get_buf(w)].autoread = true
  end
  -- input/output/error ended up 50/25/25; even them out.
  vim.api.nvim_win_set_height(state.io_wins[1], height)
  vim.api.nvim_win_set_height(state.io_wins[2], height)

  vim.api.nvim_set_current_win(code_win)
end

function M.edit_input()
  local file = vim.api.nvim_buf_get_name(0)
  local paths = io_paths(root_of(file ~= "" and file or vim.fn.getcwd()))
  vim.cmd("edit " .. vim.fn.fnameescape(paths.input))
end

-- Picker --------------------------------------------------------------------

local skip_dirs = { node_modules = true, __pycache__ = true, target = true, build = true }

local function list_dir(dir, at_root)
  local dirs, files = {}, {}
  for name, type in vim.fs.dir(dir) do
    if type == "link" then
      local stat = vim.uv.fs_stat(dir .. "/" .. name)
      type = stat and stat.type or type
    end
    if name:sub(1, 1) ~= "." then
      if type == "directory" and not skip_dirs[name] then
        table.insert(dirs, name .. "/")
      elseif type == "file" and is_runnable(name) then
        table.insert(files, name)
      end
    end
  end
  table.sort(dirs)
  table.sort(files)
  local entries = at_root and {} or { "../" }
  vim.list_extend(entries, dirs)
  vim.list_extend(entries, files)
  return entries
end

local function open_file(path, run)
  -- Scheduled so the picker window is fully gone and `:edit` lands in the
  -- window the picker was opened from.
  vim.schedule(function()
    vim.cmd("edit " .. vim.fn.fnameescape(path))
    if run then
      M.run(path)
    end
  end)
end

-- Same key in the prompt (insert + normal) and in the list window.
local function keys(map)
  local input, list = {}, {}
  for lhs, action in pairs(map) do
    input[lhs] = { action, mode = { "i", "n" } }
    list[lhs] = action
  end
  return { input = { keys = input }, list = { keys = list } }
end

local function relative(root, dir)
  if dir == root then
    return "./"
  end
  return dir:sub(#root + 2) .. "/"
end

local pick_dir, pick_flat

-- Directory-navigating picker. Items are tables: `file` is an absolute path
-- (snacks' "file" previewer shows a listing for directories, the source for
-- files), `dir` marks folders, `text` is what gets fuzzy-matched.
pick_dir = function(dir, root)
  state.pick_dir = dir
  local at_root = dir == root

  local items = {}
  for _, entry in ipairs(list_dir(dir, at_root)) do
    local is_dir = entry:sub(-1) == "/"
    local path = entry == "../" and vim.fn.fnamemodify(dir, ":h") or (dir .. "/" .. entry:gsub("/$", ""))
    items[#items + 1] = { text = entry, file = path, dir = is_dir }
  end

  -- Re-open the picker on another directory (after this one has closed).
  local function go(picker, target)
    picker:close()
    vim.schedule(function()
      pick_dir(vim.fs.normalize(target), root)
    end)
  end
  local function up(picker)
    go(picker, at_root and dir or vim.fn.fnamemodify(dir, ":h"))
  end
  local function enter(picker, item)
    if not item then
      return
    end
    if item.dir then
      return go(picker, item.file)
    end
    picker:close()
    open_file(item.file, true)
  end

  Snacks.picker.pick({
    title = "Run " .. relative(root, dir) .. "  ⏎ run · ^h up · ^l in · ^g flat · ^o open · ^e root",
    items = items,
    format = function(item)
      local icon, hl = Snacks.util.icon(item.text, item.dir and "directory" or "file")
      return { { icon .. " ", hl }, { item.text, item.dir and "Directory" or nil } }
    end,
    preview = "file",
    confirm = enter,
    actions = {
      runner_up = up,
      runner_enter = function(picker)
        enter(picker, picker:current())
      end,
      runner_root = function(picker)
        go(picker, root)
      end,
      runner_flat = function(picker)
        picker:close()
        vim.schedule(function()
          pick_flat(dir, root)
        end)
      end,
      runner_open = function(picker)
        local item = picker:current()
        if item and not item.dir then
          picker:close()
          open_file(item.file, false)
        end
      end,
    },
    win = keys({
      ["<c-h>"] = "runner_up",
      ["<c-l>"] = "runner_enter",
      ["<c-e>"] = "runner_root",
      ["<c-g>"] = "runner_flat",
      ["<c-o>"] = "runner_open",
    }),
  })
end

-- Flat mode: every runnable file under `dir` (snacks' files source, filtered
-- to the runner's extensions via `ft`, which snacks turns into an
-- extension filter for whichever finder it uses: fd, rg or find).
pick_flat = function(dir, root)
  local function pick(run)
    return function(picker, item)
      item = item or picker:current()
      if item then
        picker:close()
        open_file(Snacks.picker.util.path(item), run)
      end
    end
  end
  Snacks.picker.files({
    title = "Run " .. relative(root, dir) .. "**  ⏎ run · ^g dirs · ^o open",
    cwd = dir,
    ft = vim.tbl_keys(langs),
    confirm = pick(true),
    actions = {
      runner_open = pick(false),
      runner_dirs = function(picker)
        picker:close()
        vim.schedule(function()
          pick_dir(dir, root)
        end)
      end,
    },
    win = keys({
      ["<c-g>"] = "runner_dirs",
      ["<c-o>"] = "runner_open",
    }),
  })
end

function M.pick()
  local root = vim.fs.normalize(root_of(vim.fn.getcwd()))
  local dir = state.pick_dir
  -- Resume where we left off, as long as it's still inside this project.
  if not dir or vim.fn.isdirectory(dir) == 0 or (dir ~= root and dir:sub(1, #root + 1) ~= root .. "/") then
    dir = root
  end
  pick_dir(dir, root)
end

-- Setup ---------------------------------------------------------------------

function M.setup()
  local cmd = vim.api.nvim_create_user_command
  cmd("Run", function(o)
    M.run(o.args)
  end, { nargs = "?", complete = "file", desc = "Run file (input.txt -> output.txt/error.txt)" })
  cmd("RunPick", M.pick, { desc = "Pick a file to run" })
  cmd("RunLast", M.run_last, { desc = "Re-run last file" })
  cmd("RunIO", M.toggle_io, { desc = "Toggle input/output/error panel" })

  local map = vim.keymap.set
  local function run_current()
    vim.cmd.stopinsert()
    M.run()
  end
  map("n", "<leader>rr", run_current, { desc = "Run current file" })
  map({ "n", "i" }, "<F5>", run_current, { desc = "Run current file" })
  map("n", "<leader>rp", M.pick, { desc = "Pick file to run" })
  map("n", "<F6>", M.pick, { desc = "Pick file to run" })
  map("n", "<leader>rl", M.run_last, { desc = "Re-run last file" })
  map("n", "<F7>", M.run_last, { desc = "Re-run last file" })
  map("n", "<leader>ri", M.toggle_io, { desc = "Toggle IO panel" })
  map("n", "<F8>", M.toggle_io, { desc = "Toggle IO panel" })
  map("n", "<leader>re", M.edit_input, { desc = "Edit input.txt" })
end

return M
