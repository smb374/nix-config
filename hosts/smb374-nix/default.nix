{ pkgs, inputs, ... }:
{
  imports = [ ./hardware.nix ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    trusted-users = [ "poyehchen" ];
    # Binary cache for nix-cachyos-kernel. Must be active before the kernel switch.
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };
  # nh: nixos-rebuild front end (diff + build tree). NH_FLAKE lets `nh os switch` run without a path.
  # clean replaces nix.gc: weekly, keeps the last 3 generations and anything from the last 7 days.
  programs.nh = {
    enable = true;
    flake = "/home/poyehchen/nix-config";
    clean = {
      enable = true;
      extraArgs = "--keep 3 --keep-since 7d";
    };
  };
  nixpkgs.config.allowUnfree = true;

  boot.loader.limine = {
    enable = true;
    efiSupport = true;
    # Windows lives on its own ESP (nvme1n1p1); match it by GPT partition GUID.
    extraEntries = ''
      /Windows Boot Manager
      comment: Windows Boot Manager
      comment: order-priority=20
      protocol: efi
      path: guid(1207444c-8417-46bb-be2e-bac19c74631f):/EFI/Microsoft/Boot/bootmgfw.efi
    '';
  };
  boot.loader.efi.canTouchEfiVariables = true;
  nixpkgs.overlays = [ inputs.nix-cachyos-kernel.overlays.pinned ];
  boot.kernelPackages = pkgs.cachyosKernels.linuxPackages-cachyos-latest-lto-zen4;
  # Wi-Fi regulatory domain: Taiwan. The global default (00) marks all 5 GHz channels no-IR,
  # which blocks AP mode there.
  boot.extraModprobeConfig = ''
    options cfg80211 ieee80211_regdom=TW
  '';

  networking.hostName = "smb374-nix";
  networking.networkmanager.enable = true;
  # wlp7s0 is dedicated to the access point; keep NetworkManager off it.
  networking.networkmanager.unmanaged = [ "interface-name:wlp7s0" ];

  # Wi-Fi 6 access point: 5 GHz channel 149 at 80 MHz (149-161, center 155), WPA2.
  services.hostapd = {
    enable = true;
    radios.wlp7s0 = {
      band = "5g";
      channel = 149;
      countryCode = "TW";
      # Capabilities copied from `iw phy0 info`: HT 0x9ff, VHT 0x339071f6.
      wifi4.capabilities = [
        "HT40+"
        "LDPC"
        "GF"
        "SHORT-GI-20"
        "SHORT-GI-40"
        "TX-STBC"
        "RX-STBC1"
        "MAX-AMSDU-7935"
      ];
      wifi5 = {
        operatingChannelWidth = "80";
        capabilities = [
          "MAX-MPDU-11454"
          "VHT160"
          "RXLDPC"
          "SHORT-GI-80"
          "SHORT-GI-160"
          "TX-STBC-2BY1"
          "RX-STBC-1"
          "SU-BEAMFORMEE"
          "MU-BEAMFORMEE"
          "BF-ANTENNA-4"
          "MAX-A-MPDU-LEN-EXP7"
          "RX-ANTENNA-PATTERN"
          "TX-ANTENNA-PATTERN"
        ];
      };
      wifi6 = {
        enable = true;
        operatingChannelWidth = "80";
      };
      # The module sets the widths but not the 80 MHz center channel.
      settings = {
        vht_oper_centr_freq_seg0_idx = 155;
        he_oper_centr_freq_seg0_idx = 155;
      };
      networks.wlp7s0 = {
        ssid = "smb374-nix_AP";
        authentication = {
          mode = "wpa2-sha1";
          # PSK from wpa_passphrase; readable by anyone in the Nix store.
          wpaPskFile = pkgs.writeText "hostapd-wpa-psk" ''
            00:00:00:00:00:00 28d5aabe628b512367bcbc29bf3eceaf9304074a0bce7b7939568adebc774be0
          '';
        };
      };
    };
  };

  # AP side: static gateway address plus DHCP server via systemd-networkd.
  # NetworkManager keeps every other interface.
  # networkd enables systemd-resolved by default; keep it off so AdGuard Home stays
  # the only resolver and NetworkManager can keep dns = "none".
  services.resolved.enable = false;
  systemd.network = {
    enable = true;
    wait-online.enable = false;
    networks."40-wlp7s0" = {
      matchConfig.Name = "wlp7s0";
      address = [ "192.168.12.1/24" ];
      networkConfig = {
        DHCPServer = true;
        # Keep the address while hostapd is down so AdGuard Home can bind it.
        ConfigureWithoutCarrier = true;
        IgnoreCarrierLoss = true;
      };
      dhcpServerConfig = {
        PoolOffset = 100;
        PoolSize = 100;
        EmitDNS = true;
        DNS = [ "192.168.12.1" ];
      };
      linkConfig.RequiredForOnline = "no";
    };
  };
  networking.firewall.interfaces.wlp7s0 = {
    allowedUDPPorts = [
      53 # DNS
      67 # DHCP
    ];
    allowedTCPPorts = [ 53 ];
  };
  networking.nat = {
    enable = true;
    internalInterfaces = [ "wlp7s0" ];
  };

  time.timeZone = "Asia/Taipei";
  i18n.defaultLocale = "en_US.UTF-8";

  zramSwap.enable = true;
  swapDevices = [
    {
      device = "/var/lib/swapfile";
      size = 16 * 1024;
    }
  ];

  # NVMe root (ext4): skip access-time writes. TRIM runs weekly via services.fstrim
  # (enabled by default) instead of the `discard` mount option.
  fileSystems."/".options = [ "noatime" ];

  # MY_MEDIA btrfs disk (old Arch install): one subvolume per media type.
  fileSystems = {
    "/media/music" = {
      device = "/dev/disk/by-label/MY_MEDIA";
      fsType = "btrfs";
      options = [
        "subvol=@music"
        "noatime"
        "nofail"
      ];
    };
    "/media/videos" = {
      device = "/dev/disk/by-label/MY_MEDIA";
      fsType = "btrfs";
      options = [
        "subvol=@videos"
        "noatime"
        "nofail"
      ];
    };
    "/home/poyehchen/Videos" = {
      device = "/media/videos";
      fsType = "none";
      options = [
        "bind"
        "nofail"
      ];
      depends = [ "/media/videos" ];
    };
  };
  # Subvolume roots owned by the user so rsync needs no root.
  systemd.tmpfiles.rules = [
    "d /media/music 0755 poyehchen users -"
    "d /media/videos 0755 poyehchen users -"
  ];

  # SMB shares for the LAN and the hotspot. Set the password once with
  # `sudo smbpasswd -a poyehchen`; it lives in /var/lib/samba.
  services.samba = {
    enable = true;
    nmbd.enable = false;
    winbindd.enable = false;
    settings = {
      global = {
        "hosts allow" = "127.0.0.1 192.168.1.0/24 192.168.12.0/24";
        "hosts deny" = "ALL";
        "create mask" = "0644";
      };
      music = {
        path = "/media/music";
        "valid users" = "poyehchen";
        "read only" = false;
      };
      videos = {
        path = "/media/videos";
        "valid users" = "poyehchen";
        "read only" = false;
      };
    };
  };
  # The mounts are nofail: without the disk, Samba would write to the NVMe root.
  systemd.services.samba-smbd.unitConfig.RequiresMountsFor = [
    "/media/music"
    "/media/videos"
  ];
  # Not openFirewall: enp8s0 has public IPv6 addresses, so accept only the local IPv4 subnets.
  networking.firewall.extraInputRules = ''
    ip saddr { 192.168.1.0/24, 192.168.12.0/24 } tcp dport 445 accept
  '';

  networking.nftables.enable = true;
  systemd.services.NetworkManager-wait-online.enable = false;

  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "poyehchen" ];
    };
  };

  system.stateVersion = "26.11";
}
