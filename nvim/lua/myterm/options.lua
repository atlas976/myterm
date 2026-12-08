vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.g.have_nerd_font = true

vim.o.number = true
vim.o.relativenumber = true
vim.o.mouse = 'a'
vim.o.showmode = false
vim.o.breakindent = true
vim.o.expandtab = true
vim.o.tabstop = 2
vim.o.softtabstop = 2
vim.o.shiftwidth = 2
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 250
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true

vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }

vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)

local function wrap_diagnostic(diagnostic)
  local message = diagnostic.message
  if diagnostic.code then
    message = tostring(diagnostic.code) .. ': ' .. message
  end

  local width
  local source_line = vim.api.nvim_buf_get_lines(diagnostic.bufnr, diagnostic.lnum, diagnostic.lnum + 1, false)[1] or ''
  local column = vim.fn.strdisplaywidth(source_line:sub(1, diagnostic.col))
  for _, window in ipairs(vim.fn.win_findbuf(diagnostic.bufnr)) do
    local info = vim.fn.getwininfo(window)[1]
    local available = vim.api.nvim_win_get_width(window) - info.textoff - column - 6
    width = math.min(width or available, available)
  end
  width = math.max(1, width or 80)

  local lines = {}
  local line = ''
  local line_width = 0
  for character in message:gmatch('[%z\1-\127\194-\244][\128-\191]*') do
    local character_width = vim.fn.strdisplaywidth(character)
    if character == '\n' or (line_width + character_width > width and line ~= '') then
      table.insert(lines, line)
      line = ''
      line_width = 0
    end
    if character ~= '\n' then
      line = line .. character
      line_width = line_width + character_width
    end
  end
  table.insert(lines, line)
  return table.concat(lines, '\n')
end

vim.diagnostic.config {
  update_in_insert = false,
  severity_sort = true,
  float = { border = 'rounded', source = 'if_many' },
  underline = { severity = { min = vim.diagnostic.severity.WARN } },
  virtual_text = false,
  virtual_lines = { format = wrap_diagnostic },
  jump = { float = true },
}

vim.api.nvim_create_autocmd('WinResized', {
  callback = function()
    for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
      if vim.api.nvim_buf_is_loaded(buffer) then
        vim.diagnostic.show(nil, buffer)
      end
    end
  end,
})
