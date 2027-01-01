{ ... }:
{
  config.flake.modules.homeManager.system-repository =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.writeShellApplication {
          name = "update-system";
          runtimeInputs = [ pkgs.git ];
          text = ''
            if [ ! -d "$HOME/system.nix" ]; then
              git clone https://github.com/mbarneyjr/system.nix "$HOME/system.nix"
            fi
            git -C "$HOME/system.nix" pull --ff-only
            exec "$HOME/system.nix/build.sh" "$@"
          '';
        })
      ];

      systemd.user.services.clone-system-repository = {
        Unit = {
          Description = "Clone system.nix on first network connection";
          ConditionPathExists = "!%h/system.nix";
        };
        Service = {
          Type = "oneshot";
          ExecStart = "${pkgs.git}/bin/git clone https://github.com/mbarneyjr/system.nix %h/system.nix";
          Restart = "on-failure";
          RestartSec = 30;
        };
        Install.WantedBy = [ "default.target" ];
      };
    };
}
