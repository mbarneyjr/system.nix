{ ... }:
{
  flake.modules.homeManager.hex =
    { config, lib, pkgs, ... }:
    let
      settingsFile = "${config.home.homeDirectory}/Library/Application Support/hex/settings.json";
      managedSettings = pkgs.writeText "hex-settings.json" (
        builtins.toJSON {
          release_microphone_while_idle = true;
          dictation_hotkey = {
            keys = [
              { modifier = "fn"; }
              {
                modifier = "option";
                side = "any";
              }
            ];
          };
          meetings = {
            enabled = true;
            stop_when_call_ends = true;
            recording_indicator_corner = "top_left";
            recording_indicator_display = "3";
            export = {
              descriptive_filenames = true;
              notes_file = true;
            };
            providers = [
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
            calendar = {
              remind = false;
            };
          };
          labs = {
            calendar_menu = true;
            meeting_retranscribe = true;
            meeting_tags = true;
            speaker_diarization = true;
          };
        }
      );
    in
    {
      home.activation.mergeHexSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        target="${settingsFile}"
        current="{}"
        if [ -f "$target" ]; then current="$(cat "$target")"; fi
        run mkdir -p "$(dirname "$target")"
        printf '%s' "$current" | ${pkgs.jq}/bin/jq -s '.[0] * .[1]' - ${managedSettings} > "$target.tmp"
        run mv "$target.tmp" "$target"
        if /usr/bin/pgrep -f "Hex.app/Contents/MacOS/hex" > /dev/null; then
          echo "Hex is running: restart Hex to load the merged settings."
        fi
      '';
    };
}
