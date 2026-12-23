local t = require('harness')

-- Guards against neovim removing an API the config still calls: that is what
-- broke `goto_parent_node` (vim.treesitter.node_to_lsp_range is gone in 0.12).
local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')

-- Options and variables live behind metatables: vim.g.foo only exists after
-- something sets it, so indexing says nothing about the API.
local dynamic = {
  g = true,
  b = true,
  w = true,
  t = true,
  v = true,
  o = true,
  go = true,
  bo = true,
  wo = true,
  opt = true,
  opt_local = true,
  opt_global = true,
  env = true,
}

local function exists(path)
  local parts = vim.split(path, '.', { plain = true })
  if dynamic[parts[2]] then
    return true
  end
  local current = vim
  for i = 2, #parts do
    if type(current) ~= 'table' then
      return false
    end
    current = current[parts[i]]
    if current == nil then
      -- not a field of `vim`, but maybe a module we require by that name
      return (pcall(require, path))
    end
  end
  return true
end

local function api_paths()
  local seen = {}
  local paths = {}
  for _, file in ipairs(vim.fn.glob(root .. '/lua/**/*.lua', false, true)) do
    for line in io.lines(file) do
      line = line:gsub('%-%-.*$', '')
      for path in line:gmatch('(vim%.[%w_]+%.[%w_]+)') do
        if not seen[path] then
          seen[path] = true
          paths[#paths + 1] = path
        end
      end
    end
  end
  table.sort(paths)
  return paths
end

t.test('every vim.* API path in lua/ exists in this neovim', function()
  local missing = {}
  for _, path in ipairs(api_paths()) do
    if not exists(path) then
      missing[#missing + 1] = path
    end
  end
  t.eq({}, missing)
end)
