return {
  'petertriho/nvim-scrollbar',
  opts = {
    exclude = {
      filetypes = { ['neo-tree'] = true },
    },
    marks = {
      Cursor = {
        text = " ",
        priority = 99,
      },
    },
    scrollbar = {
      -- visibility = "active",
      thumb = {
        blend = 90,
        highlight = "Cursor",
      },
    },
  }
}
