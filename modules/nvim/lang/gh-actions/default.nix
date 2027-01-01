{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.actionlint
        pkgs.actions-languageserver
      ];
    };
}
