{ ... }:
{
  flake.modules.nixos.nvidia =
    { lib, ... }:
    {
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia.open = lib.mkDefault true;
    };
}
