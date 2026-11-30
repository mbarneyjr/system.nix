local root = os.getenv("HOME") .. "/system.nix"

vim.api.nvim_create_autocmd("LspAttach", {
  callback = function(args)
    local client = vim.lsp.get_client_by_id(args.data.client_id)
    if not client or client.name ~= "nixd" or client.root_dir ~= root then
      return
    end
    client.settings.nixd.options = {
      home_manager = {
        expr = '(builtins.getFlake "' .. root .. '").darwinConfigurations.aarch64.options.home-manager.users.type.getSubOptions []',
      },
      nix_darwin = {
        expr = '(builtins.getFlake "' .. root .. '").darwinConfigurations.aarch64.options',
      },
    }
    client:notify("workspace/didChangeConfiguration", { settings = client.settings })
  end,
})

if vim.env.QML_IMPORT_PATH and vim.fn.executable("qmlls") == 1 then
  vim.lsp.config("qmlls", { cmd = { "qmlls", "-E" } })
  vim.lsp.enable("qmlls")
end

if vim.fn.executable("qmlformat") == 1 then
  vim.api.nvim_create_autocmd("BufWritePost", {
    pattern = "*.qml",
    callback = function(args)
      vim.system({ "qmlformat", "-i", args.file }, {}, function(obj)
        if obj.code == 0 then
          vim.schedule(function()
            vim.cmd.checktime(args.buf)
          end)
        end
      end)
    end,
  })
end
