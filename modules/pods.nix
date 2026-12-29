{ inputs, ... }:
{
  flake.modules.homeManager.pods =
    { config, ... }:
    {
      imports = [ inputs.pods.homeManagerModules.default ];

      services.pods.enable = true;
      systemd.user.services.quickshell.Service.Environment = [
        "PODS_COMMAND=${config.services.pods.package}/bin/pods"
      ];
    };
}
