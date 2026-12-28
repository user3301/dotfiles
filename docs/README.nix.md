# NixOS Dotfiles

Nix manages **native NixOS and NixOS WSL2 only**. For macOS (Homebrew + Stow) or
Arch Linux (pacman + Stow), use the [deployment guide](DEPLOYMENT.md).

## First deployment

The repository includes `flake.lock`; use those revisions for the initial
deployment rather than updating inputs immediately.

On an existing NixOS-WSL distribution:

```sh
nix --extra-experimental-features 'nix-command flakes' run github:user3301/dotfiles#bootstrap-wsl
```

This creates the `user3301` configuration and clones the mutable checkout into
`/home/user3301/dotfiles` before Home Manager activation. Restart with
`wsl --shutdown` from PowerShell and reopen the distribution.

On a native machine, review the [host-specific boot and filesystem
layout](DEPLOYMENT.md#native-nixos) first. For a new X570 installation, see the
[dedicated SSD guide](NIXOS-X570.md). If replacing a TTY1 login, stage the new
greeter for reboot before using the normal switch commands below.

All host configurations are x86_64 and integrate Home Manager. There is no
separate `home-manager switch --flake` workflow. Both desktops share the WSL
command-line environment. Signing in at Noctalia Greeter
[starts Niri and Noctalia](DEPLOYMENT.md#starting-the-desktop).

## Editing and applying changes

```sh
cd ~/dotfiles

# WSL: rebuild the system and integrated home together
make switch

# Area-51 (dual GTX 1080)
make setup-native-nixos

# X570 (RTX 2070 SUPER)
make setup-x570-nixos
```

For tools requested on both native NixOS and WSL, use `modules/nixos/` for system
packages or `home/modules/*.nix` imported by `home/default.nix` for user
packages. Keep host-specific settings in `hosts/<host>/`. Add native GUI apps
to `hosts/nixos-native/desktop.nix` or its native-only Home Manager imports.
Git-backed flakes exclude new, untracked files until they are added with `git add`.

Portable configuration is linked to the checkout, so editing Lua, TOML,
shell, or Git config normally only needs an application reload. Do not Stow
over the links managed by Home Manager. Git identity belongs in the ignored
`git/.config/git/config.local`, not a generated `programs.git` configuration.

Keep `system.stateVersion` and `home.stateVersion` at their existing values
unless you have reviewed the relevant migration guidance. They select
compatibility defaults; they are not the package channel version.

## Updating packages

```sh
cd ~/dotfiles
nix flake update                  # all inputs
# Or update only selected inputs:
nix flake update nixpkgs home-manager

sudo nixos-rebuild switch --flake .#nixos-wsl
# On a desktop, use its corresponding setup target above instead
```

Review and commit `flake.lock` alongside intentional input changes. Updating
the lockfile alone does not activate packages. Azure CLI and Copilot CLI follow
the main `nixpkgs` revision. See
[version pinning](EXAMPLE-VERSION-PINNING.md) for package-source details.

`make update` updates inputs; `make upgrade` updates and rebuilds WSL.
`make outdated` previews an update without changing `flake.lock`: it builds the
WSL system against a temporary updated lock, without activating it, and lists
the package version changes from `/run/current-system`, so configuration edits
that are not switched yet also appear. `make switch`, `make build`,
`make upgrade`, and `make outdated` are WSL-specific, not host auto-detection
commands.

## Validation and troubleshooting

```sh
nix flake show
nix flake check

# Build without activation
sudo nixos-rebuild build --flake .#nixos-wsl

# Evaluate with a trace if necessary
nix eval --show-trace --raw \
  '.#nixosConfigurations.nixos-wsl.config.system.build.toplevel.drvPath'
```

`nixos-rebuild test` **does activate** the configuration, but does not make it
the boot default. Use `build` when you want no running-system changes.

CI's narrower quality/evaluation commands are listed in
[Architecture](ARCHITECTURE.md#existing-ci). Native hardware must be reviewed
on the target machine even if evaluation succeeds.

For initial commands on a system without flakes enabled, use
`nix --extra-experimental-features 'nix-command flakes' ...`. The bootstrap app
also enables those features for its rebuild.

If Home Manager reports a file conflict, inspect and back up that specific
path, then rebuild. Do not force replacement of the entire `~/.config`
directory. Inspect activation failures with:

```sh
journalctl -u home-manager-user3301.service -b
```

## Rollback and garbage collection

```sh
sudo nixos-rebuild switch --rollback
make generations
make gc
```

Integrated Home Manager packages and generated configuration belong to the
system generation. Mutable symlink targets are not rolled back; restore
application files separately from Git if necessary.

All NixOS systems enable weekly garbage collection with seven-day retention.
`make clean` runs `sudo nix-collect-garbage --delete-older-than 7d`; this removes
older system generations and can eliminate rollback options. It is not a
build-error recovery step.

## Manual components

LazyVim downloads plugins independently of Nix. Herdr's Auto Title and reviewr
plugins need manual installation. SSH keys, signing keys, and credentials are
not provisioned. See [deployment](DEPLOYMENT.md#local-settings-and-manual-steps)
and the [Neovim README](../nvim/.config/nvim/README.md).
