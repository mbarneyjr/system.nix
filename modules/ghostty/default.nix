{ ... }:
{
  config.flake.modules.homeManager.ghostty =
    { lib, pkgs, ... }:
    {
      home.packages = lib.optional pkgs.stdenv.hostPlatform.isLinux pkgs.ghostty;
      home.file.ghostty = {
        enable = true;
        text = builtins.readFile ./config + ''
          font-size = ${if pkgs.stdenv.hostPlatform.isLinux then "14" else "20"}
        '';
        target = ".config/ghostty/config";
      };
    };
}
