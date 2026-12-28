# Quick Reference

Run checkout commands from `~/dotfiles`. Read [deployment](DEPLOYMENT.md) for
prerequisites and conflict handling before the first setup.

## macOS and Arch Linux

| Task | macOS | Arch Linux |
| --- | --- | --- |
| Install/update manifest packages | `brew bundle --file=Brewfile` | `sudo pacman -Syu --needed - < pacman-packages.txt` |
| Install packages and link dotfiles | `make setup-mac` | `make setup-arch` |
| Package manifest | `Brewfile` | `pacman-packages.txt` |

Homebrew must already be on `PATH` for `make setup-mac`. Stow does not install
shell frameworks or missing applications; the manifests are not the full NixOS
package set.

```sh
# Default non-AeroSpace links
make stow

# Select only desired packages
make stow STOW_PACKAGES="git nvim"

# Preview a selection
stow --simulate --verbose --target="$HOME" git nvim

# Remove only Stow-managed links for a selection
stow --delete --target="$HOME" git nvim

# macOS-only configuration
stow --target="$HOME" aerospace
```

`make stow` selects `bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh`.
`make setup-mac` adds `aerospace`. Do not Stow paths managed by Home Manager.

## NixOS WSL2

```sh
# Bootstrap an existing NixOS-WSL installation
nix --extra-experimental-features 'nix-command flakes' run github:user3301/dotfiles#bootstrap-wsl

# After restarting WSL from PowerShell with wsl --shutdown:
cd ~/dotfiles
make switch

# Build without activation
make build

# List package version changes an update would bring (flake.lock untouched)
make outdated

# Update locked inputs, then rebuild
make update
make switch
```

For an existing checkout, `make setup-wsl-nixos` stages the configuration with
`nixos-rebuild boot`; it requires a WSL restart.

## Native NixOS

For a fresh X570 install, follow the [dedicated SSD guide](NIXOS-X570.md).
When replacing the TTY1 login or switching from Nouveau to NVIDIA,
[stage the change for reboot](DEPLOYMENT.md#native-nixos). For routine
rebuilds, choose **one** target to activate NixOS and Home Manager:

```sh
# Area-51: separate /efi, /boot and /home
make setup-native-nixos

# X570: x570-root at / and X570BOOT at /boot
make setup-x570-nixos
```

Use `nix-shell -p git gnumake` if needed. `make switch` is WSL-only.

For the [X570 boot menu](DEPLOYMENT.md#x570-desktop), set `windowsEsp` once
using the verified EDK2 `map -c` name. Keep Linux Boot Manager first in UEFI.
Use **Up/Down** and **Enter** for one boot, **d** to remember the preferred
entry, or **F11** for the motherboard's fallback menu.

Sign in at [Noctalia Greeter](DEPLOYMENT.md#starting-the-desktop) to start
Niri and Noctalia automatically.
**Super+T** opens foot, **Super+E** opens Luciole, and **Super+B**
opens Firefox. **Super+Space** opens the launcher and **Super+Shift+E**
returns to the greeter.
To stack a terminal below the current window, press **Super+T** then `Super+(`.
Press `Super+)` to move the focused terminal back to the right.

After the first rebuild with Fcitx5, log out and back in. **Ctrl+Space**
switches between US English and Simplified Chinese Pinyin. Use
`fcitx5-configtool` to customize the input methods or shortcut.

After the first rebuild with OpenLogi, unplug and reconnect the Logitech
receiver (or reboot) so the udev rules apply, then open OpenLogi from the
launcher. It starts its background agent and enables it at login. Run
`openlogi list` to see the detected devices.

## Nix maintenance

```sh
nix flake show
nix flake check
nix develop
nix fmt -- flake.nix

nix flake update
nix flake update nixpkgs home-manager

sudo nixos-rebuild switch --rollback
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system
nix-collect-garbage
```

`nixos-rebuild test --flake .#nixos-wsl` activates temporarily; `build` does not.
System rollback does not revert linked files in the mutable checkout.
`make clean` deletes generations older than seven days and runs GC; use it only
when those rollback points are no longer needed.

Home Manager is integrated into the NixOS rebuild, not exposed as a standalone
flake output.

## Where to edit

| Change | File |
| --- | --- |
| Nix inputs, overlays, outputs, checks | `flake.nix` |
| NixOS username | `user` in `flake.nix` |
| Shared system settings/user/base packages | `modules/nixos/common.nix` |
| Shared Docker, Compose and nix-ld | `modules/nixos/development.nix` |
| WSL settings and bootstrap | `hosts/nixos-wsl/configuration.nix`, `hosts/nixos-wsl/bootstrap.nix` |
| Native boot, GPU and hardware | `configuration.nix` and `hardware-configuration.nix` in `hosts/nixos-native/` or `hosts/nixos-x570/` |
| Both desktops' networking, apps and settings | `hosts/nixos-native/desktop.nix` and its Home Manager imports |
| Niri keyboard shortcuts | `niri/.config/niri/config.kdl` |
| Noctalia bar, dock and wallpaper (native only) | `noctalia/.config/noctalia/config.toml` |
| Shared NixOS user packages | Modules imported by `home/default.nix` |
| Portable application settings | Respective Stow package |
| Local Git identity/signing | `git/.config/git/config.local` (ignored) |
| Local Zsh settings | `zsh/.zshenv.local` (ignored) |
| Local interactive Bash settings | `bash/.bashrc.local` (ignored) |

Reload applications after editing their linked config. Rebuild NixOS for Nix
changes; rerun Stow for new linked paths. Use `git add` for new files that a
Git-backed flake must include.

`make help` lists the available helpers. Full CI commands are in
[Architecture](ARCHITECTURE.md#existing-ci); package override details are in
[Version pinning](EXAMPLE-VERSION-PINNING.md).
