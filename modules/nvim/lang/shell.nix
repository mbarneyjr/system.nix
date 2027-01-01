{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.bash-language-server
        pkgs.shellcheck
        pkgs.shfmt
      ];
    };
}
