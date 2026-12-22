{ inputs, ... }:
let
  agentConfig = pkgs: {
    context = ./AGENTS.md;

    skills = {
      code-walkthrough = ./skills/code-walkthrough;
      i-have-adhd = ./skills/i-have-adhd;
      rex-digest = ./skills/rex-digest;
      rubber-duck = ./skills/rubber-duck;
      show-me = pkgs.runCommandLocal "show-me-skill" { } ''
        cp -r ${./skills/show-me} $out
        chmod u+w $out
        cp -r ${inputs.visual-explainer}/plugins/visual-explainer $out/visual-explainer
        cp -r ${inputs.manim-skill}/skills/manim-skill $out/manim-skill
      '';
      stop-slop = ./skills/stop-slop;
    };

    mcpServers = {
      nixos = {
        command = "${pkgs.uv}/bin/uvx";
        args = [
          "mcp-nixos"
        ];
      };
      aws-mcp = {
        type = "http";
        url = "https://aws-mcp.us-east-1.api.aws/mcp";
      };
      hex = {
        command = "/opt/homebrew/bin/hex";
        args = [
          "mcp"
        ];
      };
    };
  };
in
{
  perSystem =
    { pkgs, lib, ... }:
    let
      speechWorkspace = inputs.uv2nix.lib.workspace.loadWorkspace { workspaceRoot = ./show-me-speech; };
      speechPythonSet =
        (pkgs.callPackage inputs.pyproject-nix.build.packages { python = pkgs.python313; }).overrideScope
          (
            lib.composeManyExtensions [
              inputs.pyproject-build-systems.overlays.default
              (speechWorkspace.mkPyprojectOverlay { sourcePreference = "wheel"; })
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
      speechEnvironment = speechPythonSet.mkVirtualEnv "show-me-speech-environment" speechWorkspace.deps.default;
    in
    {
      devShells.show-me = pkgs.mkShell {
        packages = [
          (pkgs.python313.withPackages (ps: [
            ps.manim
            ps.numpy
          ]))
          (pkgs.texliveMedium.withPackages (ps: [
            ps.standalone
            ps.preview
          ]))
          pkgs.ffmpeg
          pkgs.nodejs
        ]
        ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
          (pkgs.writeShellScriptBin "show-me-speech" ''
            exec ${speechEnvironment}/bin/python ${./show-me-speech}/speech-generate.py "$@"
          '')
        ];
      };
    };

  flake.modules.homeManager.agents =
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      cfg = agentConfig pkgs;
    in
    {
      home.packages = [
        (pkgs.writeShellScriptBin "claude-bedrock" ''
          export CLAUDE_CODE_USE_BEDROCK=1
          exec ${pkgs.claude-code}/bin/claude "$@"
        '')
      ]
      ++ lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
        pkgs.openusage
      ];

      home.file."${config.programs.claude-code.configDir}/settings.json".enable = false;

      home.activation.mergeClaudeSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
        target="${config.programs.claude-code.configDir}/settings.json"
        managed="${config.home.file."${config.programs.claude-code.configDir}/settings.json".source}"
        current="{}"
        if [ -f "$target" ]; then current="$(cat "$target")"; fi
        rm -f "$target"
        printf '%s' "$current" | ${pkgs.jq}/bin/jq -s '.[0] * .[1]' - "$managed" > "$target"
        chmod 644 "$target"
      '';

      home.sessionVariables = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
        CLAUDE_CODE_CERT_STORE = "bundled,system";
      };

      programs.claude-code = {
        enable = true;
        inherit (cfg) context skills mcpServers;
        settings = {
          model = "opus";
          theme = "auto";
          editorMode = "vim";
          autoCompactEnabled = false;
          tui = "default";
          attribution = {
            commit = "";
            pr = "";
            sessionUrl = false;
          };
          statusLine = {
            type = "command";
            command = ./statusline.sh;
            padding = 0;
          };
          permissions = {
            defaultMode = "bypassPermissions";
            allow = [
              "mcp__aws-mcp__aws___read_documentation"
              "mcp__aws-mcp__aws___search_documentation"
              "mcp__aws-mcp__aws___get_regional_availability"
              "mcp__aws-mcp__aws___get_tasks"
              "mcp__aws-mcp__aws___list_regions"
              "mcp__aws-mcp__aws___recommend"
              "mcp__aws-mcp__aws___suggest_aws_commands"
              "mcp__plugin_claude-code-home-manager_aws-mcp__aws___call_aws"
              "mcp__plugin_claude-code-home-manager_aws-mcp__aws___get_presigned_url"
              "mcp__plugin_claude-code-home-manager_aws-mcp__aws___get_tasks"
              "mcp__plugin_claude-code-home-manager_aws-mcp__aws___run_script"
              "mcp__plugin_claude-code-home-manager_aws-mcp__aws___get_regional_availability"
            ];
          };
          skipDangerousModePermissionPrompt = true;
          env = {
            CLAUDE_ENV_FILE = pkgs.writeText "claude-env.sh" ''
              export DIRENV_LOG_FORMAT=
              eval "$(direnv export bash)"
              cd() {
                builtin cd "$@" && eval "$(direnv export bash)"
              }
            '';
          };
          hooks = {
            SessionStart = [
              {
                hooks = [
                  {
                    type = "command";
                    command = "/bin/sh -c 'rex __internal session-start --agent claude --feature-session-naming=false 2>/dev/null || true'";
                    timeout = 5;
                  }
                ];
              }
            ];
          };
        };
      };
    };
}
