{ ... }:
{
  config.flake.modules.homeManager.docker =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.docker ];
      services.colima.enable = true;
    };
}
