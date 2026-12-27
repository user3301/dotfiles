{ lib, user, ... }:

let
  # Set this to the Windows ESP's verified HD... name from EDK2 `map -c`, without ":".
  windowsEsp = "HD1C";
in
{
  imports = [
    ./hardware-configuration.nix
    ../nixos-native/desktop.nix
  ];

  networking.hostName = "nixos-x570";

  assertions = [
    {
      assertion = windowsEsp == null || builtins.match "HD[0-9][[:alnum:]]*" windowsEsp != null;
      message = "Use the Windows ESP's HD... mapping from EDK2 map -c without a colon, or null for discovery.";
    }
  ];

  # The BIWIN has its own ESP at /boot, independent of Windows.
  boot.loader = {
    timeout = 5;
    efi.canTouchEfiVariables = true;
    systemd-boot = {
      enable = true;
      configurationLimit = 5;
      edk2-uefi-shell.enable = windowsEsp == null;
      windows = lib.optionalAttrs (windowsEsp != null) {
        "11" = {
          efiDeviceHandle = windowsEsp;
          # Keep Windows adjacent to the newest NixOS generation.
          sortKey = "a_windows";
        };
      };
    };
  };

  # The RTX 2070 SUPER (Turing) supports the stable driver's open kernel modules.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
  };
  boot.kernelModules = [ "nvidia_drm" ];

  zramSwap.enable = true;

  system.stateVersion = "26.11";
  home-manager.users.${user}.home.stateVersion = "26.11";
}
