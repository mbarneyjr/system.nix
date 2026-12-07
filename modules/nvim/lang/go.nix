{
  perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.gopls
      ];
    };
}
