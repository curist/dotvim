local t = require('harness')
local pyvenv = require('dot.pyvenv')

-- No mocks: a real venv-shaped directory in a temp dir, and PATH/VIRTUAL_ENV
-- saved and restored around each case.

--- nvim reports an unset or empty variable as vim.NIL; read it as ''.
local function env(name)
  local value = vim.fn.getenv(name)
  return value == vim.NIL and '' or value
end

local function set_env(name, value)
  if value == nil or value == vim.NIL then
    value = ''
  end
  vim.fn.setenv(name, value)
end

local function with_clean_env(fn)
  local path = env('PATH')
  local virtual_env = env('VIRTUAL_ENV')
  local notify = vim.notify

  pyvenv.deactivate()
  vim.fn.setenv('PATH', path)
  set_env('VIRTUAL_ENV', virtual_env)
  vim.notify = function() end

  local ok, err = pcall(fn)

  pyvenv.deactivate()
  vim.fn.setenv('PATH', path)
  set_env('VIRTUAL_ENV', virtual_env)
  vim.notify = notify
  if not ok then
    error(err, 0)
  end
end

--- A directory whose `.venv` looks like a venv: activate only checks that
--- `.venv/bin/python` is executable.
local function fake_venv()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir .. '/.venv/bin', 'p')
  local python = dir .. '/.venv/bin/python'
  vim.fn.writefile({ '#!/bin/sh' }, python)
  vim.fn.setfperm(python, 'rwxr-xr-x')
  return dir, vim.fn.resolve(dir .. '/.venv')
end

t.test('activate puts the venv bin first on PATH and sets VIRTUAL_ENV', function()
  with_clean_env(function()
    local dir, venv = fake_venv()
    local path = env('PATH')
    pyvenv.activate(dir)
    t.eq(venv, env('VIRTUAL_ENV'))
    t.eq(venv .. '/bin:' .. path, env('PATH'))
  end)
end)

t.test('activate defaults to the current directory', function()
  with_clean_env(function()
    local dir, venv = fake_venv()
    local cwd = vim.fn.getcwd()
    vim.fn.chdir(dir)
    local ok, err = pcall(pyvenv.activate)
    vim.fn.chdir(cwd)
    t.ok(ok, err)
    t.eq(venv, env('VIRTUAL_ENV'))
  end)
end)

t.test('deactivate restores PATH and clears VIRTUAL_ENV', function()
  with_clean_env(function()
    local dir = fake_venv()
    local path = env('PATH')
    pyvenv.activate(dir)
    pyvenv.deactivate()
    t.eq('', env('VIRTUAL_ENV'))
    t.eq(path, env('PATH'))
  end)
end)

t.test('activating a second venv does not stack PATH entries', function()
  with_clean_env(function()
    local _, venv_a = fake_venv()
    local dir_b, venv_b = fake_venv()
    local path = env('PATH')
    pyvenv.activate(vim.fn.fnamemodify(venv_a, ':h'))
    pyvenv.activate(dir_b)
    t.eq(venv_b, env('VIRTUAL_ENV'))
    t.eq(venv_b .. '/bin:' .. path, env('PATH'))
  end)
end)

t.test('activate without a venv leaves PATH and VIRTUAL_ENV alone', function()
  with_clean_env(function()
    local dir = vim.fn.tempname()
    vim.fn.mkdir(dir, 'p')
    local path = env('PATH')
    pyvenv.activate(dir)
    t.eq('', env('VIRTUAL_ENV'))
    t.eq(path, env('PATH'))
  end)
end)
