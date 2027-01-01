{ inputs, ... }:
{
  config.flake.modules.homeManager.pods =
    { config, ... }:
    {
      imports = [ inputs.pods.homeManagerModules.default ];

      services.pods.enable = true;
      xdg.configFile."systemd/user/podsd.service.d/tray.conf".text = ''
        [Service]
        Environment=PODS_TRAY=0
      '';
      systemd.user.services.quickshell.Service.Environment = [
        "PODS_COMMAND=${config.services.pods.package}/bin/pods"
      ];
    };
}
