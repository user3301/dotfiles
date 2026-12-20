{
  inputs,
  pkgs,
  user,
  ...
}:

{
  imports = [ inputs.nixos-wsl.nixosModules.wsl ];

  wsl = {
    enable = true;
    defaultUser = user;
    startMenuLaunchers = true;

    # Leave interop.register off: WSL 3 registers the .exe handler itself and
    # locks binfmt_misc/status, which makes systemd-binfmt fail on every switch.

    # VS Code's WSL agent host runs `wsl.exe -e uname -s -m` before starting a
    # login shell, so uname must be on WSL's initial PATH (/bin), not just in
    # /run/current-system/sw/bin.
    extraBin = [ { src = "${pkgs.coreutils}/bin/uname"; } ];
  };

  system.stateVersion = "25.05";

  home-manager.users.${user} = {
    home.stateVersion = "25.05";
    # Bootstrap can activate before the first WSL user session exists.
    systemd.user.startServices = "suggest";
  };

  virtualisation.docker = {
    daemon.settings = {
      # Use iptables for better WSL2 compatibility
      iptables = true;

      # Storage driver - overlay2 works well in WSL2
      storage-driver = "overlay2";

      # Rotated json-file logs instead of the NixOS default (journald)
      log-driver = "json-file";
      log-opts = {
        max-size = "10m";
        max-file = "3";
      };
    };

    # Auto-prune configuration to save disk space
    autoPrune = {
      enable = true;
      dates = "weekly";
      flags = [ "--all" ];
    };
  };
}
