{ ... }:
{
  config.flake.modules.nixos.plymouth =
    { pkgs, ... }:
    {
      boot.plymouth.enable = true;
      boot.plymouth.theme = "terminal-prompt";
      boot.plymouth.font = "${pkgs.ioskeley-mono.nf}/share/fonts/truetype/IoskeleyMonoNerdFontMono-Bold.ttf";
      boot.plymouth.themePackages = [
        (pkgs.runCommand "plymouth-theme-terminal-prompt" { } ''
          theme=$out/share/plymouth/themes/terminal-prompt
          mkdir -p $theme
          cp ${./terminal-prompt.script} $theme/terminal-prompt.script
          cp ${pkgs.blurred-wallpaper} $theme/blurred-wallpaper.png
          ${pkgs.librsvg}/bin/rsvg-convert --height 512 --output $theme/nixos-logo.png \
            ${pkgs.nixos-icons.src}/logo/nix-snowflake-rainbow.svg
          ${pkgs.imagemagick}/bin/magick -size 1x1 'xc:#d9d9d9' $theme/box-border.png
          cat > $theme/terminal-prompt.plymouth <<EOF
          [Plymouth Theme]
          Name=Terminal prompt
          Description=The NixOS logo, a spinner, and a password prompt
          ModuleName=script

          [script]
          ImageDir=$theme
          ScriptFile=$theme/terminal-prompt.script
          EOF
        '')
      ];
      boot.consoleLogLevel = 3;
      boot.kernelParams = [
        "quiet"
        "udev.log_level=3"
        "rd.udev.log_level=3"
        "systemd.show_status=auto"
        "plymouth.use-simpledrm"
        "plymouth.ignore-serial-consoles"
      ];
    };
}
