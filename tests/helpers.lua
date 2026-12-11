local M = {}

--- Creates a parsed scratch buffer with `lines`, makes it the current buffer
--- and returns it. Positions in tests are 0-based: { row, col }.
function M.buf(lines, filetype)
  filetype = filetype or 'lua'
  vim.cmd('silent! %bwipeout!')
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buf)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].filetype = filetype
  local parser = vim.treesitter.get_parser(buf, filetype)
  if parser then
    parser:parse()
  end
  return buf
end

--- Moves the cursor with a 0-based position.
function M.cursor(row, col)
  vim.api.nvim_win_set_cursor(0, { row + 1, col })
end

--- The cursor position, 0-based.
function M.pos()
  local cursor = vim.api.nvim_win_get_cursor(0)
  return { cursor[1] - 1, cursor[2] }
end

--- Types keys as if the user did, and waits for them to run.
function M.feed(keys)
  vim.api.nvim_feedkeys(vim.keycode(keys), 'x', false)
end

return M
