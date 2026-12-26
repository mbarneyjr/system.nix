{ ... }:
{
  flake.modules.darwin.aerospace =
    { config, lib, pkgs, ... }:
    let
      centerWindowJs = ./aerospace-center-window.js;
      centerToggle = pkgs.writeShellScriptBin "aerospace-center-toggle" ''
        set -eu
        aerospace=${pkgs.aerospace}/bin/aerospace

        if [ "$($aerospace list-windows --focused --format '%{window-parent-container-layout}')" = floating ]; then
          exec $aerospace layout tiling
        fi

        screen=$($aerospace list-windows --focused --format '%{monitor-appkit-nsscreen-screens-id}')
        pid=$($aerospace list-windows --focused --format '%{app-pid}')
        $aerospace layout floating
        /usr/bin/osascript -l JavaScript ${centerWindowJs} "$screen" "$pid"
      '';
      listeningModeToggle = pkgs.runCommandCC "airpods-listening-mode-toggle" { } ''
        mkdir -p $out/bin
        $CC ${./airpods-listening-mode-toggle.c} -framework CoreAudio -o $out/bin/airpods-listening-mode-toggle
      '';
    in
    {
      environment.systemPackages = [ centerToggle ];
      services.aerospace.enable = true;
      services.aerospace.package = pkgs.aerospace;
      services.aerospace.settings = {
        after-login-command = [ ];
        after-startup-command = [ ];
        enable-normalization-flatten-containers = true;
        enable-normalization-opposite-orientation-for-nested-containers = true;
        accordion-padding = 30;
        default-root-container-layout = "tiles";
        default-root-container-orientation = "horizontal";
        key-mapping.preset = "qwerty";
        on-focused-monitor-changed = [ "move-mouse monitor-lazy-center" ];
        gaps = {
          inner.horizontal = 0;
          inner.vertical = 0;
          outer.left = 0;
          outer.bottom = 0;
          outer.top = if config.services.sketchybar.enable then [
            { monitor."built-in" = 0; }
            40
          ] else 0;
          outer.right = 0;
        };
        exec-on-workspace-change = lib.optionals config.services.sketchybar.enable [
          "${pkgs.bash}/bin/bash"
          "-c"
          ''
            ${pkgs.sketchybar}/bin/sketchybar \
              --trigger aerospace_workspace_change \
                FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE
          ''
        ];
        mode.main.binding = {
          alt-slash = "layout tiles horizontal vertical";
          alt-comma = "layout accordion horizontal vertical";
          alt-f = "layout floating tiling";
          alt-h = "focus left";
          alt-j = "focus down";
          alt-k = "focus up";
          alt-l = "focus right";
          alt-shift-h = "move left";
          alt-shift-j = "move down";
          alt-shift-k = "move up";
          alt-shift-l = "move right";
          alt-shift-minus = "resize smart -50";
          alt-shift-equal = "resize smart +50";
          alt-1 = "workspace 1";
          alt-2 = "workspace 2";
          alt-3 = "workspace 3";
          alt-4 = "workspace 4";
          alt-5 = "workspace 5";
          alt-6 = "workspace 6";
          alt-7 = "workspace 7";
          alt-8 = "workspace 8";
          alt-9 = "workspace 9";
          alt-shift-1 = "move-node-to-workspace 1";
          alt-shift-2 = "move-node-to-workspace 2";
          alt-shift-3 = "move-node-to-workspace 3";
          alt-shift-4 = "move-node-to-workspace 4";
          alt-shift-5 = "move-node-to-workspace 5";
          alt-shift-6 = "move-node-to-workspace 6";
          alt-shift-7 = "move-node-to-workspace 7";
          alt-shift-8 = "move-node-to-workspace 8";
          alt-ctrl-j = "move-workspace-to-monitor --wrap-around down";
          alt-ctrl-k = "move-workspace-to-monitor --wrap-around up";
          alt-ctrl-h = "move-workspace-to-monitor --wrap-around left";
          alt-ctrl-l = "move-workspace-to-monitor --wrap-around right";
          alt-shift-semicolon = "mode service";
          alt-shift-f = "fullscreen";
          alt-shift-c = "exec-and-forget ${centerToggle}/bin/aerospace-center-toggle";
          alt-shift-d = "exec-and-forget /usr/bin/osascript -e 'tell application \"System Events\" to tell appearance preferences to set dark mode to not dark mode'";
          alt-shift-t = "exec-and-forget ${listeningModeToggle}/bin/airpods-listening-mode-toggle";
        };
        mode.service.binding = {
          esc = [
            "reload-config"
            "mode main"
          ];
          alt-shift-h = [
            "join-with left"
            "mode main"
          ];
          alt-shift-j = [
            "join-with down"
            "mode main"
          ];
          alt-shift-k = [
            "join-with up"
            "mode main"
          ];
          alt-shift-l = [
            "join-with right"
            "mode main"
          ];
        };
        on-window-detected = [
          {
            "if".app-id = "com.tinyspeck.slackmacgap";
            run = "move-node-to-workspace 1";
          }
          {
            "if".app-id = "com.apple.Notes";
            run = "move-node-to-workspace 1";
          }
          {
            "if".app-id = "com.google.Chrome";
            run = "move-node-to-workspace 2";
          }
          {
            "if".app-id = "net.imput.helium";
            run = "move-node-to-workspace 2";
          }
          {
            "if".app-id = "com.mitchellh.ghostty";
            run = "move-node-to-workspace 3";
          }
          {
            "if".app-id = "com.superlogical.rex";
            run = "move-node-to-workspace 3";
          }
          {
            "if".app-id = "com.apple.backup.launcher";
            run = "layout floating";
          }
          {
            "if".app-id = "com.utmapp.UTM";
            run = "layout floating";
          }
        ];
      };
    };
}
