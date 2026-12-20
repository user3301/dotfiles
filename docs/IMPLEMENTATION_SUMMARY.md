# Current Configuration Summary

| Platform | Managed by this repository | Not managed |
| --- | --- | --- |
| NixOS WSL2 | System, integrated Home Manager, packages, mutable config links, bootstrap checkout | Windows terminal setup |
| Native NixOS | Noctalia Greeter, Niri/Noctalia desktop, installed hardware layout, shared toolchain and Home Manager links | Automatic login or disk installation |
| macOS | Brewfile package installation and GNU Stow links | Nix configuration or macOS system preferences |
| Arch Linux | Root pacman package list and GNU Stow links | Nix configuration or system services |

The NixOS outputs target x86_64. Linux x86_64 and ARM64 have repository quality
checks, a formatter, and a development shell. There are no standalone Home
Manager or Darwin outputs.

## Shared files, separate package sets

Application files remain Stow-compatible. NixOS links them with Home Manager's
`mkOutOfStoreSymlink`; macOS and Arch link them with Stow. NixOS expects the
checkout at `/home/user3301/dotfiles`.

Both NixOS hosts use the same Home Manager modules for shells, development
tools, Git, Neovim, Helix, terminal tools and language toolchains. They also
share Docker, Compose and nix-ld. Use `make setup-native-nixos` to bootstrap or
rebuild the installed machine. The macOS and Arch package manifests are
independent and do not reproduce the entire NixOS environment.

Nix package sources are locked in `flake.lock`. Mutable config files,
Homebrew/pacman packages, Neovim plugin installation, Herdr plugins, and secrets
are not made reproducible by that lockfile.

CI runs GitHub Actions linting, four Nix flake quality checks, and evaluation
of the native, WSL and WSL bootstrap configurations. It does not deploy
machines or install native macOS/Arch packages.

## Documentation map

| Guide | Purpose |
| --- | --- |
| [Deployment](DEPLOYMENT.md) | Platform setup, hardware, dependencies, local overrides |
| [NixOS](README.nix.md) | Rebuilds, updates, rollback, garbage collection |
| [Architecture](ARCHITECTURE.md) | Modules, outputs, symlinks, CI |
| [Quick reference](QUICK_REFERENCE.md) | Common commands and file locations |
| [Version pinning](EXAMPLE-VERSION-PINNING.md) | Current Nix package overrides |
