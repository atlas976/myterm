local function copilot_action(action)
  return function()
    local suggestion = package.loaded['copilot.suggestion']
    if suggestion and suggestion.is_visible() then
      suggestion[action]()
      return true
    end
  end
end

return {
  'saghen/blink.cmp',
  event = 'VimEnter',
  version = '1.*',
  dependencies = {
    {
      'L3MON4D3/LuaSnip',
      version = '2.*',
      build = (function()
        if vim.fn.has 'win32' == 1 or vim.fn.executable 'make' == 0 then
          return
        end

        return 'make install_jsregexp'
      end)(),
      opts = {},
    },
  },
  opts = {
    keymap = {
      preset = 'none',
      ['<Tab>'] = { 'select_next', copilot_action 'next', 'fallback' },
      ['<Esc><Esc>'] = { 'cancel', copilot_action 'dismiss', 'fallback' },
      ['<F17>'] = { 'select_and_accept', copilot_action 'accept', 'fallback' },
    },
    appearance = {
      nerd_font_variant = 'mono',
    },
    completion = {
      documentation = { auto_show = true, auto_show_delay_ms = 500 },
    },
    sources = {
      default = { 'lsp', 'path', 'snippets', 'buffer' },
    },
    snippets = { preset = 'luasnip' },
    fuzzy = { implementation = 'lua' },
    signature = { enabled = true },
  },
}
