# Nix Package Version Pinning

This guide describes the overrides in `flake.nix`. They apply to NixOS only;
macOS and Arch Linux packages come from `Brewfile` and `pacman-packages.txt`.

## Main package set

`nixpkgs` tracks `nixos-26.11` and Home Manager tracks `release-26.11`.
`flake.lock` pins their resolved commits. Updates are explicit:

```sh
nix flake update nixpkgs home-manager
```

This updates the lockfile, not the running system. Rebuild the selected NixOS
configuration afterward.

## Azure CLI: main package set

`home/modules/dev-tools.nix` installs `pkgs.azure-cli` from the main locked
`nixpkgs` input. There is no separate Azure CLI input or version override;
updating `nixpkgs` also updates Azure CLI and its dependencies.

Inspect the actual package selected by the system:

```sh
nix eval --raw '.#nixosConfigurations.nixos-wsl.pkgs.azure-cli.version'
```

## Copilot CLI: main package set

`home/modules/dev-tools.nix` installs `pkgs.github-copilot-cli` from the main
locked `nixpkgs` input. The repository does not override its version, source
hashes, or dependencies. It uses the stock nixpkgs packaging, including its
treatment of optional GUI/webview libraries; no extra GTK/WebKit libraries
are added here.

Inspect the selected version:

```sh
nix eval --raw '.#nixosConfigurations.nixos-wsl.pkgs.github-copilot-cli.version'
```

## Claude Code and Herdr

Claude Code comes from `claude-code-nix.overlays.default`. Herdr is installed
directly from `inputs.herdr.packages.<system>.default` in `terminal.nix`.
Both inputs follow the main nixpkgs package set and have their own revisions
recorded in `flake.lock`.

```sh
nix flake update claude-code-nix herdr
```

## Luciole (native NixOS only)

`hosts/nixos-native/desktop.nix` imports the NixOS module from
`github:noctalia-dev/luciole`. The input follows the main `nixpkgs` and is
pinned in `flake.lock`. To update only Luciole, run `nix flake update luciole`.

## Adding another pin

Prefer the main package set unless a specific version is required. Add package
overrides as narrowly scoped overlays to `mkSystem`. For a source-only override,
review whether the current nixpkgs patches, dependencies, and build steps still
apply to the new source.
Do not merely change `version` and assume the package source changed with it.

Keep overrides at the system package-set level so both NixOS and integrated
Home Manager see the same package. Review the lockfile diff to avoid unrelated
upgrades.

```sh
nix flake check
sudo nixos-rebuild build --flake .#nixos-wsl
sudo nixos-rebuild switch --flake .#nixos-wsl
```

Use `.#nixos-native` for the Area-51 or `.#nixos-x570` for the X570. Commit
deliberate flake and lockfile changes together.
