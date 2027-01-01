{ ... }:
{
  config.perSystem =
    { pkgs, lib, ... }:
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        tailscale-app = pkgs.stdenvNoCC.mkDerivation {
          pname = "tailscale-app";
          version = "1.106.4";

          src = pkgs.fetchurl {
            url = "https://pkgs.tailscale.com/stable/Tailscale-1.106.4-macos.zip";
            hash = "sha256-5vDg4aUXMrvJ7KyzdjPre/FM8vXuNHjaW3pp8TYHFqU=";
          };

          nativeBuildInputs = [ pkgs.unzip ];
          sourceRoot = ".";
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/Applications
            cp -R Tailscale.app $out/Applications/
          '';

          meta = {
            description = "Tailscale standalone application for macOS";
            homepage = "https://tailscale.com/";
            license = lib.licenses.unfree;
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = [ "aarch64-darwin" ];
          };
        };

        rex = pkgs.stdenvNoCC.mkDerivation {
          pname = "rex";
          version = "1.0.3-2540";

          src = pkgs.fetchurl {
            url = "https://blob.superlogical.com/public/rex-app/snapshot-arm64/Rex-1.0.3-2540.dmg";
            hash = "sha256-2gu+oifX/2Ggq080LxpC6TZnaUz7m7uIadz4oEd5UsE=";
          };

          nativeBuildInputs = [ pkgs._7zz ];
          sourceRoot = ".";
          dontFixup = true;

          unpackPhase = ''
            7zz x -snld "$src"
          '';

          installPhase = ''
            mkdir -p $out/Applications $out/bin
            cp -R Rex/Rex.app $out/Applications/
            ln -s "$out/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex" $out/bin/rex
          '';

          meta = {
            description = "Rex terminal for macOS";
            homepage = "https://superlogical.com/";
            license = lib.licenses.unfree;
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = [ "aarch64-darwin" ];
            mainProgram = "rex";
          };
        };

        spotify-app = pkgs.stdenvNoCC.mkDerivation {
          pname = "spotify-app";
          version = "1.3.12.2781";

          src = pkgs.fetchurl {
            url = "https://download.scdn.co/SpotifyARM64.dmg";
            hash = "sha256-wQxHrI8XAaA3W2ogIptM2uVkZ9hnR3cau7UyWh0mhPI=";
          };

          nativeBuildInputs = [ pkgs.undmg ];
          sourceRoot = ".";
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/Applications
            cp -R Spotify.app $out/Applications/
          '';

          meta = {
            description = "Spotify music player for macOS";
            homepage = "https://www.spotify.com/";
            license = lib.licenses.unfree;
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = [ "aarch64-darwin" ];
          };
        };

        ticktick = pkgs.stdenvNoCC.mkDerivation {
          pname = "ticktick";
          version = "8.2.60";

          src = pkgs.fetchurl {
            url = "https://download.ticktick.app/download/mac/TickTick_8.2.60_927.dmg";
            hash = "sha256-hM0XmQbhLYn0WGyb8G5QMvFlt4Mv0C4W+H5BwnLvhlE=";
          };

          nativeBuildInputs = [ pkgs.undmg ];
          sourceRoot = ".";
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/Applications
            cp -R TickTick.app $out/Applications/
          '';

          meta = {
            description = "TickTick task manager for macOS";
            homepage = "https://ticktick.com/";
            license = lib.licenses.unfree;
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = [ "aarch64-darwin" ];
          };
        };
      };
    };
}
