local t = require('harness')
local h = require('helpers')
local ts = require('dot.ts')

-- Pins the treesitter navigation helpers in lua/dot/ts.lua. Fixtures use the
-- bundled `lua` parser: nvim ships it, so specs run under `--clean`.

t.test('get_top_node_at_cursor returns the outermost node below the root', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 6) -- on `b`
  local node = ts.get_top_node_at_cursor()
  t.eq('function_call', node and node:type())
  t.eq({ 0, 0, 0, 8 }, { node:range() })
end)

t.test('get_top_node_at_cursor returns nil without a node', function()
  h.buf({})
  h.cursor(0, 0)
  t.eq(nil, ts.get_top_node_at_cursor())
end)

t.test('goto_top_node_at_cursor jumps to the top level node', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 6)
  ts.goto_top_node_at_cursor()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_parent_node moves to the enclosing node that starts before the cursor', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 6) -- `b`
  ts.goto_parent_node()
  t.eq({ 0, 4 }, h.pos()) -- dot_index_expression, `a.b`
end)

t.test('goto_parent_node skips ancestors that start at the cursor', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 4) -- `a`, inside the dot_index_expression starting at 0,4 too
  ts.goto_parent_node()
  t.eq({ 0, 3 }, h.pos()) -- arguments, the first node that actually starts earlier
end)

t.test('repeated goto_parent_node climbs to the top level node and stops', function()
  h.buf({ 'local function f(a)', '  return g(a.b, 1)', 'end' })
  h.cursor(1, 17) -- on the closing paren of `g(a.b, 1)`
  local positions = {}
  for _ = 1, 5 do
    ts.goto_parent_node()
    positions[#positions + 1] = h.pos()
  end
  t.eq({
    { 1, 9 }, -- function_call `g(a.b, 1)`
    { 1, 2 }, -- return_statement
    { 0, 0 }, -- function_declaration, the top level node
    { 0, 0 }, -- nothing above it: stays put
    { 0, 0 },
  }, positions)
end)

t.test('goto_parent_node is a no-op on the root', function()
  h.buf({ 'local x = 1' })
  h.cursor(0, 0)
  ts.goto_parent_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_parent_node is a no-op without a treesitter node', function()
  h.buf({})
  h.cursor(0, 0)
  ts.goto_parent_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_child_node jumps to the first named child', function()
  h.buf({ 'local x = 1' })
  h.cursor(0, 0) -- variable_declaration
  ts.goto_child_node()
  t.eq({ 0, 6 }, h.pos()) -- assignment_statement, `local` is anonymous
end)

t.test('goto_child_node is a no-op on a leaf', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 4) -- identifier `a`, no named children
  ts.goto_child_node()
  t.eq({ 0, 4 }, h.pos())
end)

t.test('goto_child_node is a no-op without a treesitter node', function()
  h.buf({})
  h.cursor(0, 0)
  ts.goto_child_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_next_node moves to the next non-comment sibling', function()
  h.buf({ 'local a = 1', '-- c1', 'local b = 2' })
  h.cursor(0, 0)
  ts.goto_next_node()
  t.eq({ 2, 0 }, h.pos())
end)

t.test('goto_next_node wraps around the sibling list', function()
  h.buf({ 'local a = 1', 'local b = 2' })
  h.cursor(1, 0)
  ts.goto_next_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_next_node from a trailing comment wraps to a real sibling', function()
  h.buf({ 'local a = 1', '-- c1' })
  h.cursor(1, 0)
  ts.goto_next_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_prev_node moves to the previous non-comment sibling', function()
  h.buf({ 'local a = 1', '-- c1', 'local b = 2' })
  h.cursor(2, 0)
  ts.goto_prev_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_prev_node from a leading comment wraps to a real sibling', function()
  h.buf({ '-- c1', 'local a = 1' })
  h.cursor(0, 0)
  ts.goto_prev_node()
  t.eq({ 1, 0 }, h.pos())
end)

t.test('goto_next_top_node walks past comments', function()
  h.buf({ '-- c1', '-- c2', 'local a = 1' })
  h.cursor(1, 0) -- on `-- c2`
  ts.goto_next_top_node()
  t.eq({ 2, 0 }, h.pos())
end)

t.test('goto_next_top_node is a no-op on an empty buffer', function()
  h.buf({})
  h.cursor(0, 0)
  ts.goto_next_top_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('goto_prev_top_node is a no-op on an empty buffer', function()
  h.buf({})
  h.cursor(0, 0)
  ts.goto_prev_top_node()
  t.eq({ 0, 0 }, h.pos())
end)

t.test('top_node_near_row finds the next node at or after a row', function()
  h.buf({ '-- c1', '-- c2', 'local a = 1', 'local b = 2' })
  local node = ts._internal.top_node_near_row(0, 'next')
  t.eq({ 2, 0, 2, 11 }, { node:range() })
end)

t.test('top_node_near_row finds the previous node at or before a row', function()
  h.buf({ '-- c1', '-- c2', 'local a = 1', 'local b = 2' })
  local node = ts._internal.top_node_near_row(3, 'prev')
  t.eq({ 3, 0, 3, 11 }, { node:range() })
end)

t.test('top_node_near_row wraps forward past the last node', function()
  h.buf({ 'local a = 1', 'local b = 2' })
  local node = ts._internal.top_node_near_row(99, 'next')
  t.eq({ 0, 0, 0, 11 }, { node:range() })
end)

t.test('top_node_near_row wraps backward before the first node', function()
  h.buf({ 'local a = 1', 'local b = 2' })
  local node = ts._internal.top_node_near_row(-1, 'prev')
  t.eq({ 1, 0, 1, 11 }, { node:range() })
end)

t.test('top_node_near_row returns nil on an empty buffer', function()
  h.buf({})
  t.eq(nil, ts._internal.top_node_near_row(0, 'next'))
end)

t.test('a jump that changes the line puts the origin on the jumplist', function()
  h.buf({ 'local function f(a)', '  return g(a.b, 1)', 'end' })
  h.cursor(1, 17)
  vim.cmd('clearjumps')
  ts.goto_parent_node() -- (1,9), same line: not a jump vim records
  ts.goto_parent_node() -- (1,2), same line
  ts.goto_parent_node() -- (0,0), crosses a line: recorded
  local jumps, index = unpack(vim.fn.getjumplist())
  t.eq(1, #jumps)
  t.eq(1, index)
  -- getjumplist() reports a 1-based line and a 0-based column
  t.eq({ 2, 2 }, { jumps[1].lnum, jumps[1].col })
  h.feed('<c-o>')
  t.eq({ 1, 2 }, h.pos())
  h.feed('<c-i>')
  t.eq({ 0, 0 }, h.pos())
end)

t.test('same-line jumps leave the jumplist alone', function()
  h.buf({ 'local function f(a)', '  return g(a.b, 1)', 'end' })
  h.cursor(1, 17)
  vim.cmd('clearjumps')
  ts.goto_parent_node()
  t.eq({ 1, 9 }, h.pos())
  t.eq(0, #(unpack(vim.fn.getjumplist())))
end)

t.test('<c-o> and <c-i> walk back and forth through our jump targets', function()
  h.buf({ 'local a = 1', 'local b = 2', 'local c = 3' })
  h.cursor(0, 0)
  vim.cmd('clearjumps')
  ts.goto_next_top_node() -- (1,0)
  ts.goto_next_top_node() -- (2,0)
  t.eq({ 2, 0 }, h.pos())
  h.feed('<c-o>')
  t.eq({ 1, 0 }, h.pos())
  h.feed('<c-o>')
  t.eq({ 0, 0 }, h.pos())
  h.feed('<c-i>')
  t.eq({ 1, 0 }, h.pos())
  h.feed('<c-i>')
  t.eq({ 2, 0 }, h.pos())
end)

t.test('a jump that would not move the cursor leaves the jumplist alone', function()
  h.buf({ 'foo(a.b)' })
  h.cursor(0, 4) -- identifier `a`: goto_child_node has nowhere to go
  vim.cmd('clearjumps')
  ts.goto_child_node()
  ts.goto_top_node_at_cursor() -- already at a top level node start
  t.eq(0, #(unpack(vim.fn.getjumplist())))
end)

t.test('print_node_at_cursor yanks the node text into register p', function()
  h.buf({ 'local x = 1' })
  h.cursor(0, 10) -- `1`
  ts.print_node_at_cursor()
  t.eq('1', vim.fn.getreg('p'))
end)

t.test('print_node_at_cursor is a no-op without a treesitter node', function()
  h.buf({ 'plain text' }, 'nosuchfiletype')
  h.cursor(0, 0)
  vim.fn.setreg('p', 'unchanged')
  ts.print_node_at_cursor()
  t.eq('unchanged', vim.fn.getreg('p'))
end)
