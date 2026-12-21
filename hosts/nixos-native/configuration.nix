{ user, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./desktop.nix
  ];

  # The EFI system partition and the XBOOTLDR partition are separate.
  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/efi";
    };
    systemd-boot = {
      enable = true;
      xbootldrMountPoint = "/boot";
      configurationLimit = 5;
    };
  };

  networking = {
    hostName = "nixos";
    networkmanager.enable = true;
  };
  users.users.${user}.extraGroups = [ "networkmanager" ];

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  system.stateVersion = "26.11";
  home-manager.users.${user}.home.stateVersion = "26.11";
}
