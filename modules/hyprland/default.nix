flakeArguments@{ ... }:
let
  username = flakeArguments.config.user.name;
in
{
  config.flake.modules.nixos.hyprland =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      startHyprland = pkgs.writeShellScript "start-hyprland" ''
        exec ${pkgs.systemd}/bin/systemd-cat --identifier=hyprland ${lib.getExe' config.programs.hyprland.package "start-hyprland"}
      '';
      greeterConfiguration = pkgs.runCommand "quickshell-greeter-configuration" { } ''
        mkdir $out
        cp ${../quickshell/greeter.qml} $out/shell.qml
        cp ${pkgs.nixos-icons.src}/logo/nix-snowflake-rainbow.svg $out/nixos-logo.svg
        cp ${../quickshell/PassphraseScreen.qml} $out/PassphraseScreen.qml
        cp ${pkgs.blurred-wallpaper} $out/blurred-wallpaper.png
      '';
      greeter = pkgs.writeShellScript "quickshell-greeter" ''
        export XDG_CACHE_HOME="$XDG_RUNTIME_DIR/cache"
        export XDG_STATE_HOME="$XDG_RUNTIME_DIR/state"
        export GREETER_USER=${username}
        export GREETER_SESSION=${startHyprland}
        export QT_WAYLAND_DISABLE_WINDOWDECORATION=1
        exec ${pkgs.cage}/bin/cage -d -s -- ${pkgs.quickshell}/bin/quickshell --path ${greeterConfiguration}
      '';
    in
    {
      programs.hyprland.enable = true;
      security.pam.services.quickshell = { };
      environment.sessionVariables.NIXOS_OZONE_WL = "1";
      environment.sessionVariables.QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
      fonts.enableDefaultPackages = true;

      services.greetd = {
        enable = true;
        settings = {
          default_session.command = "${greeter}";
          initial_session = {
            command = startHyprland;
            user = username;
          };
        };
      };
    };

  config.flake.modules.homeManager.hyprland =
    { pkgs, ... }:
    {
      dconf.settings."org/gnome/desktop/interface".color-scheme = "prefer-dark";

      home.packages = [
        pkgs.brightnessctl
        pkgs.hyprmoncfg
        pkgs.playerctl
      ];

      home.pointerCursor.enable = true;
      home.pointerCursor.name = "macOS";
      home.pointerCursor.package = pkgs.apple-cursor;
      home.pointerCursor.size = 24;

      wayland.windowManager.hyprland = {
        enable = true;
        configType = "lua";
        package = null;
        portalPackage = null;
        extraLuaFiles.config = ./config.lua;
      };

      systemd.user.services.hyprmoncfgd = {
        Unit = {
          Description = "Hyprland monitor profile daemon";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${pkgs.hyprmoncfg}/bin/hyprmoncfgd";
          Restart = "on-failure";
          RestartSec = 2;
        };
        Install.WantedBy = [ "graphical-session.target" ];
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
