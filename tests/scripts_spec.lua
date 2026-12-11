local t = require('harness')
local scripts = require('dot.scripts')

-- Only the state-only helpers here: the fzf-lua entry points and `openTerm`
-- (tmux) would need the plugin, a shell or a vim.system stub to say anything.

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
