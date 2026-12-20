{ config, ... }:

{
  xdg.configFile."niri".source = config.lib.dotfiles.link "niri/.config/niri";
}
