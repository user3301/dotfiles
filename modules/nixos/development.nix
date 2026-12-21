{ pkgs, user, ... }:

{
  # Support dynamically linked tools such as the VS Code remote server.
  programs.nix-ld.enable = true;

  virtualisation.docker.enable = true;
  users.users.${user}.extraGroups = [ "docker" ];
  environment.systemPackages = [ pkgs.docker-compose ];
}
