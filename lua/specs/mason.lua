return {
  {
    'mason-org/mason-lspconfig.nvim',
    event = { 'BufReadPre', 'BufNewFile' },
    dependencies = {
      'mason-org/mason.nvim',
      'neovim/nvim-lspconfig',
    },
    config = function()
      -- ty 1.0 (installed with `uv tool install ty@latest`, deliberately not via mason,
      -- whose registry still pins the 0.0.x beta) is the Python intelligence server.
      -- ruff below owns lint + format; ty mirrors the old muted pyright: no inline
      -- type diagnostics, hover/completion/nav only.
      vim.lsp.config('ty', {
        settings = {
          ty = {
            diagnosticMode = 'off',
          },
        },
      })

      vim.lsp.enable('fennel_ls')
      vim.lsp.enable('gleam')
      -- not in ensure_installed on purpose: mason would install its 0.0.x ty into
      -- its own bin, which it prepends to PATH, shadowing the uv-managed 1.0
      vim.lsp.enable('ty')

      require('mason-lspconfig').setup({
        ensure_installed = {
          'emmylua_ls',
          'ts_ls',
          'gopls',
          'ruff',
          'clojure_lsp',
          'ols', -- odin
        },
      })

      -- mason-lspconfig auto-enables every mason-installed server; pyright is gone, so keep
      -- it explicitly off in case a stray install brings a second Python server back.
      vim.lsp.enable('pyright', false)
    end,
  },
  {
    'williamboman/mason.nvim',
    opts = {
      ui = {
        icons = {
          package_installed = '✓',
          package_pending = '➜',
          package_uninstalled = '✗',
        },
      },
    },
  },
}
