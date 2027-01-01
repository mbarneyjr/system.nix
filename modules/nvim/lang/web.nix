{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.vscode-langservers-extracted
        pkgs.tailwindcss-language-server
        pkgs.prettier
      ];
    };
}
