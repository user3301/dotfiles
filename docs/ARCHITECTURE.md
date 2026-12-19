# Dotfiles Architecture

## Platform boundaries

Application configuration is shared; package management is not.

```text
NixOS WSL2 / native                   macOS / Arch Linux
  flake.nix                            Brewfile / pacman-packages.txt
    systems/ + home/                     native package installation
      Home Manager symlinks              GNU Stow symlinks
                \                        /
                 shared application files
```

Only NixOS uses the Nix modules. macOS uses Homebrew Bundle and Stow; Arch Linux
uses pacman and Stow. Neither native package manifest promises the same package
set or exact versions as NixOS.

## Repository layout

| Path | Responsibility |
| --- | --- |
| `flake.nix`, `flake.lock` | NixOS outputs, pinned inputs, overlays, checks, development shells |
| `systems/common.nix` | Settings shared by both hosts: Nix, garbage collection, user, Zsh, base packages |
| `systems/wsl/configuration.nix` | WSL integration, Docker, nix-ld, `/bin` extras for VS Code |
| `systems/native/configuration.nix` | Native boot, networking, X11/Qtile/LightDM, SSH |
| `systems/hardware/hardware-vb.nix` | Currently imported VirtualBox hardware and filesystem config |
| `home/nixos-wsl.nix`, `home/nixos-native.nix` | Host-only module imports, packages, and state version |
| `home/modules/` | Shared NixOS user packages and links |
| `scripts/bootstrap-nixos-wsl.sh` | One-time NixOS-WSL bootstrap app |
| `Brewfile`, `pacman-packages.txt` | Native macOS and Arch package lists |
| `Makefile` | Native package/Stow helpers and NixOS WSL maintenance commands |
| `.github/workflows/ci.yml` | Quality checks and WSL evaluation |
| Application directories | Stow-compatible, editable configuration |

Stow packages are `aerospace`, `bash`, `fastfetch`, `git`, `helix`, `herdr`, `lazygit`,
`nvim`, `vim`, `wezterm`, `yazi`, and `zsh`. Most use
`<package>/.config/<application>/`; Bash and Zsh contain home-directory startup
files. AeroSpace is macOS-only. Both Stow and Home Manager link Vim's
`vim/.vimrc` to `~/.vimrc`.

## Nix flake

The inputs are `nixpkgs` (NixOS 26.11), `home-manager` (release-26.11),
`nixos-wsl`, `claude-code-nix`, and `herdr`. `flake.lock` records the resolved
revisions.

`mkSystem` builds each x86_64 host from the host's modules,
`systems/common.nix`, the Claude Code overlay, and the host's
Home Manager configuration. The username is defined once as `user`
in `flake.nix` and passed to the NixOS modules as the `user` argument. Home
Manager uses `useGlobalPkgs = true`, so it receives those same overlaid
packages; `useUserPackages = true` installs home packages through the NixOS
user profile. The flake passes `inputs` to both module layers.
See [version pinning](EXAMPLE-VERSION-PINNING.md) for the package exceptions.

| Output | Scope |
| --- | --- |
| `nixosConfigurations.nixos-wsl` | x86_64 WSL system and home |
| `nixosConfigurations.nixos-wsl-bootstrap` | Same WSL configuration plus activation-time checkout creation |
| `nixosConfigurations.nixos-native` | x86_64 native system and home |
| `packages.x86_64-linux.bootstrap-wsl` | Packaged bootstrap shell script |
| `apps.x86_64-linux.bootstrap-wsl` | Runnable bootstrap entry point |
| `checks.<system>` | Nix quality, Lua format, Zsh syntax, Bash syntax |
| `formatter.<system>` | nixfmt |
| `devShells.<system>.default` | Repository editing and lint tools |

The checks, formatter, and development shell support `x86_64-linux` and
`aarch64-linux`. There is no ARM NixOS host output, no standalone Home Manager
output, and no Darwin output.

The bootstrap activation creates `/home/user3301/dotfiles` if absent, using a
Git clone owned by `user3301`. Both normal NixOS homes require that mutable
checkout; the native output does not create it.

## Home Manager modules

| Module | What it manages |
| --- | --- |
| `common.nix` | Imports the shared modules below, `config.lib.dotfiles.link` helper, XDG, Home Manager CLI, archive tools |
| `shell.nix` | Oh My Zsh, Bash completion, McFly, zoxide, Bash/Zsh startup symlinks |
| `dev-tools.nix` | CLI/build tools (incl. Vim, ripgrep, fd, OpenSSL, gcc), Vim config link, Kubernetes/Azure tools, nix-tree, Claude Code, Copilot CLI, devcontainer |
| `git.nix` | gh (via `programs.gh`, SSH protocol), Lazygit, delta, GnuPG and GPG agent, Git/Lazygit symlinks |
| `neovim.nix` | Language servers, formatters, Tree-sitter, inotify-tools, Neovim symlink |
| `helix.nix` | Helix (`hx`), csharp-ls, PowerShell Editor Services, Helix symlink; reuses gopls and rust-analyzer |
| `terminal.nix` | Herdr, Yazi, Herdr/Yazi/Fastfetch symlinks |
| `wezterm.nix` | WezTerm symlink; imported only by the native home |
| `languages.nix` | Go, Rust, .NET 10, Protobuf, Python, Node.js toolchains |

Both NixOS homes use .NET SDK 10 (10.0.404 in the current lockfile) from the
shared `languages.nix` module, replacing .NET 8.

The WSL home adds PowerShell and sets `systemd.user.startServices = "suggest"`
so activation does not try to start user services before a normal WSL login.
The native home adds WezTerm and its config link. Neovim, Git, wget, and curl
(plus Docker Compose on WSL and Firefox on native) are system packages and are
not repeated in Home Manager. NixOS enables Zsh system-wide; the shell module
links the hand-written startup files rather than generating them with Home
Manager's shell programs, so shell environment variables live in those files.

Zsh loads `.zshenv` and its optional `.zshenv.local` override once during
startup; `.zshrc` does not source them again. The default editor is set before
the local override, while interactive aliases are defined in `.zshrc` after
Oh My Zsh so its aliases do not replace the eza defaults.

Fastfetch keeps the auto-detected logo beside the system information. Its WM
module shows the window manager name, protocol, and any detected plugin, but
omits the version: WSLg can report multiline build metadata as its version,
which would overwrite the logo.

## Mutable configuration and reproducibility

Home Manager uses `mkOutOfStoreSymlink` (wrapped by `config.lib.dotfiles.link`)
to link application directories or startup files into `/home/user3301/dotfiles`. Stow links the same files on macOS
and Arch Linux. Editing a linked file changes the checkout immediately; reload
the application to pick it up. Adding a Nix module, package, or link requires a
NixOS rebuild; adding Stow-managed paths may require rerunning Stow.

Nix pins package sources, not the live contents of these symlinked files.
System rollback does not roll back mutable dotfiles. Neovim plugins have their
own `lazy-lock.json` and are downloaded by lazy.nvim, not provisioned by the
Nix flake. Herdr plugins and credentials are also managed separately.

Git identity/signing overrides and local shell settings are ignored by Git.
Herdr can write runtime state into its symlinked config directory; `.gitignore`
excludes those files. See [deployment](DEPLOYMENT.md#local-settings-and-manual-steps).

## Existing CI

`.github/workflows/ci.yml` runs on pushes to `master`, pull requests, and manual
dispatch. On Ubuntu it lints GitHub Actions, installs Nix, enables a binary
cache, builds the four `x86_64-linux` checks, and evaluates the WSL system
derivation:

```sh
nix build --no-link \
  .#checks.x86_64-linux.nix-quality \
  .#checks.x86_64-linux.lua-format \
  .#checks.x86_64-linux.zsh-syntax \
  .#checks.x86_64-linux.bash-syntax
nix eval --raw '.#nixosConfigurations.nixos-wsl.config.system.build.toplevel.drvPath'
```

Nix quality runs nixfmt, statix, and deadnix on Nix files. Lua formatting uses
StyLua for Neovim and WezTerm. Shell checks parse the Bash and Zsh startup
files. CI does not build full NixOS systems, evaluate the native host, install
Homebrew/pacman packages, or activate Stow links.

`nix develop` provides deadnix, Git, nil, nixfmt, statix, StyLua, Vim, and Zsh.
