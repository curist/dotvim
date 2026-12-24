-- Tells the Rex terminal which directory nvim is in, the way shells do: with an
-- OSC 7 escape sequence. Rex keeps it as the pane's reported directory.
local M = {}

--- Whether nvim draws straight to a Rex pane. tmux inherits REX_BLOCK, but
--- there the sequence would reach tmux instead.
function M.is_inside()
  return vim.env.REX_BLOCK ~= nil and vim.env.TMUX == nil
end

function M.osc7(path)
  local encoded = vim.uri_from_fname(path):gsub('^file://', '')
  return '\27]7;file://' .. vim.uv.os_gethostname() .. encoded .. '\27\\'
end

function M.report_cwd()
  vim.api.nvim_ui_send(M.osc7(vim.fn.getcwd()))
end

--- Withdraws the report: fish does not send its own, so nvim's last directory
--- would otherwise outlive nvim.
function M.clear_cwd()
  vim.api.nvim_ui_send('\27]7;\27\\')
end

function M.setup()
  if not M.is_inside() then
    return
  end
  local group = vim.api.nvim_create_augroup('rex_cwd', { clear = true })
  vim.api.nvim_create_autocmd({ 'UIEnter', 'VimResume', 'DirChanged' }, {
    group = group,
    pattern = '*',
    callback = M.report_cwd,
  })
  vim.api.nvim_create_autocmd({ 'VimSuspend', 'VimLeavePre' }, {
    group = group,
    pattern = '*',
    callback = M.clear_cwd,
  })
end

return M
