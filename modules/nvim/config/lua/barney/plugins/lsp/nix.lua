vim.lsp.config("nib", {
  cmd = { "nib", "lsp" },
  filetypes = { "nix" },
  root_markers = { ".nib.toml", ".nib", "flake.nix", ".git" },
})
vim.lsp.enable("nib")
