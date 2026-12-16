{
  disko.devices = {
    disk = {
      main = {
        type    = "disk";
        device  = "/dev/nvme0n1";
        content = {
          type       = "gpt";
          partitions = {
            ESP = {
              name    = "ESP";
              label   = "Boot";
              size    = "1024M";
              type    = "EF00";
              content = {
                type         = "filesystem";
                format       = "vfat";
                mountpoint   = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            NixOS = {
              name    = "nixos";
              label   = "nixos";
              size    = "100G";
              content = {
                type       = "btrfs";
                extraArgs  = [ "-L" "nixos" "-f" ];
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
                  # Swapfile retired: btrfs swapfiles only work on single-device
                  # filesystems, and / now also spans nvme0n1p4. Swap is on p5 below.
                  "/swap" = {
                    mountpoint = "/swap";
                  };
                };
              };
            };
            # Windows 11 dual boot
            Windows = {
              name    = "Windows";
              label   = "Windows";
              size    = "100%";
              type    = "0700"; # NTFS partition type code
              content = {
                type         = "filesystem";
                format       = "ntfs";
                mountOptions = [ "defaults" ];
              };
            };
          };
        };
      };
    };
  };
  # NOTE: the live disk no longer matches the layout above (applied by hand, not by disko):
  #   p3 ext4 "data" 150G, p4 ~209G added to the btrfs root, p5 16G swap.
  # Do NOT run disko against this disk - it would reformat it.
  swapDevices = [ { device = "/dev/disk/by-partlabel/swap"; } ]; # GPT name of p5

  fileSystems."/persist".neededForBoot = true;
  fileSystems."/var/log".neededForBoot = true;
}
