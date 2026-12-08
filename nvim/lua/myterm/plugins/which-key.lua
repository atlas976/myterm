return {
  'folke/which-key.nvim',
  event = 'VimEnter',
  opts = {
    delay = 0,
    icons = { mappings = vim.g.have_nerd_font },
    spec = {
      { '<leader>s', group = '[S]earch', mode = { 'n', 'v' } },
      { '<leader>t', group = '[T]oggle' },
      { 'gr', group = 'LSP Actions', mode = { 'n' } },
      { 'gc', hidden = true, mode = { 'n', 'x', 'o' } },
      { "g'", hidden = true, mode = { 'n', 'x', 'o' } },
      { 'g`', hidden = true, mode = { 'n', 'x', 'o' } },
      { 'gt', hidden = true, mode = { 'n', 'x' } },
      { 'gT', hidden = true, mode = { 'n', 'x' } },
      { 'g%', hidden = true, mode = { 'n', 'x' } },
      { 'g,', hidden = true, mode = { 'n', 'x' } },
      { 'g;', hidden = true, mode = { 'n', 'x' } },
      { 'g[', hidden = true, mode = { 'n', 'x' } },
      { 'g]', hidden = true, mode = { 'n', 'x' } },
    },
  },
}
