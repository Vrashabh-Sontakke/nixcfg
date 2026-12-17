# Layout of /dev/nvme0n1 (476.9G) as it exists on disk:
#
#   p1  Boot    1G      vfat   /boot
#   p2  nixos   100G    btrfs  "nixos": root filesystem, device 1
#   p3  data    150G    ext4   "data": automounted by GNOME, not in fstab
#   p4  nixos2  ~210G   btrfs  "nixos": root filesystem, device 2 (same fs as p2)
#   p5  swap    16G     swap
#
# The root btrfs spans p2 + p4: it was created on p2 and p4 was added later with
# `btrfs device add` (2026-12-17), after shrinking the data partition from the end.
#
# WARNING: running disko against this disk REFORMATS it. This file is the source
# of truth for fstab/swap on the running system and a recipe for a reinstall only.
{
  disko.devices = {
    disk = {
      main = {
        type    = "disk";
        device  = "/dev/nvme0n1";
        content = {
          type       = "gpt";
          # disko creates all partitions first (in priority order), then formats
          # them in the same order, so p4 exists by the time p2's mkfs.btrfs runs.
          partitions = {
            ESP = {
              priority = 1;
              name     = "ESP";
              label    = "Boot";
              size     = "1024M";
              type     = "EF00";
              content = {
                type         = "filesystem";
                format       = "vfat";
                mountpoint   = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            NixOS = {
              priority = 2;
              name     = "nixos";
              label    = "nixos";
              size     = "100G";
              content = {
                type = "btrfs";
                # The second device (p4) joins the same filesystem. On a fresh mkfs,
                # btrfs defaults to single data + raid1 metadata across both devices
                # (the live fs has DUP metadata on p2, since p4 was added afterwards).
                extraArgs = [ "-L" "nixos" "-f" "/dev/disk/by-partlabel/nixos2" ];
                subvolumes = {
                  "/root" = {
                    mountpoint   = "/";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "/home" = {
                    mountpoint   = "/home";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "/home/vrash" = { };
                  "/nix"  = {
                    mountpoint   = "/nix";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "/persist" = {
                    mountpoint = "/persist";
                    mountOptions = [ "compress=zstd" "noatime"];
                  };
                  "/log" = {
                    mountpoint = "/var/log";
                    mountOptions = [ "compress=zstd" "noatime"];
                  };
                  # Formerly held a 16G swapfile; swap now lives on p5. Kept (empty)
                  # so the running system's mounts don't change.
                  "/swap" = {
                    mountpoint = "/swap";
                  };
                };
              };
            };
            data = {
              priority = 3;
              name     = "data";
              # NOTE: the GPT name on disk is still "Windows" (left over from the old
              # dual-boot layout). Rename with: sudo sgdisk -c 3:data /dev/nvme0n1
              label    = "data";
              size     = "150G";
              content = {
                type      = "filesystem";
                format    = "ext4";
                extraArgs = [ "-L" "data" ];
                # no mountpoint: mounted on demand by GNOME/udisks
              };
            };
            NixOS2 = {
              priority = 4;
              name     = "nixos2";
              label    = "nixos2";
              end      = "-16G"; # everything up to the last 16G
              content  = null;   # second device of the root btrfs, see NixOS.extraArgs
            };
            swap = {
              priority = 5;
              name     = "swap";
              label    = "swap";
              size     = "100%";
              content = {
                type      = "swap";
                extraArgs = [ "-L" "swap" ];
              };
            };
          };
        };
      };
    };
  };

  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log".neededForBoot = true;
}
