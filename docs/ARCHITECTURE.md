# Dotfiles Architecture

## Platform boundaries

Platforms can share portable configuration files without sharing package lists.

```text
NixOS WSL2 / native                   macOS / Arch Linux
  flake.nix                            Brewfile / pacman-packages.txt
    hosts/ + modules/nixos/ + home/       native package installation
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
| `hosts/nixos-native/configuration.nix` | Area-51 split boot, Pascal drivers, greeter retries and state versions |
| `hosts/nixos-native/hardware-configuration.nix` | Area-51 kernel modules, filesystem UUIDs and Intel CPU settings |
| `hosts/nixos-x570/configuration.nix` | X570 dedicated ESP, cross-disk Windows menu, Turing driver, zram and state versions |
| `hosts/nixos-x570/hardware-configuration.nix` | X570 kernel modules, filesystem labels and AMD CPU settings |
| `hosts/nixos-native/desktop.nix` | Both desktops: NetworkManager, Bluetooth, Noctalia Greeter, Niri, desktop tools and native-only home imports |
| `hosts/nixos-wsl/configuration.nix` | WSL integration, `/bin` extras for VS Code, Docker tuning and pruning, state versions |
| `hosts/nixos-wsl/bootstrap.nix` | WSL configuration plus one-time checkout creation |
| `modules/nixos/common.nix` | Shared Nix settings, garbage collection, user, Zsh, base packages |
| `modules/nixos/development.nix` | Docker, Compose, `docker` group membership, nix-ld |
| `home/default.nix` | Shared Home Manager entry point and live link helper |
| `home/modules/` | Shared NixOS user packages and links |
| `scripts/bootstrap-nixos-wsl.sh` | One-time NixOS-WSL bootstrap app |
| `Brewfile`, `pacman-packages.txt` | Native macOS and Arch package lists |
| `Makefile` | Package/Stow helpers, native NixOS setup and WSL maintenance commands |
| `.github/workflows/ci.yml` | Quality checks and evaluation of all NixOS configurations |
| Application directories | Stow-compatible, editable configuration |

Stow packages are `aerospace`, `bash`, `fastfetch`, `git`, `helix`, `herdr`, `lazygit`,
`niri`, `noctalia`, `nvim`, `vim`, `wezterm`, `yazi`, and `zsh`. The `niri` and
`noctalia` configs are native NixOS-only and are not in the default Stow selection. Most packages use
`<package>/.config/<application>/`; Bash and Zsh contain home-directory startup
files. AeroSpace is macOS-only. Both Stow and Home Manager link Vim's
`vim/.vimrc` to `~/.vimrc`.

## Nix flake

The inputs are `nixpkgs` (`nixos-unstable`), `home-manager` (`master`),
`nixos-wsl`, `claude-code-nix`, `herdr`, and `luciole`. `flake.lock` records
the resolved revisions.

`mkSystem` combines one host module with the shared `modules/nixos/` modules,
the Claude Code overlay, and the same `home/default.nix` on every host.
The username is defined once as `user`
in `flake.nix` and passed to the NixOS modules as the `user` argument. Home
Manager uses `useGlobalPkgs = true`, so it receives those same overlaid
packages; `useUserPackages = true` installs home packages through the NixOS
user profile. The flake passes `inputs` to both module layers.
See [version pinning](EXAMPLE-VERSION-PINNING.md) for the package exceptions.

| Output | Scope |
| --- | --- |
| `nixosConfigurations.nixos-wsl` | x86_64 WSL system and home |
| `nixosConfigurations.nixos-wsl-bootstrap` | Same WSL configuration plus activation-time checkout creation |
| `nixosConfigurations.nixos-native` | Area-51 desktop with dual GTX 1080s and separate ESP and XBOOTLDR |
| `nixosConfigurations.nixos-x570` | Ryzen 7 desktop with RTX 2070 SUPER and a dedicated NixOS SSD |
| `packages.x86_64-linux.bootstrap-wsl` | Packaged bootstrap shell script |
| `apps.x86_64-linux.bootstrap-wsl` | Runnable bootstrap entry point |
| `checks.<system>` | Nix quality, Lua format, Zsh syntax, Bash syntax |
| `formatter.<system>` | nixfmt |
| `devShells.<system>.default` | Repository editing and lint tools |

The checks, formatter, and development shell support `x86_64-linux` and
`aarch64-linux`. There is no ARM NixOS host output, no standalone Home Manager
output, and no Darwin output.

The bootstrap activation creates `/home/user3301/dotfiles` if absent, using a
Git clone owned by `user3301`. All NixOS homes require that mutable
checkout; neither desktop output creates it.

## Home Manager modules

| Module | What it manages |
| --- | --- |
| `home/default.nix` | Imports the modules below, `config.lib.dotfiles.link` helper, XDG, Home Manager CLI, archive tools |
| `shell.nix` | Oh My Zsh, Bash completion, PowerShell, McFly, zoxide, Bash/Zsh startup symlinks |
| `dev-tools.nix` | CLI/build tools (incl. Vim, ripgrep, fd, OpenSSL, gcc), Vim config link, Kubernetes/Azure tools, nix-tree, Claude Code, Copilot CLI, devcontainer |
| `git.nix` | gh (via `programs.gh`, SSH protocol), Lazygit, delta, GnuPG and GPG agent, Git/Lazygit symlinks |
| `neovim.nix` | Language servers, formatters, Tree-sitter, inotify-tools, Neovim symlink |
| `helix.nix` | Helix (`hx`), csharp-ls, PowerShell Editor Services, Helix symlink; reuses gopls and rust-analyzer |
| `terminal.nix` | Herdr, Yazi, Herdr/Yazi/Fastfetch symlinks |
| `languages.nix` | Go, Rust, .NET 10, Protobuf, Python, Node.js toolchains |
| `niri.nix` | Native only: links `niri/.config/niri` and runs `niri-auto-width.service` with the Niri session |
| `noctalia.nix` | Native only: links `noctalia/.config/noctalia` for shell settings and wallpaper images |

All NixOS homes use .NET SDK 10 (10.0.405 in the current lockfile) from the
shared `languages.nix` module, replacing .NET 8.

The WSL host sets `systemd.user.startServices = "suggest"` so activation does
not try to start user services before a normal WSL login. Neither desktop
imports NixOS-WSL or its bootstrap script. Neovim, Git, wget, curl and
Docker Compose are system packages and are not repeated in Home Manager.
NixOS enables Zsh system-wide; the shell module links the hand-written startup
files rather than generating them with Home Manager's shell programs.

Add new tools to shared modules only when WSL and native NixOS are explicitly
requested. GUI apps default to native NixOS and belong in
`hosts/nixos-native/desktop.nix` or its native-only Home Manager imports.
Neither WSL output imports this module. Native-only GUI apps can use NixOS
or Home Manager settings without a top-level Stow package.

The desktop module enables Firefox and the Luciole file manager, with GVfs
for Trash and remote folders. It also provides foot, mpv, Zed (`zed-editor`),
Xunlei (Thunder, `xunlei-uos`), the Adwaita cursor theme, `xwayland-satellite`
and `wl-clipboard`. Xunlei still requires GTK 2, so only the desktops
treat its `gtk+` package error as a warning.

`programs.localsend.enable` installs LocalSend on both desktops. By default,
the module opens port 53317 for UDP discovery and TCP file transfers.

Both GeForce GTX 1080s use NVIDIA's proprietary `legacy_580` driver with DRM
modesetting for Niri. This is the last branch that supports Pascal GPUs.
On the Area-51, `greetd` retries at five-second intervals, with a limit of
12 starts in 90 seconds, while the display GPU becomes ready. The X570's
single RTX 2070 SUPER uses the stable driver's open kernel modules instead.
Both desktops load `nvidia_drm` during system initialization.
`programs.steam.enable` installs Steam and enables 32-bit graphics support.
Both desktops also include Heroic Games Launcher (`heroic`) for Epic, GOG
and Amazon Games.

`programs.openlogi.enable` installs OpenLogi for Logitech devices and the udev
rules that let the signed-in user access them. OpenLogi starts its own
background agent and enables `openlogi-agent.service` to run it at login. The
desktop module copies that unit to `/etc/xdg/systemd/user` as a regular file.
Enabling a unit that NixOS symlinks would pin its current store path in
`~/.config/systemd/user`, which breaks after updates and garbage collection.

Fontconfig gives `thunder` a static WenQuanYi Micro Hei fallback because it
displays Chinese characters as squares with the variable Noto CJK font.
The native monospace default is `JetBrainsMono Nerd Font Mono` so foot
can display Neovim's icons. Home Manager generates `~/.config/foot/foot.ini`
with an 11.25 pt font and no title bar.

Both desktops use foot as the default terminal. Niri sets `TERMINAL=foot`
for apps it launches, including Noctalia and Luciole. Apps that use
`xdg-terminal-exec` select `foot.desktop`.

The Noctalia Greeter module enables `greetd` on TTY1. After
[sign-in](DEPLOYMENT.md#starting-the-desktop), Niri's Wayland session entry
runs `niri-session`. Niri 26.12 prefers
`dbus-update-activation-environment --systemd --all` to pass the login
environment to D-Bus and systemd without a deprecation warning.

Niri launches Noctalia via `spawn-at-startup` in
`config.kdl`, not a second systemd user service. The same file ships as
`/etc/niri/config.kdl` for deployments where the live checkout doesn't have
the Niri config yet.

`scripts/niri-auto-width.py` listens to Niri's event stream and sizes columns
by window ID without changing focus. It tracks each workspace separately,
counts a vertical stack as one column and leaves manual resizing alone until
the columns change.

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
cache, builds the four `x86_64-linux` checks, and evaluates each NixOS system
derivation:

```sh
nix build --no-link \
  .#checks.x86_64-linux.nix-quality \
  .#checks.x86_64-linux.lua-format \
  .#checks.x86_64-linux.zsh-syntax \
  .#checks.x86_64-linux.bash-syntax
for host in nixos-wsl nixos-wsl-bootstrap nixos-native nixos-x570; do
  nix eval ".#nixosConfigurations.$host.config.system.build.toplevel.drvPath"
done
```

Nix quality runs nixfmt, statix, and deadnix on Nix files. Lua formatting uses
StyLua for Neovim and WezTerm. Shell checks parse the Bash and Zsh startup
files. CI does not build full NixOS systems, validate physical hardware, install
Homebrew/pacman packages, or activate Stow links.

`nix develop` provides deadnix, Git, nil, nixfmt, statix, StyLua, Vim, and Zsh.
