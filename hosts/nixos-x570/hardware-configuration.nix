{
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "ahci"
    "nvme"
    "usbhid"
    "usb_storage"
    "sd_mod"
  ];
  boot.kernelModules = [ "kvm-amd" ];
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  # Use the install-time filesystem labels, not the NVMe enumeration order.
  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/x570-root";
      fsType = "ext4";
    };
    "/boot" = {
      device = "/dev/disk/by-label/X570BOOT";
      fsType = "vfat";
      options = [ "umask=0077" ];
    };
  };
}
