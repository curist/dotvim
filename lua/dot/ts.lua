-- treesitter related stuff
local M = {}

--- Moves the cursor to the node's start.
---
--- The origin goes on the jumplist first, so <c-o>/<c-i> walk our jumps like
--- vim's own: nvim_win_set_cursor alone never touches the jumplist. Only
--- cross-line jumps are recorded, which is vim's own rule (`%` within a single
--- line adds no entry either), so a same-line jump would only move the ' mark.
local function goto_node(node)
  if not node then
    return
  end
  local row, col = node:range()
  local cursor = vim.api.nvim_win_get_cursor(0)
  if cursor[1] - 1 == row and cursor[2] == col then
    return
  end
  if cursor[1] - 1 ~= row then
    vim.cmd("normal! m'")
  end
  vim.api.nvim_win_set_cursor(0, { row + 1, col })
end

function M.get_top_node_at_cursor()
  local node = vim.treesitter.get_node()
  if not node then
    return nil
  end

  while true do
    local parent = node:parent()

    -- stop if node is already the top non-root node
    if not parent or not parent:parent() then
      return parent and node or nil
    end

    node = parent
  end
end

local function get_root(bufnr)
  local parser = vim.treesitter.get_parser(bufnr or 0)
  if not parser then
    return nil
  end
  local tree = parser:parse()[1]
  return tree and tree:root() or nil
end

local function is_comment(node)
  return node ~= nil and node:type():find('comment', 1, true) ~= nil
end

--- Index of the last named child of `root` starting at or before `row`.
local function last_child_at_or_before(root, row)
  local min, max, found = 0, root:named_child_count() - 1, nil
  while min <= max do
    local mid = math.floor((min + max) / 2)
    local start_row = root:named_child(mid):range()
    if start_row <= row then
      found = mid
      min = mid + 1
    else
      max = mid - 1
    end
  end
  return found
end

--- Index of the first named child of `root` starting at or after `row`.
local function first_child_at_or_after(root, row)
  local min, max, found = 0, root:named_child_count() - 1, nil
  while min <= max do
    local mid = math.floor((min + max) / 2)
    local start_row = root:named_child(mid):range()
    if start_row >= row then
      found = mid
      max = mid - 1
    else
      min = mid + 1
    end
  end
  return found
end

--- First non-comment node in the [from, to] index range walking by `step`.
local function first_noncomment(root, from, to, step)
  local i = from
  while i >= math.min(from, to) and i <= math.max(from, to) do
    local node = root:named_child(i)
    if not is_comment(node) then
      return node
    end
    i = i + step
  end
  return nil
end

--- Nearest non-comment top level node around the 0-based `row`, for when the
--- cursor sits where no node does (blank line, past the tree). Cycles around
--- the ends of the file, like the sibling helpers do.
local function top_node_near_row(row, direction)
  local root = get_root()
  if not root or root:named_child_count() == 0 then
    return nil
  end
  local last = root:named_child_count() - 1
  if direction == 'next' then
    local index = first_child_at_or_after(root, row)
    if index then
      return first_noncomment(root, index, last, 1)
    end
    return first_noncomment(root, 0, last, 1)
  end
  local index = last_child_at_or_before(root, row)
  if index then
    return first_noncomment(root, index, 0, -1)
  end
  return first_noncomment(root, last, 0, -1)
end

local function get_sibling_noncomment_node(node, direction)
  if not node then
    return nil
  end
  local parent = node:parent()
  if not parent then
    return nil
  end
  local delta = direction == 'prev' and -1 or 1

  -- non-comment siblings, in order; `position` is where `node` sits among them
  -- (comments count as sitting just after their preceding sibling)
  local siblings = {}
  local position
  for i = 0, parent:named_child_count() - 1 do
    local child = parent:named_child(i)
    local comment = is_comment(child)
    if not comment then
      siblings[#siblings + 1] = child
    end
    if child == node then
      position = #siblings
      if comment and delta == -1 then
        position = position + 1
      end
    end
  end
  local count = #siblings
  if not position or count == 0 then
    return nil
  end
  return siblings[(position - 1 + delta) % count + 1]
end

local function get_next_noncomment_node(node)
  return get_sibling_noncomment_node(node, 'next')
end

local function get_prev_noncomment_node(node)
  return get_sibling_noncomment_node(node, 'prev')
end

function M.goto_top_node_at_cursor()
  goto_node(M.get_top_node_at_cursor())
end

function M.goto_next_top_node()
  local node = M.get_top_node_at_cursor()
  if node then
    goto_node(get_next_noncomment_node(node))
  else
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    goto_node(top_node_near_row(row, 'next'))
  end
end

function M.goto_prev_top_node()
  local node = M.get_top_node_at_cursor()
  if node then
    goto_node(get_prev_noncomment_node(node))
  else
    local row = vim.api.nvim_win_get_cursor(0)[1] - 1
    goto_node(top_node_near_row(row, 'prev'))
  end
end

function M.goto_next_node()
  goto_node(get_next_noncomment_node(vim.treesitter.get_node()))
end

function M.goto_prev_node()
  goto_node(get_prev_noncomment_node(vim.treesitter.get_node()))
end

--- The first ancestor that starts before {row}, {col}.
---
--- Ancestors that start at the cursor (the node itself, and wrappers with the
--- same range) are skipped: jumping to them would leave the cursor where it is,
--- so a second `-` would find the same node again and stall.
local function find_first_parent_before(node, row, col)
  if not node then
    return nil
  end
  local parent = node:parent()
  while parent do
    local start_row, start_col = parent:range()
    if start_row < row or (start_row == row and start_col < col) then
      return parent
    end
    parent = parent:parent()
  end
  return nil
end

function M.goto_parent_node()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local row, col = cursor[1] - 1, cursor[2]
  goto_node(find_first_parent_before(vim.treesitter.get_node(), row, col))
end

function M.goto_child_node()
  local node = vim.treesitter.get_node()
  if not node or node:named_child_count() == 0 then
    return
  end
  goto_node(node:named_child(0))
end

function M.print_node_at_cursor()
  local node = vim.treesitter.get_node()
  if not node then
    print('no treesitter node at cursor')
    return
  end

  vim.fn.setreg('p', vim.treesitter.get_node_text(node, 0))

  print('name:')
  for _, item in ipairs(node:field('name')) do
    print(item)
  end
  print('call:')
  for _, item in ipairs(node:field('call')) do
    print(item:type())
  end
  print('item:')
  for _, item in ipairs(node:field('item')) do
    print(item:type())
  end

  local message = node:type()
  while node:parent() ~= nil do
    message = node:parent():type() .. ' > ' .. message
    node = node:parent()
  end
  print(message)
end

-- exposed for the specs, not part of the editor API
M._internal = {
  top_node_near_row = top_node_near_row,
  get_sibling_noncomment_node = get_sibling_noncomment_node,
}

return M
