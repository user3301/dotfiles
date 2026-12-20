{ pkgs, user, ... }:

{
  imports = [ ./configuration.nix ];

  # Create the mutable checkout before Home Manager activates for the first time.
  system.activationScripts.bootstrapDotfiles = {
    deps = [ "users" ];
    text = ''
      target=/home/${user}/dotfiles
      if [[ ! -e "$target" ]]; then
        echo "cloning dotfiles into $target..."
        ${pkgs.coreutils}/bin/install -d -o ${user} -g users /home/${user}
        ${pkgs.util-linux}/bin/runuser -u ${user} -- \
          ${pkgs.git}/bin/git clone \
            https://github.com/user3301/dotfiles.git "$target"
      elif [[ ! -d "$target/.git" ]]; then
        echo "error: $target exists but is not a Git checkout" >&2
        exit 1
      fi
    '';
  };
}
