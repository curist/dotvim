local t = require('harness')
local h = require('helpers')
local ft = require('dot.ft')

t.test('set_2space_indent sets buffer-local indent options', function()
  h.buf({ 'x' })
  vim.bo.shiftwidth = 8
  vim.bo.softtabstop = 8
  vim.bo.expandtab = false
  ft.set_2space_indent()
  t.eq(2, vim.bo.shiftwidth)
  t.eq(2, vim.bo.softtabstop)
  t.eq(true, vim.bo.expandtab)
  t.eq(true, vim.bo.autoindent)
end)

t.test('buf_nn maps a buffer-local normal mode key', function()
  h.buf({ 'x' })
  ft.buf_nn('Q', 'dd', 'delete it')
  local map = vim.fn.maparg('Q', 'n', false, true)
  t.eq('dd', map.rhs)
  t.eq(1, map.buffer)
  t.eq('delete it', map.desc)
end)
