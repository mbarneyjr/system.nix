{ ... }:
{
  flake.modules.nixos.generic-hardware =
    { lib, pkgs, ... }:
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      boot.initrd.allowMissingModules = true;
      boot.initrd.availableKernelModules = [
        "nvme"
        "xhci_pci"
        "ahci"
        "usb_storage"
        "usbhid"
        "sd_mod"
        "sr_mod"
        "thunderbolt"
        "vmd"
        "sdhci_pci"
        "rtsx_pci_sdmmc"
        "virtio_pci"
        "virtio_blk"
        "virtio_scsi"
      ];
      boot.initrd.kernelModules = [ "virtio_gpu" ];
      boot.kernelParams = [ "console=tty0" ];
      hardware.cpu.intel.updateMicrocode = pkgs.stdenv.hostPlatform.isx86_64;
      hardware.cpu.amd.updateMicrocode = pkgs.stdenv.hostPlatform.isx86_64;
      hardware.enableRedistributableFirmware = true;
      networking.useDHCP = lib.mkDefault true;
    };
}
