# Deployment Guide

| Platform | Packages | Dotfiles |
| --- | --- | --- |
| macOS | Homebrew Bundle using the root `Brewfile` | GNU Stow |
| Arch Linux | pacman using the root `pacman-packages.txt` | GNU Stow |
| NixOS WSL2 | Nix flake, `nixos-wsl` | Integrated Home Manager |
| Native NixOS | Nix flake, `nixos-native` or `nixos-x570` | Integrated Home Manager |

Nix is not required or configured for macOS or Arch Linux. The native package
lists do not mirror the larger NixOS package set.

## Before installing

Review the configuration before using it on another machine. Back up individual
files that would conflict with symlinks; neither Stow nor Home Manager should
overwrite your existing configuration. Do not use `stow --adopt` unless you
intend to move existing files into this repository.

Keep the checkout at `~/dotfiles`. NixOS explicitly expects
`/home/user3301/dotfiles`, and the Zsh local override also uses `~/dotfiles`.
Do not run Stow on paths already managed by Home Manager.

For macOS and Arch Linux, start with Git installed and clone the repository:

```sh
git clone https://github.com/user3301/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

On macOS, Apple's Command Line Tools provide Git and Make; install them with
`xcode-select --install` if needed. On Arch Linux, install Git first with
`sudo pacman -Syu --needed git`. If Make is not yet available, use the direct
package installation commands below; the Arch list includes `base-devel`.

## macOS

Install [Homebrew](https://brew.sh/) if necessary (`make install-brew` runs its
installer). Follow the installer's shell setup instructions so `brew` is on
`PATH`; the prefix differs between Apple Silicon and Intel.

```sh
cd ~/dotfiles
brew bundle --file=Brewfile
```

The Brewfile installs GNU Stow, git-delta, Helix, Herdr, WezTerm, and AeroSpace. It does
not install the full NixOS toolchain or manage macOS system preferences.

Before enabling the Zsh configuration, read [Shell and application
dependencies](#shell-and-application-dependencies). Then preview and create links:

```sh
stow --simulate --verbose --target="$HOME" \
  bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh aerospace
stow --target="$HOME" \
  bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh aerospace
```

`make setup-mac` runs the Brewfile installation and Stow steps in order. It
requires Homebrew to be installed already and does not change your login shell.
On later updates, rerun `brew bundle --file=Brewfile` for manifest changes and
Stow when adding config files or packages.

## Arch Linux

Install the root package list using a full system upgrade, avoiding partial
upgrades:

```sh
cd ~/dotfiles
sudo pacman -Syu --needed - < pacman-packages.txt
```

The list includes Git, OpenSSH, Stow, Helix, Zsh, eza, Lazygit, fd, ripgrep, GitHub CLI,
xclip, `base-devel`, sudo, and which. It does not include every configured
application: for example, Neovim and delta need to be installed separately if
you use the editor and Git configurations.

After preparing the dependencies below, link the desired packages:

```sh
stow --simulate --verbose --target="$HOME" \
  bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh
stow --target="$HOME" \
  bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh
```

With Make available, `make setup-arch` installs the pacman list and then creates
these links. AeroSpace is macOS-only and is not included.

## Shell and application dependencies

Stow only creates links; it does not install applications or their dependencies.
Add desired macOS packages to `Brewfile`, or Arch packages to
`pacman-packages.txt`, and rerun the corresponding install command.

The shared Zsh config unconditionally loads Oh My Zsh from `~/.oh-my-zsh`.
On macOS and Arch Linux, install it before opening a shell with this config.
If that directory does not already exist:

```sh
git clone https://github.com/ohmyzsh/ohmyzsh.git ~/.oh-my-zsh
```

Zsh uses the `pygmalion` theme and the Git, z, colored-man-pages, asdf, and vi-mode
plugins. Its `ls` aliases require eza. Both shells select `nvim` as the editor,
so install Neovim or adjust the editor setting. McFly is optional; Bash also
uses zoxide when installed. The asdf plugin/shim path does not install asdf or
any language runtimes.

Git and Lazygit use delta. Configure your Git identity and signing key using
the [Git README](../git/.config/git/README.md). Language-server and formatter
dependencies are covered in the [Neovim README](../nvim/.config/nvim/README.md).
Helix's C#, Go, PowerShell, and Rust setup is covered in the
[Helix guide](HELIX.md); native manifests install the editor, not its language servers.
WezTerm's font configuration requests JetBrains Mono, Ubuntu Mono, and More
Perfect DOS VGA; install desired fonts separately on non-NixOS machines.

The default `make stow` selection is:
`bash fastfetch git helix herdr lazygit nvim vim wezterm yazi zsh`.
You can link a smaller subset:

```sh
make stow STOW_PACKAGES="git nvim"
```

`make setup-mac` adds `aerospace` to that selection. On macOS and Arch, the
`vim` package links `~/.vimrc` to `vim/.vimrc`. On NixOS, Home Manager links
the same file. After linking, `vim` loads it automatically; `v` and `$EDITOR`
still use Neovim.

After installing Zsh, `make set-default-shell` registers it in `/etc/shells`
if needed and calls `chsh`. Log out and back in afterward.

### Migrating an existing Nix-managed macOS or Arch home

Removing this repository's old Nix configuration does not uninstall Nix or
remove links from a previously activated generation. Back up local overrides,
install native replacements, and retire the previous Home Manager/nix-darwin
setup using the tooling that created it before Stowing the same paths. Check
existing links with `ls -l`; do not let Stow write through an old Nix-managed
directory. NixOS homes should continue using Home Manager instead.

## NixOS WSL2

Start with an existing [NixOS-WSL](https://github.com/nix-community/NixOS-WSL)
distribution, not Ubuntu or another WSL distribution. From a user able to run
sudo:

```sh
nix --extra-experimental-features 'nix-command flakes' run github:user3301/dotfiles#bootstrap-wsl
```

The app in `scripts/bootstrap-nixos-wsl.sh` checks for WSL and `nixos-rebuild`,
then switches to `nixos-wsl-bootstrap`. That configuration creates `user3301`
and clones the repository to `/home/user3301/dotfiles` before Home Manager
activation. An existing Git checkout is left intact; an existing non-checkout
at that path is rejected. It can be rerun after an interrupted bootstrap.
`DOTFILES_FLAKE` overrides the rebuild's flake reference, not the clone URL.

From PowerShell, restart WSL:

```powershell
wsl --shutdown
```

Reopen as `user3301`, then use the normal output for subsequent changes:

```sh
cd ~/dotfiles
make switch
```

The WSL configuration enables Zsh, Docker, Windows interoperability, and
`nix-ld`; the SSH server is disabled. It also links `uname` into `/bin`
(`wsl.extraBin`) because VS Code's WSL agent host runs `uname` before a login
shell sets up the NixOS `PATH`. WezTerm is not installed or linked by this
home configuration: the terminal runs on the Windows host and must be configured
there separately.

For an existing checkout at the expected user path, `make setup-wsl-nixos` is
the alternate boot-staging workflow. It links the WSL system module into
`/etc/nixos/configuration.nix` and runs `nixos-rebuild boot --flake .#nixos-wsl`.
Restart WSL afterward. Continue using explicit `--flake` commands: that module
alone is not the full configuration. Existing links to `systems/wsl/configuration.nix`
still work through a forwarding module; there is no need to rerun setup.

## Native NixOS

The desktops share applications and Home Manager links, **not** hardware or
boot partitions. Run rebuilds from `~/dotfiles` as `user3301`. Neither Make
target partitions disks. `make switch`, `make build` and `make upgrade` are
WSL-only.

| Machine | Flake output | Normal rebuild |
| --- | --- | --- |
| Area-51 R5, two GTX 1080s | `nixos-native` | `make setup-native-nixos` |
| MSI X570-A PRO, RTX 2070 SUPER | `nixos-x570` | `make setup-x570-nixos` |

### X570 desktop

Follow the [dedicated SSD installation guide](NIXOS-X570.md) for a fresh
install. The BIWIN M350 and Windows' Samsung 970 EVO Plus have the **same
capacity**. Only the BIWIN gets a new GPT: a 2 GiB FAT32 ESP labeled
`X570BOOT` at `/boot` and the remaining space as ext4 labeled `x570-root`
at `/`, including `/home` and `/nix`. These must be unique **filesystem**
labels. There is no `/efi`, XBOOTLDR, disk swap or Windows mount.

Set the BIWIN's **Linux Boot Manager** first in UEFI. The five-second
systemd-boot menu handles daily OS selection; **F11** is a fallback, not
required on every boot. Use the arrow keys and Enter for one boot or
lowercase **d** to save the highlighted entry as preferred.

Windows is on a different ESP. With `windowsEsp = null`, the X570 exposes
**EDK2 UEFI Shell** instead of guessing a Windows entry. The base install
in the guide enables that shell too. Follow steps 07-08: match `map -c`
to the Samsung ESP's GPT `PARTUUID`, verify its Microsoft bootloader boots
Windows, then set `windowsEsp` in `hosts/nixos-x570/configuration.nix` to
the verified `HD...` name without a colon. This replaces the shell menu
entry with **Windows 11**; it does not copy or modify Windows boot files.
To rediscover a changed mapping, restore `null`, stage a rebuild and reboot.

After booting the base installation, compare its generated hardware file
and actual mounts with `hosts/nixos-x570/hardware-configuration.nix`. Preserve
the label-based mounts. Before switching from the text console to the NVIDIA
driver and greeter, build and stage the first desktop generation for reboot:

```sh
export NIX_CONFIG='extra-experimental-features = nix-command flakes'
cd ~/dotfiles &&
  findmnt -M / -S /dev/disk/by-label/x570-root &&
  findmnt -M /boot -S /dev/disk/by-label/X570BOOT &&
  nix eval --no-update-lock-file --raw .#nixosConfigurations.nixos-x570.config.boot.loader.systemd-boot.extraEntries \
    --apply 'entries: entries."windows_11.conf"' &&
  nix build --no-link --no-update-lock-file .#nixosConfigurations.nixos-x570.config.system.build.toplevel &&
  nixos-rebuild boot --flake .#nixos-x570 --sudo
```

The Windows entry check is for the configured menu, not discovery mode.
Stop if either mount is wrong or a command fails. Reboot without pressing
F11, try both systems and confirm `nvidia-smi` shows the RTX 2070 SUPER.
For subsequent updates,
`make setup-x570-nixos` checks both mounts before switching. Keep the
original console generation available until both operating systems boot.

### Area-51 desktop

`nixos-native` targets the installed x86_64 machine named `nixos`. It uses
NetworkManager and boots to Noctalia Greeter. The SSH server is disabled.
The systemd-boot layout has the EFI system partition at `/efi`, a separate
XBOOTLDR partition at `/boot`, and separate ext4 filesystems for `/` and `/home`.
**The UUIDs in `hosts/nixos-native/hardware-configuration.nix` are specific to
this machine.** This is not a disk installer or a generic hardware profile.

Bluetooth powers on at boot. Run `bluetoothctl list` to see the controllers.

Keep the checkout at `/home/user3301/dotfiles`. When replacing a console login
on TTY1 or switching from Nouveau to NVIDIA, stage the change for the next
boot to avoid interrupting the running session.
Run this in an interactive terminal from the checkout or worktree, then reboot:

```sh
NIX_CONFIG='extra-experimental-features = nix-command flakes' \
  nixos-rebuild boot --flake .#nixos-native --sudo
```

Allow about a minute for the NVIDIA displays to come up. After sign-in,
run `nvidia-smi` to confirm it lists both GTX 1080s and a 580-series driver.
If the screen stays blank, try **Ctrl+Alt+F2** and check
`journalctl -b -u greetd`. If the greeter hit its start limit before the
displays were ready, run `sudo systemctl reset-failed greetd` followed by
`sudo systemctl restart greetd` from that text console. If needed, choose
the last working generation in the boot menu, not necessarily the immediately
preceding one.

Before the first rebuild that links Noctalia, check `~/.config/noctalia`.
If it's an empty directory, run `rmdir ~/.config/noctalia`. If it contains
files, back it up and move it aside. Leave an existing Home Manager link alone.

For normal rebuilds, run as `user3301`:

```sh
cd ~/dotfiles
make setup-native-nixos
```

If Git or Make is missing, use `nix-shell -p git gnumake` to get them
temporarily. When working on a branch in a separate worktree, run Make in
that worktree. Home Manager still links the application files in `~/dotfiles`.

The target checks for the checkout and separate mounts, enables flakes for the
command, and runs `nixos-rebuild switch --flake .#nixos-native --sudo`. This
activates both NixOS and Home Manager without replacing `/etc/nixos` files.
To build without activating instead:

```sh
NIX_CONFIG='extra-experimental-features = nix-command flakes' \
  nixos-rebuild build --flake .#nixos-native
```

Log out and back in after the first switch to pick up Zsh and `docker` group
membership. The group grants root-equivalent access. All NixOS hosts provide the
same CLI tools, language toolchains, PowerShell, Docker, Compose, and `nix-ld`.
WSL's Docker daemon tuning and weekly pruning stay on WSL. **`make switch`
targets WSL, not this host.**

### Starting the desktop

Noctalia Greeter preselects your account and the **Niri** session. Enter your
password to start Niri, which launches Noctalia. You don't need to run
`niri-session` yourself. To match the login screen to your wallpaper and
colors, use **Settings → Security → Noctalia Greeter → Sync Now** in Noctalia.

Niri skips the shortcut overlay at login. Press **Super+Shift+/** to show it.
Use **Super+T** for foot, **Super+E** for the Luciole file manager,
and **Super+B** for Firefox. **Super+Space** opens the launcher and
**Super+S** opens the control center.
**Super+Shift+E** ends the session and returns to the greeter.
If the login screen doesn't appear, use
**Ctrl+Alt+F2** for a text login and inspect `journalctl -b -u greetd`.

On each workspace, a single tiled column fills the available width. A second
column splits the space evenly. Further columns stay half-width; move between
them with **Super+Left/Right**. Closing either of the last two expands the
remaining column. Floating dialogs don't count. **Super+F** toggles fullscreen
for the focused window. **Super+Shift+F** toggles column maximization.

Use `Super+(` (left) or `Super+)` (right) to stack a lone window below the
windows in the adjacent column. On a US keyboard, these are **Super+Shift+9**
and **Super+Shift+0**, respectively. If the focused window is already stacked,
the same keys move it into a new column on that side. **Super+Up/Down**
switches focus within the stack.

Home Manager links `~/.config/niri` to `~/dotfiles/niri/.config/niri`. If
that checkout doesn't have the file yet, Niri uses `/etc/niri/config.kdl`
from the worktree you rebuilt. Run `niri validate` to check the configuration.

In foot, `Ctrl++` and `Ctrl+-` change the font size without resizing the
window. `Ctrl+0` restores the default size. Niri reports `tiled-state true`
to foot even in floating mode so the text grid fits the window.

Home Manager links `~/.config/noctalia` to `~/dotfiles/noctalia/.config/noctalia`.
The `[shell]` setting `polkit_agent = true` lets Noctalia show password
prompts when Luciole needs permission to mount an internal drive.

With `[location]` set to `auto_locate = true`, Noctalia uses noctalia.dev
to estimate each desktop's location from its public IP address and sends
the approximate coordinates to Open-Meteo for weather forecasts.

`[wallpaper.default]` points to `~/.config/noctalia/wallpapers/gruvbox_tux.png`
in the linked directory. Noctalia crops the image separately for each monitor
so Tux stays centered on both landscape and portrait displays.

In `config.toml`, `margin_ends = 0` makes the default bar span the screen.
The launcher at the top left uses the system's NixOS snowflake icon.
The center of the bar shows the date, time and CPU usage percentage.
The dock pins Luciole, foot, Firefox, Steam and Zed in that order.
With `show_dots = true`, the dock shows one dot per open window below each
app icon, up to three dots. The focused app's dots use the primary color.
The dock reserves space and stays visible even when a column is maximized.
A fullscreen window covers the dock only on its own monitor.

`icon_shadow = true` works around dim dock icons. To correct washed-out
colors after login, Noctalia's `started` hook waits two seconds and runs
`noctalia msg dock-reload` once. This refreshes the dock on both monitors
without changing the pinned apps.
Noctalia saves GUI and IPC overrides in `~/.local/state/noctalia/settings.toml`,
which takes precedence over the linked config.

### Monitor layout

Both copies of the Niri config optionally load `~/.config/niri-outputs.kdl`.
Keep this file outside the checkout: it identifies each monitor by make,
model and serial because DisplayPort names can change after switching inputs.
Without it, Niri arranges the monitors automatically.

On reinstall, restore the local file or recreate it using the full quoted
monitor names from `niri msg outputs` in place of the placeholders below.
The left display starts focused; its logical width determines the right
display's horizontal position.

```kdl
output "LEFT MAKE MODEL SERIAL" {
    position x=0 y=0
    focus-at-startup
}

output "RIGHT MAKE MODEL SERIAL" {
    transform "270"
    position x=2560 y=0
}
```

On the X570, each monitor has its own Noctalia desktop clock and weather
widget in `~/.local/state/noctalia/settings.toml`. List all four widget IDs
in `desktop_widgets.widget_order`. Set each widget's `output` to the monitor
serial from `niri msg outputs`, not the connector name, so the widgets stay
on the same screens when DisplayPort numbers change.

`focus-at-startup` only applies after sign-in. On the X570, Noctalia Greeter
uses a separate local layout in `/var/lib/noctalia-greeter/sync.toml`. It
centers the pointer on the first connected display in `layout`. List the
landscape monitor first and use the same full monitor names as above:

```toml
[output]
layout = "LEFT MAKE MODEL SERIAL:0,0; RIGHT MAKE MODEL SERIAL:2560,0"
transforms = "LEFT MAKE MODEL SERIAL:normal; RIGHT MAKE MODEL SERIAL:270"
scales = "LEFT MAKE MODEL SERIAL:1; RIGHT MAKE MODEL SERIAL:1"
```

Keep the other tables intact. **Sync Now** can replace these identifiers
with connector names, so check the layout after syncing the login theme.

### NixOS username

Both NixOS outputs take the username from `user` in `flake.nix` (`user3301`).
Changing it there renames the system user, the Home Manager user and home
directory, and the WSL bootstrap's clone target. The bootstrap script still
names `user3301` in its messages (`target_user` in
`scripts/bootstrap-nixos-wsl.sh`), and the clone URL names the GitHub account.

## Local settings and manual steps

The following local overrides are already ignored by Git:

| File | Loaded by |
| --- | --- |
| `git/.config/git/config.local` | Shared Git config, after the defaults |
| `zsh/.zshenv.local` | `~/.zshenv`, from `~/dotfiles` |
| `bash/.bashrc.local` | Interactive Bash, from `$DOTFILES/bash` |

Do not commit credentials or private keys. There is no automated secrets
provisioning.

Install Herdr's [Auto Title](https://github.com/kryptamine/herdr-auto-title) and
[reviewr](https://github.com/persiyanov/herdr-reviewr) plugins manually when using
Herdr. The tracked config binds `Alt+r` to reviewr; plugin state is ignored.
Herdr and Fastfetch auto-start snippets in `.zshrc` are commented out.

See [NixOS maintenance](README.nix.md) and the
[command reference](QUICK_REFERENCE.md) for updates and troubleshooting.
