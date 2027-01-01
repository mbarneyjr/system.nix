{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim = {
        plugins = with pkgs.vimPlugins; [
          copilot-lua
        ];
        extraPackages = [
          pkgs.copilot-language-server
        ];
      };
    };
}
