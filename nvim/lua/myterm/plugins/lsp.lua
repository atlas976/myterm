local function latexmk_executable()
  if vim.fn.executable 'latexmk' == 1 then
    return 'latexmk'
  end

  local macos_texlive_path = '/Library/TeX/texbin/latexmk'
  if vim.fn.executable(macos_texlive_path) == 1 then
    return macos_texlive_path
  end

  return 'latexmk'
end

local function texlab_root_dir(bufnr, on_dir)
  local filename = vim.api.nvim_buf_get_name(bufnr)
  local root = vim.fs.root(filename, { '.latexmkrc', 'latexmkrc', 'Tectonic.toml', '.git' }) or vim.fs.dirname(filename)
  on_dir(root)
end

return {
  'neovim/nvim-lspconfig',
  dependencies = {
    {
      'mason-org/mason.nvim',
      opts = {},
    },
    'mason-org/mason-lspconfig.nvim',
    'WhoIsSethDaniel/mason-tool-installer.nvim',
    { 'j-hui/fidget.nvim', opts = {} },
  },
  config = function()
    local highlight_group = vim.api.nvim_create_augroup('myterm-lsp-highlight', { clear = true })
    local highlight_method = 'textDocument/documentHighlight'

    vim.api.nvim_create_autocmd('LspAttach', {
      group = vim.api.nvim_create_augroup('myterm-lsp-attach', { clear = true }),
      callback = function(event)
        local map = function(keys, func, desc, mode)
          vim.keymap.set(mode or 'n', keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
        end

        map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

        local client = vim.lsp.get_client_by_id(event.data.client_id)
        if client and client:supports_method(highlight_method, event.buf) then
          vim.api.nvim_clear_autocmds { group = highlight_group, buffer = event.buf }

          vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
            buffer = event.buf,
            group = highlight_group,
            callback = vim.lsp.buf.document_highlight,
          })

          vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
            buffer = event.buf,
            group = highlight_group,
            callback = vim.lsp.buf.clear_references,
          })

          vim.api.nvim_create_autocmd('LspDetach', {
            buffer = event.buf,
            group = highlight_group,
            callback = function(detach)
              -- The departing client can still be listed during LspDetach.
              for _, remaining in ipairs(vim.lsp.get_clients { bufnr = detach.buf, method = highlight_method }) do
                if remaining.id ~= detach.data.client_id then
                  return
                end
              end

              vim.lsp.util.buf_clear_references(detach.buf)
              vim.api.nvim_clear_autocmds { group = highlight_group, buffer = detach.buf }
            end,
          })
        end
      end,
    })

    local servers = {
      clangd = {},
      pyright = {},
      ts_ls = {},
      vhdl_ls = {
        root_markers = { 'vhdl_ls.toml', '.vhdl_ls.toml', '.git' },
      },
      texlab = {
        root_dir = texlab_root_dir,
        settings = {
          texlab = {
            build = {
              executable = latexmk_executable(),
              args = { '-pdf', '-interaction=nonstopmode', '-synctex=1', '%f' },
              onSave = true,
              forwardSearchAfter = false,
            },
            chktex = {
              onOpenAndSave = true,
              onEdit = true,
            },
          },
        },
      },
      lua_ls = {
        cmd = {
          'lua-language-server',
          '--logpath=' .. vim.fn.stdpath 'cache' .. '/lua-language-server/log',
          '--metapath=' .. vim.fn.stdpath 'cache' .. '/lua-language-server/meta',
        },
        on_init = function(client)
          client.server_capabilities.documentFormattingProvider = false

          if client.workspace_folders then
            local path = client.workspace_folders[1].name
            if path ~= vim.fn.stdpath 'config' and (vim.uv.fs_stat(path .. '/.luarc.json') or vim.uv.fs_stat(path .. '/.luarc.jsonc')) then
              return
            end
          end

          client.config.settings.Lua = vim.tbl_deep_extend('force', client.config.settings.Lua, {
            runtime = {
              version = 'LuaJIT',
              path = { 'lua/?.lua', 'lua/?/init.lua' },
            },
            workspace = {
              checkThirdParty = false,
              library = vim.tbl_extend('force', vim.api.nvim_get_runtime_file('', true), {
                '${3rd}/luv/library',
                '${3rd}/busted/library',
              }),
            },
          })
        end,
        settings = {
          Lua = {
            format = { enable = false },
          },
        },
      },
    }

    local ensure_installed = vim.tbl_keys(servers)
    table.sort(ensure_installed)
    vim.list_extend(ensure_installed, {
      'stylua',
      'vhdl-style-guide',
    })

    require('mason-tool-installer').setup { ensure_installed = ensure_installed }

    local capabilities = vim.lsp.protocol.make_client_capabilities()
    capabilities = vim.tbl_deep_extend('force', capabilities, require('blink.cmp').get_lsp_capabilities())

    local server_names = vim.tbl_keys(servers)
    table.sort(server_names)

    for _, server_name in ipairs(server_names) do
      local server = servers[server_name]
      server.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server.capabilities or {})
      vim.lsp.config(server_name, server)
    end

    require('mason-lspconfig').setup { automatic_enable = false }
    vim.lsp.enable(server_names)
  end,
}
