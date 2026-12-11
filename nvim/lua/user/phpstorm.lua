-- Read a project's PhpStorm on-save settings from its .idea folder, so Neovim
-- can do on save what PhpStorm does:
--   * "Reformat code" (Actions on Save) with the project's code style, using
--     PhpStorm's own command-line formatter;
--   * the project's File Watchers (for SPY: CodeHelper), run locally.
--
-- workspace.xml and watcherTasks.xml are not committed, so a git worktree
-- without them uses the .idea folder of the main checkout.

local M = {}

local cache = {}

local function read(path)
  local file = io.open(path, 'r')
  if not file then
    return nil
  end
  local content = file:read('*a')
  file:close()
  return content
end

local function xml_unescape(s)
  return (s:gsub('&quot;', '"'):gsub('&apos;', "'"):gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&amp;', '&'))
end

local function option(block, name)
  local value = block:match('<option name="' .. name .. '" value="([^"]*)"')
  return value and xml_unescape(value)
end

-- The newest PhpStorm install and config folder.
local function phpstorm_home()
  local candidates = {
    vim.fn.expand('~/.local/share/JetBrains/Toolbox/apps/phpstorm'),
  }
  vim.list_extend(candidates, vim.fn.glob('/opt/*phpstorm*', false, true))
  vim.list_extend(candidates, vim.fn.glob('/opt/PhpStorm*', false, true))
  for _, dir in ipairs(candidates) do
    if vim.fn.executable(dir .. '/bin/format.sh') == 1 then
      return dir
    end
  end
end

local function phpstorm_config_dir()
  local dirs = vim.fn.glob(vim.fn.expand('~/.config/JetBrains/PhpStorm*'), false, true)
  table.sort(dirs, function(a, b)
    return vim.version.lt(a:match('(%d[%d.]*)$') or '0', b:match('(%d[%d.]*)$') or '0')
  end)
  return dirs[#dirs]
end

-- Path to the code style scheme XML the project uses.
local function code_style(root, idea)
  local config = read(root .. '/.idea/codeStyles/codeStyleConfig.xml')
  if not config then
    return nil
  end
  if option(config, 'USE_PER_PROJECT_SETTINGS') == 'true' then
    local project = root .. '/.idea/codeStyles/Project.xml'
    return vim.uv.fs_stat(project) and project or nil
  end
  local name = option(config, 'PREFERRED_PROJECT_CODE_STYLE')
  local config_dir = phpstorm_config_dir()
  if not name or not config_dir then
    return nil
  end
  local scheme = config_dir .. '/codestyles/' .. name .. '.xml'
  return vim.uv.fs_stat(scheme) and scheme or nil
end

local function do_not_format(scheme_path)
  local globs = {}
  local scheme = read(scheme_path) or ''
  local block = scheme:match('<option name="DO_NOT_FORMAT">(.-)</option>') or ''
  for pattern in block:gmatch('pattern="([^"]+)"') do
    table.insert(globs, vim.glob.to_lpeg(xml_unescape(pattern)))
  end
  return globs
end

local function watchers(idea)
  local list = {}
  local content = read(idea .. '/watcherTasks.xml') or ''
  for attrs, block in content:gmatch('<TaskOptions([^>]*)>(.-)</TaskOptions>') do
    if not attrs:match('isEnabled="false"') then
      table.insert(list, {
        name = option(block, 'name'),
        program = option(block, 'program'),
        arguments = option(block, 'arguments') or '',
        extension = option(block, 'fileExtension'),
        working_dir = option(block, 'workingDir') or '$ProjectFileDir$',
      })
    end
  end
  return list
end

-- The .idea folder with the user's settings: the project's own, or for a git
-- worktree without workspace.xml, the main checkout's.
local function settings_idea(root)
  local idea = root .. '/.idea'
  if vim.uv.fs_stat(idea .. '/workspace.xml') then
    return idea
  end
  local result = vim.system({ 'git', 'rev-parse', '--path-format=absolute', '--git-common-dir' }, { cwd = root, text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  local main = vim.fs.dirname(vim.trim(result.stdout))
  if main ~= root and vim.uv.fs_stat(main .. '/.idea/workspace.xml') then
    return main .. '/.idea'
  end
end

---@class PhpStormProject
---@field root string
---@field format_on_save boolean
---@field code_style string?
---@field do_not_format vim.lpeg.Pattern[]
---@field php string
---@field watchers table[]

---@return PhpStormProject?
function M.project(path)
  local idea_dir = vim.fs.find('.idea', { path = vim.fs.dirname(path), upward = true, type = 'directory' })[1]
  if not idea_dir then
    return nil
  end
  local root = vim.fs.dirname(idea_dir)
  if cache[root] ~= nil then
    return cache[root] or nil
  end

  local idea = settings_idea(root)
  if not idea then
    cache[root] = false
    return nil
  end

  local workspace = read(idea .. '/workspace.xml') or ''
  local format_block = workspace:match('<component name="FormatOnSaveOptions">(.-)</component>') or ''
  local interpreter = workspace:match('<component name="PhpWorkspaceProjectConfiguration" interpreter_name="([^"]*)"')
  local scheme = code_style(root, idea)

  local project = {
    root = root,
    format_on_save = option(format_block, 'myRunOnSave') == 'true' and scheme ~= nil,
    code_style = scheme,
    do_not_format = scheme and do_not_format(scheme) or {},
    -- Only a local interpreter path is used, never a Docker or remote one.
    php = (interpreter and interpreter:sub(1, 1) == '/' and vim.fn.executable(interpreter) == 1) and interpreter or 'php',
    watchers = watchers(idea),
  }
  cache[root] = project
  return project
end

function M.format_command()
  local home = phpstorm_home()
  return home and home .. '/bin/format.sh'
end

-- Run the formatter with its own config and system folders, so it does not
-- clash with a running PhpStorm.
function M.format_env()
  local base = vim.fn.stdpath('cache') .. '/phpstorm-format'
  local properties = base .. '/idea.properties'
  vim.fn.mkdir(base .. '/tmp', 'p')
  if not vim.uv.fs_stat(properties) then
    vim.fn.writefile({
      'idea.config.path=' .. base .. '/config',
      'idea.system.path=' .. base .. '/system',
      'idea.log.path=' .. base .. '/log',
      'idea.plugins.path=' .. base .. '/plugins',
    }, properties)
  end
  return { PHPSTORM_PROPERTIES = properties }
end

function M.should_format(project, path)
  if not project or not project.format_on_save then
    return false
  end
  local relative = vim.fs.relpath(project.root, path)
  if not relative then
    return false
  end
  for _, glob in ipairs(project.do_not_format) do
    if glob:match(relative) then
      return false
    end
  end
  return true
end

local function expand_macros(text, project, path)
  local macros = {
    ProjectFileDir = project.root,
    FilePath = path,
    FileRelativePath = vim.fs.relpath(project.root, path),
    FilePathRelativeToProjectRoot = vim.fs.relpath(project.root, path),
    FileDir = vim.fs.dirname(path),
    FileName = vim.fs.basename(path),
    FileNameWithoutExtension = vim.fn.fnamemodify(path, ':t:r'),
    FileExt = vim.fn.fnamemodify(path, ':e'),
    PhpExecutable = project.php,
  }
  return (text:gsub('%$(%w+)%$', function(name)
    return macros[name]
  end))
end

-- Run the project's File Watchers for a saved file, one after another, then
-- reload the buffer if a watcher changed the file.
function M.run_watchers(bufnr, on_done)
  if bufnr == 0 then
    bufnr = vim.api.nvim_get_current_buf()
  end
  local path = vim.api.nvim_buf_get_name(bufnr)
  local project = M.project(path)
  local relative = project and vim.fs.relpath(project.root, path)
  if not relative or relative:match('^vendor/') or relative:match('^%.idea/') then
    return
  end

  local queue = vim.tbl_filter(function(watcher)
    return watcher.extension == vim.fn.fnamemodify(path, ':e')
  end, project.watchers)

  local function next_watcher()
    local watcher = table.remove(queue, 1)
    if not watcher then
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(bufnr) and not vim.bo[bufnr].modified then
          vim.cmd.checktime(bufnr)
        end
        if on_done then
          on_done()
        end
      end)
      return
    end
    local program = expand_macros(watcher.program, project, path)
    if vim.fn.executable(program) ~= 1 then
      return next_watcher()
    end
    local cmd = { program }
    for arg in watcher.arguments:gmatch('%S+') do
      table.insert(cmd, expand_macros(arg, project, path))
    end
    local job = vim.system(cmd, { cwd = expand_macros(watcher.working_dir, project, path), text = true }, function(result)
      if result.code ~= 0 then
        local output = vim.trim((result.stdout or '') .. '\n' .. (result.stderr or ''))
        vim.schedule(function()
          vim.notify(watcher.name .. ' failed:\n' .. output, vim.log.levels.WARN)
        end)
      end
      next_watcher()
    end)
    -- When Neovim is exiting, finish before it quits.
    if vim.v.exiting ~= vim.NIL then
      job:wait()
    end
  end

  next_watcher()
end

return M
