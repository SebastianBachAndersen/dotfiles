-- nvim-treesitter's main branch: installs parsers and queries only.
-- Highlighting and indentation are switched on per buffer below.
-- Needs the tree-sitter CLI and a C compiler to build parsers.
local parsers = {
  'arduino',
  'bash',
  'blade',
  'comment',
  'css',
  'diff',
  'dockerfile',
  'git_config',
  'git_rebase',
  'gitattributes',
  'gitcommit',
  'gitignore',
  'go',
  'html',
  'http',
  'ini',
  'javascript',
  'json',
  'lua',
  'make',
  'markdown',
  'markdown_inline',
  'passwd',
  'php',
  'phpdoc',
  'python',
  'regex',
  'ruby',
  'rust',
  'sql',
  'svelte',
  'tsx',
  'typescript',
  'vim',
  'vimdoc',
  'vue',
  'xml',
  'yaml',
}

-- Filetypes where treesitter indentation does worse than the default.
local no_ts_indent = { yaml = true }

return {
  {
    'nvim-treesitter/nvim-treesitter',
    branch = 'main',
    lazy = false, -- the main branch does not support lazy-loading
    build = ':TSUpdate',
    config = function()
      local ts = require('nvim-treesitter')
      ts.install(parsers)

      vim.filetype.add({
        pattern = {
          ['.*%.blade%.php'] = 'blade',
        },
      })

      local function start(buf, lang)
        if not pcall(vim.treesitter.start, buf, lang) then
          return
        end
        if not no_ts_indent[vim.bo[buf].filetype] then
          vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end

      vim.api.nvim_create_autocmd('FileType', {
        group = vim.api.nvim_create_augroup('user_treesitter', { clear = true }),
        callback = function(args)
          local lang = vim.treesitter.language.get_lang(args.match)
          if not lang then
            return
          end
          if vim.list_contains(ts.get_installed(), lang) then
            start(args.buf, lang)
          elseif vim.list_contains(ts.get_available(), lang) then
            -- Install missing parsers on first use, then start.
            ts.install(lang):await(vim.schedule_wrap(function()
              if vim.api.nvim_buf_is_valid(args.buf) then
                start(args.buf, lang)
              end
            end))
          end
        end,
      })
    end,
  },
  {
    'nvim-treesitter/nvim-treesitter-textobjects',
    branch = 'main',
    event = 'VeryLazy',
    config = function()
      require('nvim-treesitter-textobjects').setup({
        select = {
          lookahead = true,
        },
      })

      local select = function(query)
        return function()
          require('nvim-treesitter-textobjects.select').select_textobject(query, 'textobjects')
        end
      end
      vim.keymap.set({ 'x', 'o' }, 'if', select('@function.inner'))
      vim.keymap.set({ 'x', 'o' }, 'af', select('@function.outer'))
      vim.keymap.set({ 'x', 'o' }, 'ia', select('@parameter.inner'))
      vim.keymap.set({ 'x', 'o' }, 'aa', select('@parameter.outer'))
    end,
  },
  {
    'JoosepAlviste/nvim-ts-context-commentstring',
    event = 'VeryLazy',
    opts = {
      custom_calculation = function(node, language_tree)
        if vim.bo.filetype == 'blade' and language_tree._lang ~= 'javascript' then
          return '{{-- %s --}}'
        end
      end,
    },
  },
}
