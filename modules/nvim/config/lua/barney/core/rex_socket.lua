if vim.env.REX_BLOCK and not vim.env.NVIM then
  local directory = vim.fn.stdpath("state") .. "/rex"
  local socket = directory .. "/" .. vim.env.REX_BLOCK:gsub("^block:", "") .. ".sock"
  vim.fn.mkdir(directory, "p")
  vim.fn.delete(socket)
  vim.fn.serverstart(socket)
end
