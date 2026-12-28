{
  description = "user3301's dotfiles for native NixOS and NixOS WSL2";

  inputs = {
    # Nixpkgs - stable release
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    claude-code-nix = {
      url = "github:sadjow/claude-code-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Herdr - terminal agent multiplexer (https://herdr.dev)
    herdr = {
      url = "github:ogulcancelik/herdr";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Home Manager - for user-level configuration
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    luciole = {
      url = "github:noctalia-dev/luciole";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # NixOS WSL - for WSL2 support
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # The NixOS user, passed to the system modules as the `user` argument
      user = "user3301";

      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = nixpkgs.lib.genAttrs supportedSystems;

      claudeOverlay = inputs.claude-code-nix.overlays.default;

      mkSystem =
        host:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs user; };
          modules = [
            host
            # Preserve WSL's merged package order: base tools before Compose.
            ./modules/nixos/development.nix
            ./modules/nixos/common.nix
            home-manager.nixosModules.home-manager
            {
              nixpkgs.overlays = [ claudeOverlay ];
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                # Keep the original WSL import depth for Home Manager's package list.
                users.${user}.imports = [ ./home ];
                extraSpecialArgs = { inherit inputs; };
              };
            }
          ];
        };
    in
    {
      nixosConfigurations = {
        nixos-native = mkSystem ./hosts/nixos-native/configuration.nix;
        nixos-x570 = mkSystem ./hosts/nixos-x570/configuration.nix;
        nixos-wsl = mkSystem ./hosts/nixos-wsl/configuration.nix;
        nixos-wsl-bootstrap = mkSystem ./hosts/nixos-wsl/bootstrap.nix;
      };

      packages.x86_64-linux.bootstrap-wsl =
        let
          pkgs = nixpkgs.legacyPackages.x86_64-linux;
        in
        pkgs.writeShellApplication {
          name = "bootstrap-nixos-wsl";
          runtimeInputs = with pkgs; [
            gnugrep
          ];
          text = builtins.readFile ./scripts/bootstrap-nixos-wsl.sh;
        };

      apps.x86_64-linux.bootstrap-wsl = {
        type = "app";
        program = "${self.packages.x86_64-linux.bootstrap-wsl}/bin/bootstrap-nixos-wsl";
      };

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          nix-quality =
            pkgs.runCommand "nix-quality"
              {
                nativeBuildInputs = with pkgs; [
                  deadnix
                  findutils
                  nixfmt
                  statix
                ];
              }
              ''
                find ${self} -type f -name '*.nix' -print0 | xargs -0 nixfmt --check
                statix check ${self}
                deadnix --fail ${self}
                touch "$out"
              '';

          lua-format =
            pkgs.runCommand "lua-format"
              {
                nativeBuildInputs = [ pkgs.stylua ];
              }
              ''
                stylua \
                  --check \
                  --config-path ${self}/nvim/.config/nvim/stylua.toml \
                  ${self}/nvim/.config/nvim \
                  ${self}/wezterm/.config/wezterm
                touch "$out"
              '';

          zsh-syntax =
            pkgs.runCommand "zsh-syntax"
              {
                nativeBuildInputs = [ pkgs.zsh ];
              }
              ''
                zsh -n ${self}/zsh/.zshenv
                zsh -n ${self}/zsh/.zshrc
                touch "$out"
              '';

          bash-syntax =
            pkgs.runCommand "bash-syntax"
              {
                nativeBuildInputs = [ pkgs.bash ];
              }
              ''
                bash -n ${self}/bash/.bash_profile
                bash -n ${self}/bash/.bashrc
                touch "$out"
              '';
        }
      );

      # Development shell (optional but useful)
      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.mkShell {
            packages = with pkgs; [
              deadnix
              git
              nil # Nix LSP
              nixfmt
              statix
              stylua
              vim
              zsh
            ];
            shellHook = ''
              echo "Dotfiles development environment"
              echo "Use 'nixos-rebuild' to apply NixOS and Home Manager configurations"
            '';
          };
        }
      );
    };
}
