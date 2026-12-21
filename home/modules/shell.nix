{
  config,
  lib,
  pkgs,
  ...
}:

{
  home = {
    packages =
      with pkgs;
      lib.mkMerge [
        [
          # Install oh-my-zsh package (not managed by Home Manager's programs.zsh.oh-my-zsh)
          # This allows your .zshrc to have full control
          oh-my-zsh

          # Completions for the bash fallback (programs.bash is off, see below)
          bash-completion

          # Shell integrations wired up in zsh/.zshrc and bash/.bashrc
          mcfly
          zoxide
        ]
        # PowerShell was last in the WSL profile; moving it changes the store path.
        (lib.mkAfter [ powershell ])
      ];

    file = {
      # Install oh-my-zsh to the expected location
      ".oh-my-zsh".source = "${pkgs.oh-my-zsh}/share/oh-my-zsh";

      # Symlink .zshrc from dotfiles (this has full control over zsh configuration)
      ".zshrc".source = config.lib.dotfiles.link "zsh/.zshrc";

      # Symlink .zshenv
      ".zshenv".source = config.lib.dotfiles.link "zsh/.zshenv";

      # Bash fallback. programs.bash stays disabled so these stay plain symlinks
      # into the repo, which keeps them usable via GNU Stow on non-Nix machines.
      ".bashrc".source = config.lib.dotfiles.link "bash/.bashrc";
      ".bash_profile".source = config.lib.dotfiles.link "bash/.bash_profile";
    };
  };
}
