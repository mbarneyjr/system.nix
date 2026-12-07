{
  perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.nil
        pkgs.nixd
        pkgs.nixfmt
      ];
    };
}
