{ pkgs, user, ... }:

{
  programs = {
    firefox.enable = true;
    niri.enable = true;
    noctalia = {
      enable = true;
      recommendedServices.enable = true;
    };
  };

  services.displayManager.noctalia-greeter = {
    enable = true;
    cursorTheme.package = pkgs.adwaita-icon-theme;
    settings = {
      user.default = user;
      session.default = "Niri";
      appearance.hide_logo = true;
      clock = {
        time_font_size = 56;
        date_format = "%A, %d %B";
      };
    };
  };

  security.rtkit.enable = true;

  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
    alacritty
    xwayland-satellite
    wl-clipboard
  ];

  home-manager.users.${user}.imports = [ ../../home/modules/niri.nix ];

  # Niri falls back to /etc when the live ~/dotfiles checkout lacks the config
  # (for example, when first deploying from a separate worktree).
  environment.etc."niri/config.kdl".source = ../../niri/.config/niri/config.kdl;
}
