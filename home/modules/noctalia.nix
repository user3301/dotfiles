{ config, ... }:

{
  xdg.configFile."noctalia".source = config.lib.dotfiles.link "noctalia/.config/noctalia";
}
