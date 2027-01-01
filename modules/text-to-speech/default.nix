{ inputs, ... }:
{
  config.flake.modules.homeManager.text-to-speech =
    { pkgs, ... }:
    let
      workspace = inputs.uv2nix.lib.workspace.loadWorkspace { workspaceRoot = ./environment; };
      pythonSet =
        (pkgs.callPackage inputs.pyproject-nix.build.packages { python = pkgs.python313; }).overrideScope
          (
            pkgs.lib.composeManyExtensions [
              inputs.pyproject-build-systems.overlays.default
              # nib: ignore[list-application]
              (workspace.mkPyprojectOverlay { sourcePreference = "wheel"; })
              (final: prev: {
                mlx = prev.mlx.overrideAttrs (old: {
                  postFixup = (old.postFixup or "") + ''
                    install_name_tool -add_rpath ${final.mlx-metal}/${final.python.sitePackages}/mlx/lib \
                      $out/${final.python.sitePackages}/mlx/core.cpython-313-darwin.so
                  '';
                });
              })
            ]
          );
      environment = pythonSet.mkVirtualEnv "text-to-speech-environment" workspace.deps.default;
    in
    {
      programs.claude-code.skills.tts = ./skill;

      home.packages = [
        (pkgs.writeShellApplication {
          name = "tts";
          text = builtins.readFile ./tts.sh;
          runtimeEnv.VOICE_REFERENCE = ./voice-reference.flac;
        })
      ];

      launchd.agents.text-to-speech = {
        enable = true;
        config = {
          ProgramArguments = [
            "${environment}/bin/mlx_audio.server"
            "--port"
            "17630"
            "--allowed-origins"
            "http://localhost:17630"
            "--log-dir"
            "/tmp"
          ];
          StandardErrorPath = "/tmp/text-to-speech.log";
        };
      };
    };
}
