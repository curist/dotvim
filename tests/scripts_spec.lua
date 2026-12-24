local t = require('harness')
local scripts = require('dot.scripts')

-- `openTerm` (tmux) and most fzf-lua entry points are not covered: they would
-- need a shell or the plugin. `recent_projects` runs against stubs.

t.test('copy_current_file_path yanks the cwd-relative path', function()
  -- resolve() so a symlinked temp dir (macOS /var -> /private/var) does not
  -- make `expand()` fall back to an absolute path
  local dir = vim.fn.resolve(vim.fn.tempname())
  vim.fn.mkdir(dir, 'p')
  local file = dir .. '/foo.lua'
  vim.fn.writefile({ 'return 1' }, file)
  local cwd = vim.fn.getcwd()
  vim.fn.chdir(dir)
  vim.cmd('edit ' .. vim.fn.fnameescape(file))
  local ok, err = pcall(scripts.copy_current_file_path)
  local copied = vim.fn.getreg('p')
  vim.cmd('silent! %bwipeout!')
  vim.fn.chdir(cwd)
  t.ok(ok, err)
  t.eq('foo.lua', copied)
end)

t.test('closeAllFloatingWindows closes floating windows', function()
  local buf = vim.api.nvim_create_buf(false, true)
  local win = vim.api.nvim_open_win(buf, false, {
    relative = 'editor',
    row = 1,
    col = 1,
    width = 5,
    height = 1,
    style = 'minimal',
  })
  scripts.closeAllFloatingWindows()
  local still_open = vim.api.nvim_win_is_valid(win)
  pcall(vim.api.nvim_buf_delete, buf, { force = true })
  t.eq(false, still_open)
end)

--- Opens the project picker on a temporary playground holding `group/beta/`,
--- with fzf-lua and :Oil stubbed. Calls fn(opts, ctx), where opts is what the
--- picker handed to fzf-lua, then restores everything.
local function with_project_picker(fn)
  local config = require('dot').config
  local playground = config.paths.playground
  local fzf_core = package.loaded['fzf-lua.core']
  local cwd = vim.fn.getcwd()

  local dir = vim.fn.resolve(vim.fn.tempname())
  vim.fn.mkdir(dir .. '/group/beta', 'p')
  local ctx = { project = dir .. '/group/beta', oil_calls = {} }
  local opts

  config.paths.playground = dir
  package.loaded['fzf-lua.core'] = {
    fzf_exec = function(_, o)
      opts = o
    end,
  }
  vim.api.nvim_create_user_command('Oil', function(o)
    table.insert(ctx.oil_calls, { args = o.args, cwd = vim.fn.getcwd() })
  end, { nargs = '*' })

  local ok, err = pcall(function()
    scripts.recent_projects()
    fn(opts, ctx)
  end)

  vim.api.nvim_del_user_command('Oil')
  package.loaded['fzf-lua.core'] = fzf_core
  config.paths.playground = playground
  vim.fn.chdir(cwd)
  vim.fn.delete(dir, 'rf')
  if not ok then
    error(err, 0)
  end
end

t.test('recent_projects does not use the fzf-lua complete option', function()
  -- fzf-lua writes the original line back into the current buffer after a
  -- `complete` callback, which by then is the Oil listing
  with_project_picker(function(opts)
    t.eq(nil, opts.complete)
    t.eq('function', type(opts.actions and opts.actions.enter))
  end)
end)

t.test('recent_projects changes the cwd, then opens Oil there', function()
  with_project_picker(function(opts, ctx)
    opts.actions.enter({ 'group/beta/' })
    t.eq(ctx.project, vim.fn.getcwd())
    t.eq({ { args = '.', cwd = ctx.project } }, ctx.oil_calls)
  end)
end)

t.test('recent_projects does nothing without a selection', function()
  with_project_picker(function(opts, ctx)
    local cwd = vim.fn.getcwd()
    opts.actions.enter({})
    opts.actions.enter(nil)
    t.eq(cwd, vim.fn.getcwd())
    t.eq({}, ctx.oil_calls)
  end)
end)
