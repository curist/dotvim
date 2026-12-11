-- Test entry point: `nvim --headless --clean -l tests/run.lua`
-- (or `make test`). Exits non-zero when a spec fails.
local dir = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h')
local root = vim.fn.fnamemodify(dir, ':p:h:h')

vim.opt.runtimepath:append(root)
package.path = dir .. '/?.lua;' .. package.path

local harness = require('harness')

for _, file in ipairs(vim.fn.glob(dir .. '/*_spec.lua', false, true)) do
  dofile(file)
end

if harness.run() then
  vim.cmd('qa!')
else
  vim.cmd('cq!')
end
