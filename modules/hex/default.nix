{ inputs, ... }:
{
  config.perSystem =
    { pkgs, lib, ... }:
    {
      packages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        hex = pkgs.stdenvNoCC.mkDerivation {
          pname = "hex";
          version = "3.9.1";

          src = pkgs.fetchurl {
            url = "https://anoma.ly/release/hex/files/5ff121c1438710d85830904ccf0c7100b607acbdca07272166e6235ff250e277/Hex.zip";
            sha256 = "sha256-X/EhwUOHENhYMJBMzwxxALYHrL3KBychZuYjX/JQ4nc=";
          };

          nativeBuildInputs = [ pkgs.unzip ];
          sourceRoot = ".";
          dontFixup = true;

          installPhase = ''
            mkdir -p $out/Applications $out/bin
            cp -R Hex.app $out/Applications/
            ln -s $out/Applications/Hex.app/Contents/MacOS/hex $out/bin/hex
          '';

          meta = {
            description = "Local voice dictation and meeting recorder";
            homepage = "https://anoma.ly/hex/";
            license = lib.licenses.mit;
            sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
            platforms = [ "aarch64-darwin" ];
            mainProgram = "hex";
          };
        };
      };
    };

  config.flake.modules.homeManager.hex =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.hex.homeManagerModules.hex ];

      programs.hex.enable = pkgs.stdenv.hostPlatform.isLinux;
      programs.hex.autostart = true;
      programs.hex.settings = {
        release_microphone_while_idle = true;
        "meetings.enabled" = true;
        "meetings.stop_when_call_ends" = true;
        "meetings.retention" = "forever";
        "meetings.recording_indicator_corner" = "top_left";
        "meetings.export.descriptive_filenames" = true;
        "meetings.export.notes_file" = true;
        "meetings.calendar.remind" = false;
        "labs.calendar_menu" = true;
        "labs.meeting_retranscribe" = true;
        "labs.meeting_tags" = true;
        "labs.speaker_diarization" = true;
      }
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        dictation_hotkey = "fn+option";
        "meetings.recording_indicator_display" = "3";
        "meetings.providers" = [
          {
            key = "us.zoom.xos";
            label = "Zoom";
            policy = "always_record";
          }
          {
            key = "meet.google.com";
            label = "Google Meet";
            policy = "always_record";
          }
          {
            key = "com.microsoft.teams2";
            label = "Microsoft Teams";
            policy = "always_record";
          }
          {
            key = "com.tinyspeck.slackmacgap";
            label = "Slack";
            policy = "always_record";
          }
          {
            key = "com.webex.meetingmanager";
            label = "Webex";
            policy = "always_record";
          }
        ];
      };

      home.packages =
        lib.optional pkgs.stdenv.hostPlatform.isDarwin
          inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.hex;

      home.activation.hexSettings = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin (
        lib.hm.dag.entryAfter [ "writeBoundary" ] ''
          run ${
            inputs.self.packages.${pkgs.stdenv.hostPlatform.system}.hex
          }/bin/hex settings apply ${pkgs.writeText "hex-settings.json" (builtins.toJSON config.programs.hex.settings)}
        ''
      );
    };
}
