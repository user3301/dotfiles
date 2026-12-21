{ config, pkgs, ... }:

{
  xdg.configFile."niri".source = config.lib.dotfiles.link "niri/.config/niri";

  systemd.user.services.niri-auto-width = {
    Unit = {
      Description = "Size tiled columns per Niri workspace";
      After = [ "niri.service" ];
      PartOf = [ "niri.service" ];
    };
    Service = {
      ExecStart = "${pkgs.python3}/bin/python3 ${../../scripts/niri-auto-width.py}";
      Restart = "on-failure";
      RestartSec = 1;
    };
    Install.WantedBy = [ "niri.service" ];
  };
}
