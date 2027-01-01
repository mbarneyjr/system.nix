{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim = {
        plugins = [
          pkgs.vimPlugins.tsc-nvim
        ];
        extraPackages = [
          pkgs.typescript-language-server
          pkgs.vscode-js-debug
        ];
      };
    };
}
