# Windows 11 + NixOS 双盘安装手册

**MSI X570-A PRO · Ryzen 7 3800X · 32 GiB · RTX 2070 SUPER**

NixOS 26.11 Minimal · UEFI / GPT · `nixos-x570` · `cfdisk` 交互分区 · 统一启动菜单

日常开机自动显示 **5 秒**菜单，**↑ / ↓** 选择，**Enter** 启动，**小写 d** 记住首选项。首次安装需按第 07-08 节确认一次 Windows 引导位置。把手册存到另一台设备；安装仍需联网。

## 01　重启前：认盘、备份、准备配置

> **两块 NVMe 的容量完全相同，都是 500,107,862,016 字节。** Windows 的 Disk 1 不等于 Linux 的第二块盘。只认型号、整盘字节数和实际布局，不凭序号或容量操作。

| Windows 检查结果 | 型号与内容 | 处理 |
| --- | --- | --- |
| Disk 1 · NVMe | **BIWIN M350 500GB**，MBR，0 个分区 | 唯一安装目标 |
| Disk 2 · NVMe | Samsung SSD 970 EVO Plus 500GB，GPT，Windows、C:、D:、100 MiB EFI 和恢复分区 | 不挂载、不修改 |
| Disk 0 · SATA | ST2000DM008-2FR102，2 TB，E:、F: | 不挂载、不修改 |

### BIWIN 整盘采用 GPT，只建两个分区

| 挂载点 | 大小 | GPT 类型 / 格式 | 文件系统标签 |
| --- | --- | --- | --- |
| `/boot` | 2 GiB | EFI System / FAT32 | `X570BOOT` |
| `/` | 剩余约 463.8 GiB | Linux filesystem / ext4 | `x570-root` |

500 GB 显示为约 465.76 GiB 正常。`/home`、`/nix/store`、Docker 和 Steam 共用根分区，不会出现一个分区满了、另一个却空着的情况。根分区不加密。桌面配置启用 zram，不预留磁盘 swap，不配置休眠到硬盘。

**不要套用 Area-51 的 `/efi` 或 XBOOTLDR。** 新盘的 `/boot` 就是独立 EFI 系统分区（ESP），存放 systemd-boot 和内核。安装会写入主板 UEFI 启动项，可能改变默认启动顺序，但不需要写入三星盘的 EFI。

### 在 Windows 管理员 PowerShell 中检查

```powershell
Get-Disk | Format-Table Number,FriendlyName,Size,PartitionStyle,NumberOfPartitions
Get-Partition | Format-Table DiskNumber,PartitionNumber,DriveLetter,Type,Size
manage-bde -status C:
```

1. 备份重要数据和 Windows 恢复介质。若已启用 BitLocker 或设备加密，先把恢复密钥保存在本机以外。状态不明、找不到密钥或 BIWIN 上可能有要恢复的数据，就先停下。零分区不代表没有旧数据。
2. 确保稍后能取得含 `windowsEsp` 设置的 `nixos-x570` 配置。Windows 工作树的未推送改动不会出现在新克隆中；未发布时可按第 10 节准备资料盘。
3. 当前 Windows 使用 UEFI，Secure Boot 关闭。保持不变，不切换 RAID/AHCI。正常重启，不要休眠；插入已制好的 Minimal U 盘。

## 02　Live 环境：只读检查目标盘

开机出现 MSI 标志时连按 **F11**，选 **UEFI: 安装 U 盘**，不要选 Legacy。从这里到第 06 节关机前在同一个 Live **root Bash** 中执行，不在 Windows、WSL 或已安装的系统中执行。一次执行一条，遇错即停。

```bash
sudo -i
export LC_ALL=C
nixos-version
uefi_ok() {
  findmnt -rn -M /sys/firmware/efi/efivars -t efivarfs -O rw >/dev/null
}
uefi_ok && echo UEFI || echo STOP
```

> **看到 `STOP` 就停在本页，不要分区。** 重启按 F11，选带 **UEFI** 前缀的 U 盘，从本页开头重做。仍然 `STOP` 表示还未确认 EFI 变量可用且可写，不要绕过检查。

确认是 26.11 x86_64 安装环境且输出 `UEFI` 后，检查安装介质和网络：

```bash
findmnt -M /iso
ip -br addr
curl -fsS https://cache.nixos.org/nix-cache-info
```

应看到 `/iso` 挂载和缓存信息。没网时接网线或用 `nmtui` 连接 Wi-Fi，联网后再继续。

### 选择的是整盘，不是带 p1 的分区

```bash
lsblk -e7 -o PATH,MODEL,TRAN,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS
lsblk -bd -o PATH,MODEL,SIZE,LOG-SEC,PTTYPE,RO
read -erp 'BIWIN whole NVMe path: ' SSD
```

提示后输入 **BIWIN 所在行**的完整 `/dev/` 整盘路径。出现多块同型号盘就停止。定义型号检查函数：

```bash
biwin() {
  [[ $SSD =~ ^/dev/nvme[0-9]+n[0-9]+$ ]] &&
  [[ $(lsblk -dno MODEL "$SSD" | xargs) == 'BIWIN M350 500GB' ]] &&
  [[ $(lsblk -bdnro SIZE "$SSD") == 500107862016 ]] &&
  [[ $(lsblk -dnro LOG-SEC "$SSD") == 512 ]]
}
biwin && echo MODEL-OK || echo STOP
```

只有看到 `MODEL-OK` 才继续：

```bash
lsblk -o PATH,MODEL,TYPE,SIZE,PTTYPE,RO,FSTYPE,MOUNTPOINTS "$SSD"
wipefs --no-act "$SSD"
biwin && cfdisk --read-only "$SSD"
```

首次安装：`lsblk` 中 BIWIN 只有一行 `disk`，`RO=0`，无子设备、文件系统或挂载；`wipefs` 只有 `dos` 签名。全机不能已有 `X570BOOT` 或 `x570-root` 标签。

在只读界面核对 `Disk` 路径、`Label: dos`（空 MBR）和唯一一行约 `465.8G` 的 **Free space**，选 **Quit** 回车退出。任何不符都停止。若已分过区，按第 09 节恢复，不要重建分区表。

## 03　仅第一次：用 cfdisk 菜单创建 GPT 分区

> **只适用于第 02 节已核实的空 BIWIN。** `--zero` 忽略原表，在内存中从空表开始，**画面空白不代表硬盘没有数据**。必须执行完整检查，不能单独运行其中的 `cfdisk` 命令。出现 `STOP` 不要继续。

```bash
if uefi_ok && biwin &&
   [[ $(lsblk -nro TYPE "$SSD") == disk ]] &&
   [[ $(lsblk -dnro RO "$SSD") == 0 ]] &&
   sig=$(wipefs -ni -O TYPE "$SSD") && [[ $sig == dos ]] &&
   mounts=$(lsblk -nro MOUNTPOINTS "$SSD") && [[ -z $mounts ]]
then
  cfdisk --zero "${SSD:?STOP}"
else
  echo 'STOP: check UEFI and the empty BIWIN disk'
fi
```

### 用方向键操作，先不要选 Write

**↑ / ↓** 选分区或空闲行，**← / →** 选底部菜单，**Enter** 确认。按 **Esc** 返回主界面。写入前发现错误、旧签名或设备占用，选 **Quit** 放弃，不要同意清除签名。

| 步骤 | 屏幕上怎么选 |
| --- | --- |
| 1. 分区表 | 在 **Select label type** 选 **gpt**。核对顶部 `Disk` 是第 02 节的 BIWIN 路径，显示 `Label: gpt`。 |
| 2. 建 `/boot` | 选约 `465.8G` 的 **Free space** → **New**。用 **Backspace** 清空预填大小，只输入 `2G`，回车。 |
| 3. 设 EFI 类型 | 选刚建的 `2G` 行 → **Type** → **EFI System**。不要选 BIOS boot 或 Linux extended boot。 |
| 4. 建 `/` | 选剩余约 `463.8G` 的 **Free space** → **New** → 保留默认值直接回车。确认类型为 **Linux filesystem**，否则用 **Type** 选择。 |

### 写入前逐行核对

| 新分区 | Start（512 字节扇区） | Size | Type |
| --- | --- | --- | --- |
| BIWIN 的 `p1` | 2048 | 2G | EFI System |
| BIWIN 的 `p2` | 4196352 | 463.8G | Linux filesystem |

> **首次真正写盘：** 只有 BIWIN 路径、GPT 和上面两个分区全部吻合，才选 **Write** → 回车 → 输入完整的 `yes` → 回车。写入成功后选 **Quit**。输入 `yes` 后退出不能撤销写入。

回到 Bash，刷新分区表，再用只读界面核对同样两行，选 **Quit** 后继续：

```bash
partprobe "${SSD:?STOP}"
udevadm settle
biwin && cfdisk --read-only "$SSD"
lsblk -o PATH,PKNAME,START,SIZE,PARTTYPENAME,FSTYPE,MOUNTPOINTS "$SSD"
```

设备忙、分区不可见或结果不符时不要格式化。按第 09 节恢复，不再运行 `--zero`。

## 04　仅第一次：格式化新分区，然后挂载

下列 `p1` 和 `p2` **仅适用于第 03 节刚创建并核对的 BIWIN GPT**。不能用于旧机或三星盘。

```bash
ESP="${SSD:?STOP}p1"
ROOTFS="${SSD:?STOP}p2"
lsblk -bo PATH,PKNAME,START,SIZE,PARTTYPE,FSTYPE,MOUNTPOINTS "$SSD"
wipefs --no-act "$ESP" "$ROOTFS"
```

确认父盘相同，`p1` 为 2,147,483,648 字节的 EFI，`p2` 为其余空间。两者均未挂载、无文件系统，`wipefs` 没有列出任何签名。先定义检查：

```bash
newparts() {
  local sig mounts
  uefi_ok && biwin &&
  [[ $ESP == "$SSD"p1 && $ROOTFS == "$SSD"p2 ]] &&
  [[ $(lsblk -nro TYPE "$SSD") == $'disk\npart\npart' ]] &&
  [[ $(lsblk -dnro PTTYPE "$SSD") == gpt ]] &&
  [[ $(lsblk -bdnro SIZE "$ESP") == 2147483648 ]] &&
  [[ $(lsblk -dnro PARTTYPE "$ESP") == c12a7328-* ]] &&
  [[ $(lsblk -dnro PARTTYPE "$ROOTFS") == 0fc63daf-* ]] &&
  [[ $(lsblk -bdnro SIZE "$ROOTFS") -gt 497000000000 ]] &&
  sig=$(wipefs -ni -O TYPE "$ESP" "$ROOTFS") &&
  mounts=$(lsblk -nro MOUNTPOINTS "$SSD") &&
  [[ -z $sig && -z $mounts ]]
}
newparts && echo READY || echo STOP
```

> **以下命令会清除两个目标分区的内容。** 只有看到 `READY` 且手动核对无误才运行一次。FAT 的 `-F 32` 指定 FAT32；不要给 ext4 加 `-F`。`-m 1` 为 ext4 保留 1% 空间。

```bash
newparts && mkfs.fat -F 32 -n X570BOOT "$ESP" &&
  mkfs.ext4 -m 1 -L x570-root "$ROOTFS"
udevadm settle
lsblk -f "$SSD"
```

### 已经格式化过的盘只从这里挂载

必须看到 `p1` 为 `vfat X570BOOT`、`p2` 为 `ext4 x570-root`，并且两个标签在整机上都唯一。`/mnt` 不应已有挂载。先挂根，再挂新 ESP：

```bash
biwin && [[ /dev/disk/by-label/x570-root -ef $ROOTFS ]] &&
  [[ /dev/disk/by-label/X570BOOT -ef $ESP ]] &&
  mount "$ROOTFS" /mnt &&
  mkdir -p /mnt/boot &&
  mount -o umask=0077 "$ESP" /mnt/boot
findmnt -R /mnt -o TARGET,SOURCE,FSTYPE
```

只应有 `/mnt` 和 `/mnt/boot`，都来自 BIWIN。不要挂载 `/mnt/efi`、独立 `/mnt/home` 或 Windows 的任何分区。

## 05　生成本机硬件配置，先装命令行系统

先用安装器实际探测的硬件和 UUID 获得一代可回退的系统。不要在 Live 中运行仓库的 Make 目标。

```bash
nixos-generate-config --root /mnt
cd /mnt/etc/nixos
cat hardware-configuration.nix
lsblk -f "$SSD"
```

逐项对照 `/` 和 `/boot` 的文件系统 UUID：必须是 BIWIN 的 `p2` 和 `p1`，不能有其他硬盘、U 盘或磁盘 swap。检查 initrd 能访问 NVMe，CPU 为 AMD。若挂载错误，先停下修正挂载，不要用编辑 UUID 来掩盖错误。

```bash
cp -n configuration.nix configuration.live-example.nix
nano configuration.nix
```

### 核对生成的 configuration.nix

保留原来的文件头、最外层大括号、硬件导入和安装器给出的 `system.stateVersion`。下面是**目标设置片段**，已有选项就修改原行，不要重复定义或整段覆盖文件。把示例 `alice` 换成 `user3301`，不要写密码。

```nix
boot.loader.timeout = 5;
boot.loader.systemd-boot.enable = true;
boot.loader.systemd-boot.configurationLimit = 5;
boot.loader.systemd-boot.edk2-uefi-shell.enable = true;
boot.loader.efi.canTouchEfiVariables = true;
networking.hostName = "nixos-x570";
networking.networkmanager.enable = true;

users.users.user3301 = {
  isNormalUser = true;
  extraGroups = [ "wheel" "networkmanager" ];
};
environment.systemPackages = with pkgs; [ git gnumake ];
```

`timeout` 控制菜单秒数，`configurationLimit` 控制保留的系统代数。EDK2 UEFI Shell 用来一次性查找三星盘的 Windows 引导。使用默认 `/boot`，不启用 GRUB 或指定 `xbootldrMountPoint`。`Ctrl+O` 保存，回车确认，`Ctrl+X` 退出。

```bash
nix-instantiate --parse configuration.nix >/dev/null && echo SYNTAX-OK
cd /
findmnt -R /mnt -o TARGET,SOURCE,FSTYPE
```

确认显示 `SYNTAX-OK`，两个挂载点仍正确。未通过请修正，不能继续。

## 06　安装并让主板优先打开 systemd-boot

### 从 Live 安装到 /mnt

这一条会下载基础系统、向 BIWIN 的 ESP 写入启动文件，并在主板上登记 Linux Boot Manager。按提示设置 root 密码。失败时停在这里，不重新分区或格式化。

```bash
nixos-install --root /mnt
```

成功后给日常账号**单独设置密码**。输入时没有回显属正常。

```bash
nixos-enter --root /mnt -c 'passwd user3301'
ls -l /mnt/boot/EFI/systemd/systemd-bootx64.efi
ls -l /mnt/boot/loader/entries/
ls -l /mnt/boot/EFI/nixos/
df -h /mnt /mnt/boot
```

应有 EFI 文件、NixOS 启动条目、`edk2-uefi-shell.conf` 和内核。确认无误后执行：

```bash
cd /
sync
umount -R /mnt && poweroff
```

卸载报忙时先退出占用 `/mnt` 的终端，不强制卸载。关机完成再拔出安装 U 盘。

### 一次性设置 MSI 启动顺序

开机按 **Del** 进入固件设置，在 Boot 中将 **Linux Boot Manager（BIWIN）** 放在 Windows Boot Manager 前面。若只列硬盘类别，检查 UEFI Hard Disk Drive BBS Priorities。保留三星的启动项，保存并重启。

这只决定先打开哪个菜单，不决定日常默认系统。**不按 F11**，应看到约 5 秒的 systemd-boot 菜单。此时有 NixOS 和 EDK2 UEFI Shell，还没有 Windows 11。选 NixOS，用 `user3301` 登录文字终端。

```bash
sudo -v
nixos-version
findmnt -M / -S /dev/disk/by-label/x570-root
findmnt -M /boot -S /dev/disk/by-label/X570BOOT
sudo bootctl list --no-pager
nmcli device status
```

两条 `findmnt` 都必须有输出。检查 `bootctl` 列出 EDK2 UEFI Shell。Wi-Fi 可能要重新用 `nmtui` 连接。保留这一代命令行系统和安装 U 盘。

**F11 是备用入口**：可直接选三星的 Windows Boot Manager 或 BIWIN 的 Linux Boot Manager。若开机仍直接进 Windows，先检查主板的启动顺序，不要修改分区。

## 07　仅首次：确定 Windows 在哪一个 EFI 分区

两块 SSD 的 EFI 分区彼此独立。systemd-boot 不能像旧机那样在同一个分区里发现 Windows。通过 EDK2 找到三星盘的启动文件，只需记下设备名，**不复制引导文件，不修改三星分区**。

> **已按旧版安装的电脑不要重新分区。** 如果已有 `nixos-x570`，更新到新版仓库，先保持 `windowsEsp = null;`，在 `~/dotfiles` 执行 `nixos-rebuild boot --flake .#nixos-x570 --sudo` 并重启，即可得到探测菜单。若仅装了旧版命令行系统，在原 `/etc/nixos/configuration.nix` 补上第 05 节的 EDK2 和超时设置，运行 `sudo nixos-rebuild boot` 后重启。

### 1. 从 NixOS 记下三星 EFI 的 PARTUUID

```bash
lsblk -o PATH,MODEL,SIZE,PARTTYPENAME,PARTUUID
```

找 **Samsung SSD 970 EVO Plus 500GB 下约 100 MiB 的 EFI System**。本地记下这一行的 `PARTUUID`（GPT 分区标识），不是 FAT 的 UUID，也不是 BIWIN 的 2 GiB ESP。拔掉 U 盘等移动存储，执行 `sudo reboot`。

### 2. 在 EDK2 UEFI Shell 中核对

在启动菜单用方向键选 **EDK2 UEFI Shell**，回车。若提示自动执行 `startup.nsh`，按 **Esc** 跳过。在 `Shell>` 下输入：

```text
map -c
```

找到设备路径中 `HD(...,GPT,分区标识,...)` 与上一步相符的一项。记下左侧以 **HD** 开头的完整映射名，保留原大小写，不带末尾冒号。不要猜 `FS0`、`FS1`，也不要使用 Windows 磁盘号或 Linux 设备路径。

下面两行的 `HD...` 都是占位符，换成实际名称。先执行第一行，确认确实列出文件，才执行第二行试启动 Windows：

```text
ls HD...:\EFI\Microsoft\Boot\bootmgfw.efi
HD...:\EFI\Microsoft\Boot\bootmgfw.efi
```

### 3. 以实际能启动 Windows 为准

能进入原 Windows 11 才使用这个映射。正常重启，回到 BIWIN 的菜单选 NixOS。第 08 节会把它保存为 Windows 11 菜单项。

若没有匹配、找不到文件或启动失败，不要填猜测值。输入 `exit` 退出 Shell，必要时用 **F11 → Windows Boot Manager** 直接启动。若触发 BitLocker 恢复，先用自己备份的密钥处理；反复触发时保留直启方式，暂停切换首选项。

## 08　加入 Windows 11 菜单并部署桌面

确认已从 SSD 启动，用普通账号 `user3301` 操作。不要在 Live、WSL 或 root 的家目录中克隆。Home Manager 会从 `/home/user3301/dotfiles` 链接配置。

```bash
whoami
echo "$HOME"
git clone https://github.com/user3301/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

已有工作树不要重复克隆。若改动只在远端分支，用 `git switch` 切到该分支；若还未推送，先完成第 10 节。

```bash
git status --short
git ls-files --error-unmatch hosts/nixos-x570/configuration.nix \
  hosts/nixos-x570/hardware-configuration.nix
cat /etc/nixos/hardware-configuration.nix
cat hosts/nixos-x570/hardware-configuration.nix
lsblk -f
findmnt -M / -S /dev/disk/by-label/x570-root
findmnt -M /boot -S /dev/disk/by-label/X570BOOT
nano hosts/nixos-x570/configuration.nix
```

核对基础系统的 UUID 与仓库的标签指向相同的 BIWIN 分区，启动所需模块齐全。不要覆盖旧机的硬件文件。

在编辑器里把 `windowsEsp = null;` 改成 `windowsEsp = "HD...";`。把 `HD...` 换成第 07 节**实际启动 Windows 成功的名称**，保留引号，不加冒号。没有这行说明仓库版本不对。保存此改动，后续更新仍需保留。配置生效后，探测用的 Shell 菜单项会被 Windows 11 替代。

### 先构建，成功后再设为下一次启动

```bash
export NIX_CONFIG='extra-experimental-features = nix-command flakes'
N='.#nixosConfigurations.nixos-x570.config'
nix eval --no-update-lock-file --raw "$N.boot.loader.systemd-boot.extraEntries" \
  --apply 'entries: entries."windows_11.conf"'
nix eval --no-update-lock-file --json "$N.fileSystems" \
  --apply 'fs: builtins.mapAttrs (_: v: v.device) fs'
nix eval --no-update-lock-file --json "$N.boot.loader.timeout"
```

确认有 `title Windows 11`，`options` 中的设备名正确，仅挂载两个 BIWIN 标签，超时为 `5`。若缺少 `windows_11.conf`，检查 `windowsEsp`。检查 Home Manager 链接无冲突后运行：

```bash
nix build --no-link --no-update-lock-file "$N.system.build.toplevel" &&
  nixos-rebuild boot --flake .#nixos-x570 --sudo
```

成功后 `sudo reboot`。`boot` 在重启时切换驱动。不要用 `make switch`、`make upgrade`（WSL），也不要用 `make setup-native-nixos`（双 GTX 1080 旧机）。

## 09　日常启动、桌面检查与恢复

### 不按 F11，先试启动两个系统

应自动看到 **Windows 11** 和 NixOS 各代。Windows 排在最新 NixOS 旁边，排在前面不等于默认启动。先分别启动一次，再设置首选项。

| 按键 | 作用 |
| --- | --- |
| **↑ / ↓**、**Enter** | 选择本次启动项，不改长期选择 |
| **小写 d** | 把高亮项记为首选，保存在 UEFI 变量中。选中的是具体条目，包括具体的 NixOS 系统代 |
| **+ / -** | 修改等待时间，保存值会覆盖配置的 5 秒。若菜单隐藏，开机时按住空格 |

设置后重启一次，不按键，确认倒计时后进入所选系统。不要为默认进 Windows 把主板启动顺序改回三星，这会绕过菜单。

### 第一次图形登录

在 Noctalia Greeter 登录 Niri。**Super+T** 打开终端，**Super+Space** 打开启动器，**Super+E** 打开 Luciole，**Ctrl+Space** 切换中文输入。

```bash
sudo bootctl list --no-pager
nvidia-smi --query-gpu=name,driver_version --format=csv
zramctl
systemctl status home-manager-user3301.service --no-pager
niri validate
```

应列出 Windows 11 和一张 RTX 2070 SUPER。新机使用稳定版 NVIDIA 开放内核模块，与旧机共用应用、开发工具、桌面和输入法。日常重建：

```bash
cd ~/dotfiles
make setup-x570-nixos
```

若更换内核或驱动，按第 08 节用 `boot` 后重启。

### 中途中断：从已完成的位置继续

| 已经做到哪里 | 下一步 |
| --- | --- |
| 未确认写入 | 在 `cfdisk` 选 **Quit** 放弃。若在确认框中，先按 **Esc**。回第 02 节重新识别 |
| 已写 GPT，尚未格式化 | 重做第 02 节，只读核对第 03 节的两个 GPT 分区，直接去第 04 节。不要再用 `--zero` |
| 只格式化了一部分 | 停止。核对 `lsblk -f`、签名和错误原因，不重跑整组 `mkfs` |
| 已格式化，安装中断 | 重做第 02 节只读检查，此时应为 GPT。重设第 04 节的 `ESP`、`ROOTFS`，跳过格式化，只执行挂载段。检查 `/mnt/etc/nixos`，保留已有配置再继续安装 |
| Windows 菜单项失效 | F11 直接选 Windows。回 NixOS 把 `windowsEsp` 改回 `null`，按第 07 节重新探测 |
| 桌面黑屏 | 按 **Ctrl+Alt+F2** 登录文字终端，或重启时按住空格，在 systemd-boot 选择已知能启动的命令行系统代 |

```bash
journalctl -b -u greetd -n 50 --no-pager
journalctl -b -u home-manager-user3301 -n 50 --no-pager
sudo journalctl -b -k | grep -Ei 'nvidia|nouveau|drm' | tail -50
```

> 回退系统代不会回退 Git 工作树。不要运行 `make clean`。若选错盘或误写，立即停止写入，保留现场，从独立备份恢复。

## 10　可选：未推送时如何带走配置

如果远端已经有这份配置，跳过本节。否则可用**另一只资料 U 盘**带走尚未提交的改动。不要改装机 U 盘，不要向 EFI 分区复制仓库，也不要把 Windows 工作树的 `.git` 文件直接复制到 Linux。

### 重启前，在本次改动所在的 Windows 工作树中

```powershell
git status --short
git diff --stat HEAD
git rev-parse HEAD
```

只在差异确实是本次改动、包含两个新的 `hosts/nixos-x570/` 文件、没有本地凭据时继续。`git diff HEAD` 不含未跟踪文件；若新模块仍显示 `??`，先审阅并单独 `git add`。记下 `git rev-parse HEAD` 的提交号。若改动已经提交，使用含该提交的分支，不要导出空补丁。

把下面的 `X:` 换成**另行确认的资料 U 盘盘符**。不要覆盖已有文件。检查补丁非空，再安全弹出资料盘。

```powershell
git diff --binary --output=X:\x570.patch HEAD
Get-Item X:\x570.patch
```

### 第 08 节克隆后，在已安装的 NixOS 中

接入资料盘。按实际型号、大小和文件系统认准资料盘的**分区**，只读挂载。不要选择内置盘。

```bash
cd ~/dotfiles
lsblk -o PATH,MODEL,TRAN,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINTS
read -erp 'Data USB partition: ' USBPART
sudo mkdir -p /run/x570-media
sudo mount -o ro,nodev,nosuid,noexec "${USBPART:?STOP}" /run/x570-media
git status --short
read -rp 'Recorded Git base commit: ' BASE
git switch -c x570-local "${BASE:?STOP}"
```

工作树必须干净，且切换到记录的提交成功。找不到提交时先从可信来源取得正确版本，不要强制应用。

```bash
git apply --stat /run/x570-media/x570.patch
git apply --check --index /run/x570-media/x570.patch &&
  git apply --index /run/x570-media/x570.patch
git diff --cached --stat
sudo umount /run/x570-media
```

核对文件列表后回到第 08 节，填写实际 `windowsEsp`。`--index` 让本地 Git flake 可以看到新文件，不会自动提交或推送。

参考：[MSI X570 固件手册](https://download-2.msi.com/archive/mnu_exe/mb/AMDX570BIOS.pdf) · [NixOS 安装](https://nixos.org/manual/nixos/stable/#sec-installation-manual) · [跨盘 Windows 引导](https://wiki.nixos.org/wiki/Dual_Booting_NixOS_and_Windows#EFI_with_multiple_disks) · [systemd-boot 按键](https://www.freedesktop.org/software/systemd/man/262/systemd-boot.html#Key%20bindings)
