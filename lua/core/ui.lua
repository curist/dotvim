-- nvim's own message and cmdline UI (:h ui2). Still experimental upstream, hence
-- the private module path.
require('vim._core.ui2').enable({
  msg = {
    targets = {
      -- bottom right float, gone after 'messagesopt' timeout
      default = 'msg',
      -- expanded cmdline, stays until the next key
      typed_cmd = 'cmd',
      list_cmd = 'cmd',
      shell_cmd = 'cmd',
      shell_out = 'cmd',
      shell_err = 'cmd',
      shell_ret = 'cmd',
    },
  },
})

vim.keymap.set('n', '<leader>nl', 'g<', { desc = 'Last message' })
vim.keymap.set('n', '<leader>nh', '<cmd>messages<cr>', { desc = 'Message history' })
vim.keymap.set('n', '<leader>na', '<cmd>messages<cr>', { desc = 'All messages' })

vim.api.nvim_create_autocmd('LspProgress', {
  group = vim.api.nvim_create_augroup('lsp_progress', { clear = true }),
  callback = function(ev)
    local value = ev.data.params.value
    local done = value.kind == 'end'
    vim.api.nvim_echo({ { value.message or (done and 'done' or '') } }, false, {
      id = ('lsp.%d.%s'):format(ev.data.client_id, ev.data.params.token),
      kind = 'progress',
      source = 'vim.lsp',
      title = value.title,
      status = done and 'success' or 'running',
      percent = value.percentage,
    })
  end,
})
