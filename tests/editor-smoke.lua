local ok, err = pcall(function()
  vim.opt.runtimepath:prepend('modules/home/core/neovim')
  dofile('modules/home/core/neovim/init.lua')
  assert(vim.g.mapleader == ' ')
  assert(vim.opt.shiftwidth:get() == 2)
  assert(vim.fn.maparg('<leader>y', 'n') == '"+y')
  assert(vim.fn.maparg('<leader>p', 'n') == '"+p')
  assert(package.loaded['config.core'])
  assert(package.loaded['config.languages'])
  assert(package.loaded['config.completion'])
  assert(package.loaded['config.ui'])
  assert(package.loaded['config.debug'])
  local dap = require('dap')
  assert(dap.adapters.lldb.type == 'executable')
  assert(dap.adapters.lldb.command == 'lldb-dap')
  assert(dap.adapters.lldb.args == nil)
  for _, language in ipairs({ 'zig', 'c', 'cpp' }) do
    assert(dap.configurations[language][1].type == 'lldb')
  end

  assert(vim.fn.maparg('[d', 'n') ~= '' and vim.fn.maparg(']d', 'n') ~= '')
  assert(vim.lsp.config.nixd.settings.nixd.formatting.command[1] == 'alejandra')
  local client = {}
  local calls = 0
  function client:notify(method, params, buf)
    calls = calls + 1
    assert(self == client and method == 'textDocument/didOpen' and params and buf == 7)
    return false
  end
  vim.lsp.config.gdscript.on_attach(client)
  assert(client:notify('textDocument/didClose', {}, 7))
  assert(client:notify('textDocument/didOpen', {}, 7) == false and calls == 1)

  local notify = vim.notify
  local failure
  vim.notify = function(message, level)
    if level == vim.log.levels.ERROR then failure = message end
  end
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_name(buf, vim.fn.tempname() .. '/missing/file')
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { 'unsaved' })
  vim.api.nvim_exec_autocmds('InsertLeave', { buffer = buf })
  assert(vim.bo.modified and failure and failure:find('Autosave failed', 1, true))
  vim.bo.modified = false

  local system = vim.fn.system
  for extension, formatter in pairs({ gd = 'gdscript-formatter', cs = 'csharpier' }) do
    failure = nil
    local file = vim.fn.tempname() .. ' fixture.' .. extension
    vim.api.nvim_buf_set_name(buf, file)
    vim.fn.system = function(argv)
      assert(argv[1] == formatter and argv[3] == file)
      return system({ 'false' })
    end
    vim.api.nvim_exec_autocmds('BufWritePost', { buffer = buf })
    assert(failure and failure:find(formatter .. ' failed', 1, true))
  end
  vim.fn.system = system
  vim.notify = notify
end)
if not ok then
  io.stderr:write(tostring(err) .. '\n')
  vim.cmd('cquit 1')
end
vim.cmd('qa!')
