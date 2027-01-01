let
  fontsModule =
    { pkgs, ... }:
    {
      fonts.packages = [
        pkgs.ioskeley-mono.nf
        pkgs.nerd-fonts.symbols-only
        (pkgs.runCommand "sketchybar-app-font" { } ''
          mkdir -p $out/share/fonts/truetype
          cp ${./sketchybar-app-font.ttf} $out/share/fonts/truetype/
        '')
      ];
    };
in
{
  config.flake.modules.darwin.fonts = fontsModule;
  config.flake.modules.nixos.fonts = fontsModule;
}
