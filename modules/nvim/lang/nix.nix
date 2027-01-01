{
  config.perSystem =
    { inputs', pkgs, ... }:
    {
      nvim.extraPackages = [
        inputs'.nib.packages.default
        pkgs.nixfmt
      ];
    };
}
