{ config, ... }:
let
  username = config.user.name;
in
{
  flake.modules.nixos.hyprland =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      startHyprland = lib.getExe' config.programs.hyprland.package "start-hyprland";
    in
    {
      programs.hyprland.enable = true;
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
      fonts.enableDefaultPackages = true;

      services.greetd = {
        enable = true;
        settings = {
          default_session.command = "${pkgs.greetd}/bin/agreety --cmd ${startHyprland}";
          initial_session = {
            command = startHyprland;
            user = username;
          };
        };
      };
    };

  flake.modules.homeManager.hyprland = {
    dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

    wayland.windowManager.hyprland = {
      enable = true;
      configType = "lua";
      package = null;
      portalPackage = null;
      extraLuaFiles.config = ./config.lua;
    };

    services.hyprpaper = {
      enable = true;
      settings = {
        splash = false;
        wallpaper = {
          monitor = "";
          path = "${../../assets/orion-nebula.jxl}";
        };
      };
    };
  };
}
