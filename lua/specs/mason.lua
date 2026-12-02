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
      -- whose registry still pins the 0.0.x beta) is the only Python tool in the editor:
      -- diagnostics, hover, completion, nav. No formatter on purpose -- ty has none, and
      -- ruff is uninstalled rather than left half-wired.
      vim.lsp.config('ty', {
        settings = {
          ty = {
            diagnosticMode = 'openFilesOnly',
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
          'clojure_lsp',
          'ols', -- odin
        },
      })

      -- No second Python server: with pyright and ruff uninstalled, these are guards so a
      -- stray `:MasonInstall` cannot have mason-lspconfig's automatic_enable bring either back.
      vim.lsp.enable('pyright', false)
      vim.lsp.enable('ruff', false)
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
