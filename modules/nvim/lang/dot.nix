{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.dot-language-server
      ];
    };
}
