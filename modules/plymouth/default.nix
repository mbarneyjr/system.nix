{ ... }:
{
  flake.modules.nixos.plymouth =
    { pkgs, ... }:
    {
      boot.plymouth.enable = true;
      boot.plymouth.theme = "terminal-prompt";
      boot.plymouth.font = "${pkgs.ioskeley-mono.nf}/share/fonts/truetype/IoskeleyMonoNerdFontMono-Regular.ttf";
      boot.plymouth.themePackages = [
        (pkgs.runCommand "plymouth-theme-terminal-prompt" { } ''
          theme=$out/share/plymouth/themes/terminal-prompt
          mkdir -p $theme
          cat ${./text-logo.script} ${./terminal-prompt.script} > $theme/terminal-prompt.script
          cat > $theme/terminal-prompt.plymouth <<EOF
          [Plymouth Theme]
          Name=Terminal prompt
          Description=The NixOS text logo, a spinner, and a passphrase prompt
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
