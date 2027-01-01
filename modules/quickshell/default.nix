{ inputs, ... }:
{
  config.flake.devShellPackages = builtins.mapAttrs (_system: pkgs: [
    pkgs.kdePackages.qtdeclarative
  ]) inputs.nixpkgs.legacyPackages;

  config.flake.devShellEnv = builtins.mapAttrs (
    system: pkgs:
    let
      quickshell =
        if system == "aarch64-darwin" then
          inputs.nixpkgs.legacyPackages.aarch64-linux.quickshell
        else
          pkgs.quickshell;
    in
    {
      QML_IMPORT_PATH = "${pkgs.kdePackages.qtdeclarative}/lib/qt-6/qml:${quickshell}/lib/qt-6/qml";
    }
  ) inputs.nixpkgs.legacyPackages;

  config.flake.modules.homeManager.quickshell =
    { pkgs, ... }:
    {
      programs.quickshell = {
        enable = true;
        systemd.enable = true;
      };

      systemd.user.services.quickshell.Unit.PartOf = [ "graphical-session.target" ];

      xdg.configFile."quickshell/AudioPopup.qml" = {
        source = ./AudioPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/BluetoothPopup.qml" = {
        source = ./BluetoothPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/Label.qml" = {
        source = ./Label.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/LevelSlider.qml" = {
        source = ./LevelSlider.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/LockScreen.qml" = {
        source = ./LockScreen.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/blurred-wallpaper.png" = {
        source = pkgs.blurred-wallpaper;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/nixos-logo.svg" = {
        source = "${pkgs.nixos-icons.src}/logo/nix-snowflake-rainbow.svg";
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/PassphraseScreen.qml" = {
        source = ./PassphraseScreen.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/Osd.qml" = {
        source = ./Osd.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/PopupPanel.qml" = {
        source = ./PopupPanel.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/PopupRow.qml" = {
        source = ./PopupRow.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/Launcher.qml" = {
        source = ./Launcher.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/NetworkPopup.qml" = {
        source = ./NetworkPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/PowerPopup.qml" = {
        source = ./PowerPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/PodsPopup.qml" = {
        source = ./PodsPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/ToggleSwitch.qml" = {
        source = ./ToggleSwitch.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/SessionPopup.qml" = {
        source = ./SessionPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/TrayMenuPopup.qml" = {
        source = ./TrayMenuPopup.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/StatusItem.qml" = {
        source = ./StatusItem.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/Theme.qml" = {
        source = ./Theme.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };

      xdg.configFile."quickshell/shell.qml" = {
        source = ./shell.qml;
        onChange = ''
          XDG_RUNTIME_DIR="''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}" \
            ${pkgs.systemd}/bin/systemctl --user try-restart quickshell.service || true
        '';
      };
    };
}
