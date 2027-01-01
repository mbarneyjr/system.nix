{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.tflint
        pkgs.tofu-ls
      ];
    };
}
