{ config, user, ... }:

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

  networking.hostName = "nixos";

  # The GTX 1080s (Pascal) need the proprietary module on the 580 branch.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    open = false;
    package = config.boot.kernelPackages.nvidiaPackages.legacy_580;
  };

  # Without Xorg, nixpkgs leaves KMS to udev. Load it before greetd starts.
  boot.kernelModules = [ "nvidia_drm" ];

  # The GPU driving both displays can take 40s to become ready. Space out
  # greeter retries without disabling systemd's start limit.
  systemd.services.greetd = {
    serviceConfig.RestartSec = "5s";
    startLimitBurst = 12;
    startLimitIntervalSec = 90;
  };

  system.stateVersion = "26.11";
  home-manager.users.${user}.home.stateVersion = "26.11";
}
