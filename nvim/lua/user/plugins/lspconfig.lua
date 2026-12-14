return {
  'neovim/nvim-lspconfig',
  event = 'VeryLazy',
  dependencies = {
    'mason-org/mason.nvim',
    'mason-org/mason-lspconfig.nvim',
    'b0o/schemastore.nvim',
    'hrsh7th/cmp-nvim-lsp',
  },
  config = function()
    -- Mason installs the servers below into its own bin directory.
    require('mason').setup({
      ui = {
        height = 0.8,
      },
    })
    require('mason-lspconfig').setup({
      ensure_installed = { 'phpantom_lsp', 'ts_ls', 'tailwindcss', 'jsonls' },
      -- Servers are enabled explicitly below, so a server installed through
      -- Mason for something else is not started by accident.
      automatic_enable = false,
    })

    -- Defaults for every server. nvim-lspconfig supplies each server's cmd,
    -- filetypes and root markers; these calls only add to them.
    vim.lsp.config('*', {
      capabilities = require('cmp_nvim_lsp').default_capabilities(),
    })

    -- PHP: PHPantom (https://github.com/PHPantom-dev/phpantom_lsp).
    -- Per-project settings, such as PHPStan, go in .phpantom.toml
    -- (`phpantom_lsp init` writes a starter file).

    -- Rust: rust-analyzer comes from rustup/cargo, not Mason.

    -- nvim-lspconfig falls back to any .git root, which starts Tailwind in
    -- every PHP repository. Only start it where Tailwind is set up.
    vim.lsp.config('tailwindcss', {
      root_dir = function(bufnr, on_dir)
        local fname = vim.api.nvim_buf_get_name(bufnr)
        local markers = require('lspconfig.util').insert_package_json({
          'tailwind.config.js',
          'tailwind.config.cjs',
          'tailwind.config.mjs',
          'tailwind.config.ts',
        }, 'tailwindcss', fname)
        local found = vim.fs.find(markers, { path = fname, upward = true })[1]
        if found then
          on_dir(vim.fs.dirname(found))
        end
      end,
    })

    vim.lsp.config('jsonls', {
      settings = {
        json = {
          schemas = require('schemastore').json.schemas(),
          validate = { enable = true },
        },
      },
    })

    vim.lsp.enable({ 'phpantom_lsp', 'rust_analyzer', 'ts_ls', 'tailwindcss', 'jsonls' })

    -- Neovim 0.11+ maps grn, gra, grr, gri, grt and grx by default. They make
    -- the gr mapping below wait for 'timeoutlen', so remove them.
    for _, lhs in ipairs({ 'grn', 'gra', 'grr', 'gri', 'grt', 'grx' }) do
      pcall(vim.keymap.del, { 'n', 'x' }, lhs)
    end

    -- Keymaps
    vim.keymap.set('n', '<Leader>d', vim.diagnostic.open_float)
    vim.keymap.set('n', '[d', function() vim.diagnostic.jump({ count = -1, float = true }) end)
    vim.keymap.set('n', ']d', function() vim.diagnostic.jump({ count = 1, float = true }) end)
    vim.keymap.set('n', 'gd', ':Telescope lsp_definitions<CR>')
    vim.keymap.set({ 'n', 'x' }, 'ga', vim.lsp.buf.code_action)
    vim.keymap.set('n', 'gi', ':Telescope lsp_implementations<CR>')
    vim.keymap.set('n', 'gr', ':Telescope lsp_references<CR>')
    vim.keymap.set('n', '<Leader>lr', ':lsp restart<CR>', { silent = true })
    vim.keymap.set('n', 'K', vim.lsp.buf.hover)
    -- spy.nvim renames SQL placeholders and binding keys with its own server
    -- alone, and everything else with the other servers.
    vim.keymap.set('n', '<Leader>rn', function() require('spy').rename() end)

    -- Commands
    vim.api.nvim_create_user_command('Format', function() vim.lsp.buf.format({ timeout_ms = 5000 }) end, {})

    -- Diagnostic configuration
    vim.diagnostic.config({
      virtual_text = false,
      float = {
        source = true,
      },
      signs = {
        text = {
          -- Nerd Font icons.
          [vim.diagnostic.severity.ERROR] = '\u{f057}',
          [vim.diagnostic.severity.WARN] = '\u{f071}',
          [vim.diagnostic.severity.INFO] = '\u{f05a}',
          [vim.diagnostic.severity.HINT] = '\u{f059}',
        },
      },
    })
  end,
}
