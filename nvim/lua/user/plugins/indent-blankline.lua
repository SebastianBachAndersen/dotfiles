return {
  'lukas-reineke/indent-blankline.nvim',
  main = 'ibl',
  opts = {
    indent = {
      -- Without this, tabs get the 'listchars' tab character (blank)
      -- instead of a guide.
      tab_char = '▎',
    },
    scope = {
      show_start = false,
      -- By default PHP scopes are only classes and functions. Also highlight
      -- the block the cursor is in: { } bodies, switch cases, and multi-line
      -- arrays, argument and parameter lists.
      include = {
        node_type = {
          php = {
            'compound_statement',
            'colon_block',
            'case_statement',
            'default_statement',
            'match_block',
            'array_creation_expression',
            'arguments',
            'formal_parameters',
          },
        },
      },
    },
    exclude = {
      filetypes = {
        'dashboard',
      },
    },
  }
}
