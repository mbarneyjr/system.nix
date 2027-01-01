{ ... }:
{
  config.flake.modules.nixos.generic-hardware =
    { pkgs, ... }:
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      boot.initrd.allowMissingModules = true;
      hardware.enableAllHardware = true;
      boot.initrd.availableKernelModules = [
        "usb_storage"
        "thunderbolt"
        "vmd"
        "rtsx_pci_sdmmc"
      ];
      boot.kernelParams = [ "console=tty0" ];
      hardware.cpu.intel.updateMicrocode = pkgs.stdenv.hostPlatform.isx86_64;
      hardware.cpu.amd.updateMicrocode = pkgs.stdenv.hostPlatform.isx86_64;
    };
}
