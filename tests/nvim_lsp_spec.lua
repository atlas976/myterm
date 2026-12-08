local failures = {}
local configured_servers = {}
local enabled_servers = {}
local mason_lspconfig_options = nil

local function check(condition, message)
  if not condition then
    table.insert(failures, message)
  end
end

package.preload['blink.cmp'] = function()
  return {
    get_lsp_capabilities = function()
      return {
        textDocument = {
          completion = {
            completionItem = {
              snippetSupport = true,
            },
          },
        },
      }
    end,
  }
end

package.preload['mason-tool-installer'] = function()
  return {
    setup = function() end,
  }
end

package.preload['mason-lspconfig'] = function()
  return {
    setup = function(options)
      mason_lspconfig_options = options
    end,
  }
end

vim.lsp.config = function(name, config)
  configured_servers[name] = config
end

vim.lsp.enable = function(servers)
  for _, server in ipairs(servers) do
    enabled_servers[server] = true
  end
end

local root_dir = assert(os.getenv 'REPO_DIR', 'REPO_DIR must be set')
local specification = dofile(root_dir .. '/nvim/lua/myterm/plugins/lsp.lua')
specification.config()

for _, server in ipairs { 'clangd', 'pyright', 'ts_ls', 'vhdl_ls', 'texlab', 'lua_ls' } do
  check(configured_servers[server] ~= nil, server .. ' should be configured through vim.lsp.config')
  check(enabled_servers[server] == true, server .. ' should be enabled through vim.lsp.enable')
end

check(
  configured_servers.clangd
    and configured_servers.clangd.capabilities
    and configured_servers.clangd.capabilities.textDocument.completion.completionItem.snippetSupport == true,
  'Blink completion capabilities should be applied to each server'
)
check(
  configured_servers.texlab
    and configured_servers.texlab.settings
    and configured_servers.texlab.settings.texlab.chktex.onEdit == true,
  'Texlab settings should be preserved'
)
check(
  configured_servers.lua_ls
    and configured_servers.lua_ls.settings
    and configured_servers.lua_ls.settings.Lua.format.enable == false,
  'Lua language server settings should be preserved'
)
check(
  configured_servers.lua_ls
    and configured_servers.lua_ls.cmd[2] == '--logpath=' .. vim.fn.stdpath 'cache' .. '/lua-language-server/log'
    and configured_servers.lua_ls.cmd[3] == '--metapath=' .. vim.fn.stdpath 'cache' .. '/lua-language-server/meta',
  'Lua language server logs and metadata should be stored outside the Mason package directory'
)
check(
  mason_lspconfig_options and mason_lspconfig_options.automatic_enable == false,
  'mason-lspconfig automatic enable should be disabled to avoid default configs overriding custom configs'
)
check(
  not (mason_lspconfig_options and mason_lspconfig_options.handlers),
  'legacy mason-lspconfig handlers should not be used'
)

local readme = table.concat(vim.fn.readfile(root_dir .. '/README.md'), '\n')
local example = readme:match('```toml\n%[libraries%]\n(.-)\n```') or ''
local library = example:match('^([%w_]+)%.files%s*=')
check(library and library:lower() ~= 'work', 'the README must map VHDL files to a named library other than work')

local buffer = vim.api.nvim_get_current_buf()
local other_buffer = vim.api.nvim_create_buf(false, true)
local function fire(event, bufnr, client_id)
  vim.api.nvim_exec_autocmds(event, { buffer = bufnr, data = { client_id = client_id } })
end

local function highlight_count(bufnr)
  return #vim.api.nvim_get_autocmds { group = 'myterm-lsp-highlight', event = 'CursorHold', buffer = bufnr }
end

local highlight_method = 'textDocument/documentHighlight'
local function client_supports_method(client, method)
  return client.id ~= 4 and method == highlight_method
end
vim.lsp.get_client_by_id = function(id)
  return { id = id, supports_method = client_supports_method }
end
local active_clients = { [buffer] = { 1, 2, 4 }, [other_buffer] = { 3 } }
vim.lsp.get_clients = function(filter)
  local clients = vim.tbl_map(vim.lsp.get_client_by_id, active_clients[filter.bufnr])
  return vim.tbl_filter(function(client)
    return not filter.method or client:supports_method(filter.method)
  end, clients)
end

fire('LspAttach', buffer, 1)
fire('LspAttach', buffer, 2)
fire('LspAttach', other_buffer, 3)
check(highlight_count(buffer) == 1, 'multiple clients should share one highlight callback per event')
fire('LspDetach', buffer, 1)
check(highlight_count(buffer) == 1, 'highlighting should survive while another supporting client is attached')
active_clients[buffer] = { 2, 4 }
fire('LspDetach', buffer, 2)
check(highlight_count(buffer) == 0, 'detaching the last supporting client should remove the highlight callback')
check(highlight_count(other_buffer) == 1, 'detaching in one buffer should preserve callbacks in other buffers')

if #failures > 0 then
  for _, failure in ipairs(failures) do
    io.stderr:write('FAIL: ' .. failure .. '\n')
  end
  vim.cmd 'cquit 1'
end

print 'Neovim LSP configuration test passed'
vim.cmd 'qa!'
