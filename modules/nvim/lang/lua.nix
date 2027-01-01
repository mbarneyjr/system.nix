{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.lua-language-server
        pkgs.stylua
      ];
    };
}
