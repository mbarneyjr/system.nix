{ inputs, ... }:
{
  config.perSystem =
    { pkgs, lib, ... }:
    {
      packages.gifbar = pkgs.rustPlatform.buildRustPackage (finalAttrs: {
        pname = "gifbar";
        version = "2.3.3-unstable-2026-12-24";

        src = pkgs.fetchFromGitHub {
          owner = "piccolecose";
          repo = "gifbar";
          rev = "4c6a97218a8d8a819b1b5cd8f1a461b9c9971d99";
          hash = "sha256-HeBFzDqsHlCbLXIbhVLlbssRu+hOez84eG9EllBvev8=";
        };

        patches = [ ./remove-self-update.patch ];

        postPatch = ''
          magick 'src-tauri/icons/tray-icon@2x.png' \
            \( +clone -alpha extract \) \
            \( -clone 0 -alpha off -colorspace Gray -negate \) \
            -delete 0 -compose Multiply -composite \
            -background white -alpha shape PNG32:src-tauri/icons/tray-icon.png
        ''
        + lib.optionalString pkgs.stdenv.hostPlatform.isLinux ''
          substituteInPlace $cargoDepsCopy/source-registry-0/libappindicator-sys-*/src/lib.rs \
            --replace-fail "libayatana-appindicator3.so.1" "${pkgs.libayatana-appindicator}/lib/libayatana-appindicator3.so.1"
        '';

        cargoRoot = "src-tauri";
        buildAndTestSubdir = "src-tauri";
        cargoHash = "sha256-0YCy9Y8WgRomcTVRHsQS7Gpbj0k4cQd9FqcZq4fh3UA=";

        npmDeps = pkgs.fetchNpmDeps {
          inherit (finalAttrs) src;
          hash = "sha256-Bxnii09J1DrNNJFZXQxrBX2KoUMOwsMu8jhTzXdDZKQ=";
        };

        tauriBuildFlags = [
          "--config"
          ''{"bundle":{"macOS":{"signingIdentity":null}}}''
        ];

        nativeBuildInputs = [
          pkgs.cargo-tauri.hook
          pkgs.imagemagick
          pkgs.nodejs
          pkgs.npmHooks.npmConfigHook
          pkgs.pkg-config
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.wrapGAppsHook4 ];

        nativeCheckInputs = [ pkgs.cacert ];

        buildInputs = [
          pkgs.aws-lc
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          pkgs.webkitgtk_4_1
          pkgs.glib-networking
          pkgs.libayatana-appindicator
        ];

        meta = {
          description = "Menu bar application to search and copy GIFs";
          homepage = "https://github.com/piccolecose/gifbar";
          license = lib.licenses.mit;
          mainProgram = "gifbar";
        };
      });
    };

  config.flake.modules.homeManager.gifbar =
    { pkgs, lib, ... }:
    {
      home.packages = [ inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.gifbar ];

      launchd.agents.gifbar = {
        enable = true;
        config = {
          ProgramArguments = [
            "${
              inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.gifbar
            }/Applications/GifBar.app/Contents/MacOS/gifbar"
          ];
          RunAtLoad = true;
        };
      };

      systemd.user.services.gifbar = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
        Unit = {
          Description = "GifBar";
          PartOf = [ "graphical-session.target" ];
          After = [ "graphical-session.target" ];
        };
        Service = {
          ExecStart = "${inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.gifbar}/bin/gifbar";
          Restart = "on-failure";
        };
        Install.WantedBy = [ "graphical-session.target" ];
      };
    };
}
