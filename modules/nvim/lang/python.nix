{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.pyright
        pkgs.black
        pkgs.usort
      ];
    };
}
