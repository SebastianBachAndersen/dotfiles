return {
    'Mofiqul/vscode.nvim',
    lazy = false,
    priority = 1000,
    opts = {},
    config = function (plugin, opts)
        vim.o.background = 'dark'
        local c = require('vscode.colors').get_colors()
        require('vscode').setup({
            -- Alternatively set style in setup
            -- style = 'light'

            -- Enable transparent background
            transparent = true,

            -- Enable italic comment
            italic_comments = true,

            -- Disable nvim-tree background color
            disable_nvimtree_bg = true,

            -- Override colors (see ./lua/vscode/colors.lua)
            color_overrides = {
            },

            -- Override highlight groups (see ./lua/vscode/theme.lua)
            group_overrides = {
                -- this supports the same val table as vim.api.nvim_set_hl
                -- use colors from this colorscheme by requiring vscode.colors!
                Cursor = { fg='#223E55', bg=c.d_green_70, bold=true },
                -- vscode.nvim made local variables plain text (#D4D4D4) in
                -- Sept 2026. Keep them light blue like parameters and properties.
                ['@variable'] = { fg=c.d_blue_110 },
            }
        })
        require('vscode').load('dark')
        vim.cmd.colorscheme('vscode')
    end,

}
