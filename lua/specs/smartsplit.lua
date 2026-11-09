return {
  'smart-splits-nvim/smart-splits.nvim',
  version = '^3.0.0',
  lazy = false,
  dependencies = {
    {
      'rawnly/smart-splits-backend-rex',
      main = 'smart-splits-backend-rex',
      opts = {
        bin = '/Users/curist/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex',
      },
    },
    { 'smart-splits-nvim/backend-tmux', main = 'smart-splits-backend-tmux', opts = {} },
  },
  opts = {
    mux = {
      -- tmux is the inner multiplexer when it runs inside Rex.
      backend = { 'smart-splits-backend-tmux', 'smart-splits-backend-rex' },
      warn_if_unusable = false,
    },
    resize = { amount = 3 },
  },
  keys = function()
    local ss = require('smart-splits')
    local si = function(f)
      return function()
        vim.cmd.stopinsert()
        f()
      end
    end
    return {
      {
        '<m-h>',
        si(ss.move_cursor_left),
        mode = { 'n', 'i' },
        desc = 'Move cursor to left pane',
      },
      {
        '<m-j>',
        si(ss.move_cursor_down),
        mode = { 'n', 'i' },
        desc = 'Move cursor to bottom pane',
      },
      {
        '<m-k>',
        si(ss.move_cursor_up),
        mode = { 'n', 'i' },
        desc = 'Move cursor to up pane',
      },
      {
        '<m-l>',
        si(ss.move_cursor_right),
        mode = { 'n', 'i' },
        desc = 'Move cursor to right pane',
      },
      {
        '<m-H>',
        ss.resize_left,
        desc = 'Increase pane size to left',
      },
      {
        '<m-J>',
        ss.resize_down,
        desc = 'Increase pane size to bottom',
      },
      {
        '<m-K>',
        ss.resize_up,
        desc = 'Increase pane size to up',
      },
      {
        '<m-L>',
        ss.resize_right,
        desc = 'Increase pane size to right',
      },
    }
  end,
}
