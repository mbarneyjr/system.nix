{
  config.perSystem =
    { pkgs, ... }:
    {
      nvim.extraPackages = [
        pkgs.docker-language-server
        pkgs.dockerfile-language-server
        pkgs.docker-compose-language-service
      ];
    };
}
