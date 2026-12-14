-- SPY features from the PhpStorm plugin (spy-jetbrains-plugin): package-sql
-- binding navigation and warnings, React API navigation, and the SPY SQL
-- formatter (wired into conform in conform.lua).
-- Uses the checkout in ~/repos/spy.nvim when it exists (dev = true).
return {
  'SebastianBachAndersen/spy.nvim',
  url = 'git@github.com:SebastianBachAndersen/spy.nvim.git',
  dev = true,
  ft = { 'php', 'typescript', 'typescriptreact' },
  build = 'cd formatter && ./gradlew --quiet jar',
  opts = {},
}
