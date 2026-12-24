local t = require('harness')
local rex = require('dot.rex')

--- Runs fn(sent) with the given REX_BLOCK / TMUX values (nil unsets) and
--- nvim_ui_send stubbed to append to `sent`, then restores everything.
local function with_env(env, fn)
  local block, tmux, ui_send = vim.env.REX_BLOCK, vim.env.TMUX, vim.api.nvim_ui_send
  local cwd = vim.fn.getcwd()
  local sent = {}
  vim.env.REX_BLOCK, vim.env.TMUX = env.block, env.tmux
  vim.api.nvim_ui_send = function(s)
    table.insert(sent, s)
  end
  local ok, err = pcall(fn, sent)
  pcall(vim.api.nvim_del_augroup_by_name, 'rex_cwd')
  vim.api.nvim_ui_send = ui_send
  vim.env.REX_BLOCK, vim.env.TMUX = block, tmux
  vim.cmd.cd(vim.fn.fnameescape(cwd))
  if not ok then
    error(err, 0)
  end
end

local function osc7(path)
  return '\27]7;file://' .. vim.uv.os_gethostname() .. path .. '\27\\'
end

t.test('rex.is_inside needs a Rex block and no tmux in between', function()
  with_env({ block = 'block:1' }, function()
    t.eq(true, rex.is_inside())
  end)
  with_env({}, function()
    t.eq(false, rex.is_inside())
  end)
  with_env({ block = 'block:1', tmux = '/tmp/tmux,1,0' }, function()
    t.eq(false, rex.is_inside())
  end)
end)

t.test('rex.osc7 percent-encodes the path', function()
  t.eq(osc7('/tmp/a%20b%25c'), rex.osc7('/tmp/a b%c'))
end)

t.test('rex reports global, tab and window cwd changes', function()
  with_env({ block = 'block:1' }, function(sent)
    rex.setup()
    local dir = vim.fn.resolve(vim.fn.tempname())
    for i, cmd in ipairs({ 'cd', 'tcd', 'lcd' }) do
      local target = dir .. '/' .. cmd
      vim.fn.mkdir(target, 'p')
      vim.cmd[cmd](vim.fn.fnameescape(target))
      t.eq(rex.osc7(target), sent[i], cmd)
    end
    t.eq(3, #sent)
  end)
end)

t.test('rex.setup reports nothing outside Rex', function()
  with_env({}, function(sent)
    rex.setup()
    vim.cmd.cd('/')
    t.eq({}, sent)
  end)
end)

t.test('rex clears the report when nvim suspends or exits', function()
  with_env({ block = 'block:1' }, function(sent)
    rex.setup()
    for i, event in ipairs({ 'VimSuspend', 'VimLeavePre' }) do
      vim.api.nvim_exec_autocmds(event, { group = 'rex_cwd' })
      t.eq('\27]7;\27\\', sent[i], event)
    end
  end)
end)
