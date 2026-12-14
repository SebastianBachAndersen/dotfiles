-- On save, do what PhpStorm does for the project (see lua/user/phpstorm.lua):
-- reformat with the project's code style, then run its File Watchers.
-- PhpStorm's formatter takes a few seconds to start, so it runs after the
-- save, in the background, and the result is saved again.
return {
  'stevearc/conform.nvim',
  event = 'VeryLazy',
  cmd = 'ConformInfo',
  config = function()
    local phpstorm = require('user.phpstorm')

    require('conform').setup({
      formatters_by_ft = {
        -- spy_sql lays out the SQL in package-sql Prepare()/Query() strings
        -- afterwards, as the SPY PhpStorm plugin does (spy.nvim).
        php = { 'phpstorm', 'spy_sql' },
        ['*'] = { 'phpstorm' },
      },
      formatters = {
        spy_sql = require('spy.format').conform,
        phpstorm = {
          command = function()
            return phpstorm.format_command() or 'phpstorm-format-not-found'
          end,
          -- With stdin = false, ctx.filename is the temporary copy, so the
          -- project is found from the buffer's own name.
          args = function(_, ctx)
            local project = phpstorm.project(vim.api.nvim_buf_get_name(ctx.buf))
            return { '-s', project.code_style, '-allowDefaults', '$FILENAME' }
          end,
          stdin = false,
          -- Keep the temporary copy out of the project, where PhpStorm,
          -- git and the language server would see it.
          tmpfile_format = vim.fn.stdpath('cache') .. '/phpstorm-format/tmp/$RANDOM.$FILENAME',
          env = phpstorm.format_env,
          condition = function(_, ctx)
            local path = vim.api.nvim_buf_get_name(ctx.buf)
            return phpstorm.format_command() ~= nil
              and phpstorm.should_format(phpstorm.project(path), path)
          end,
        },
      },
      format_after_save = function(bufnr)
        local path = vim.api.nvim_buf_get_name(bufnr)
        local project = phpstorm.project(path)
        if not project then
          return nil
        end
        local run_watchers = function()
          phpstorm.run_watchers(bufnr)
        end
        if not phpstorm.should_format(project, path) then
          run_watchers()
          return nil
        end
        return { lsp_format = 'never', timeout_ms = 15000 }, run_watchers
      end,
      notify_no_formatters = false,
    })
  end,
}
