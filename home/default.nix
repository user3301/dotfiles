{ config, pkgs, ... }:

{
  imports = [
    ./modules/shell.nix
    ./modules/dev-tools.nix
    ./modules/git.nix
    ./modules/neovim.nix
    ./modules/helix.nix
    ./modules/terminal.nix
    ./modules/languages.nix
  ];

  # Link a path in the mutable dotfiles checkout, so edits apply without a
  # rebuild. Usage: config.lib.dotfiles.link "nvim/.config/nvim"
  lib.dotfiles.link =
    path: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/dotfiles/${path}";

  # Let Home Manager manage itself
  programs.home-manager.enable = true;

  # XDG Base Directory specification
  xdg.enable = true;

  # No home.sessionVariables: Home Manager's shell modules are off, so zsh never
  # reads them. Shell environment variables go in the zsh/bash startup files.

  # Archive tools. wget and curl are system packages.
  home.packages = with pkgs; [
    zip
    unzip
  ];
}
