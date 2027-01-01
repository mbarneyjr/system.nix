{ ... }:
let
  overlayList = [
    (final: _prev: {
      blurred-wallpaper = final.runCommand "blurred-wallpaper.png" { } ''
        ${final.imagemagick}/bin/magick ${../assets/orion-nebula.jxl} \
          -resize 960x -blur 0x12 -fill black -colorize 35% $out
      '';
    })
  ];
in
{
  config.flake.modules = {
    darwin.overlays = {
      nixpkgs.overlays = overlayList;
      nixpkgs.config.allowUnfree = true;
    };

    nixos.overlays = {
      nixpkgs.overlays = overlayList;
      nixpkgs.config.allowUnfree = true;
    };
  };
}
