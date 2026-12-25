{
  config,
  inputs,
  pkgs,
  user,
  ...
}:

{
  imports = [ inputs.luciole.nixosModules.default ];

  programs = {
    firefox.enable = true;
    luciole.enable = true;
    niri.enable = true;
    noctalia = {
      enable = true;
      recommendedServices.enable = true;
    };
    openlogi.enable = true;
    steam.enable = true;
  };

  # The GTX 1080s (Pascal) need the proprietary module on the 580 branch.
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

  fonts = {
    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      wqy_microhei
    ];
    fontconfig = {
      defaultFonts.monospace = [ "JetBrainsMono Nerd Font Mono" ];

      # Thunder renders the variable Noto CJK font as squares. Use a static fallback.
      localConf = ''
        <fontconfig>
          <match target="pattern">
            <test name="prgname"><string>thunder</string></test>
            <edit name="family" mode="append" binding="strong">
              <string>WenQuanYi Micro Hei</string>
            </edit>
          </match>
        </fontconfig>
      '';
    };
  };

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = [ pkgs.qt6Packages.fcitx5-chinese-addons ];
      settings.inputMethod = {
        GroupOrder."0" = "Default";
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "pinyin";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "pinyin";
      };
    };
  };

  services = {
    xserver.videoDrivers = [ "nvidia" ];
    gvfs.enable = true; # Trash and remote folders in Luciole

    displayManager.noctalia-greeter = {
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
  };

  security.rtkit.enable = true;

  # Xunlei still depends on GTK 2, which nixpkgs marks as broken pending removal.
  nixpkgs.config.problems.handlers."gtk+".broken = "warn";

  environment.systemPackages = with pkgs; [
    adwaita-icon-theme
    alacritty
    mpv
    xunlei-uos
    xwayland-satellite
    wl-clipboard
  ];

  home-manager.users.${user}.imports = [
    ../../home/modules/niri.nix
    ../../home/modules/noctalia.nix
  ];

  environment.etc = {
    # Niri falls back to /etc when the live ~/dotfiles checkout lacks the config
    # (for example, when first deploying from a separate worktree).
    "niri/config.kdl".source = ../../niri/.config/niri/config.kdl;

    # OpenLogi runs `systemctl --user enable` on its agent. With a symlinked unit,
    # that pins the current store path in ~/.config, which goes stale on updates.
    # Setting a mode copies the unit to a stable path instead.
    "xdg/systemd/user/openlogi-agent.service" = {
      source = "${config.programs.openlogi.package}/share/systemd/user/openlogi-agent.service";
      mode = "0444";
    };
  };
}
