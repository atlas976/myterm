return {
  'nvim-mini/mini.nvim',
  config = function()
    require('mini.ai').setup {
      mappings = {
        around_next = 'aa',
        inside_next = 'ii',
        goto_left = '',
        goto_right = '',
      },
      n_lines = 500,
    }

    require('mini.surround').setup()
    require('mini.pairs').setup()

    local statusline = require 'mini.statusline'
    statusline.setup { use_icons = vim.g.have_nerd_font }

    statusline.section_location = function()
      return '%2l:%-2v'
    end
  end,
}
