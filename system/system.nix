{ lib, pkgs, ... }:

let
  # Quad9 "Recommended" resolvers (quad9.net/service/service-addresses-and-features);
  # one list feeds both systemd-resolved and NetworkManager's global DNS
  quad9Name = "dns.quad9.net";
  # IPv4 only: this network has no global IPv6 (router advertises a route but
  # no address), so the IPv6 servers 2620:fe::fe / 2620:fe::9 time out and
  # stall lookups for 10-20 s whenever resolved switches to them
  quad9Addresses = [ "9.9.9.9" "149.112.112.112" ];

  # DNS-over-TLS switch. Back on since 2026-12-11, after the ISP's flow loss
  # (~25% of flows dropped per source port) stopped. If lookups stall in
  # ~5 s steps again, set false: each failed TLS connection costs ~5 s.
  useDnsOverTls = true;

  # resolved.conf syntax: ADDRESS#TLS-NAME (the #name is only used with TLS)
  quad9ForResolved = map (address: "${address}#${quad9Name}") quad9Addresses;

  # NetworkManager.conf URI syntax: dns+tls://ADDRESS#TLS-NAME
  quad9ForNetworkManager = map (address: "dns+tls://${address}#${quad9Name}") quad9Addresses;
in
{
  # ══ Nix (was nix.nix) ═══════════════════════════════════════════════════════

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # No legacy channels: <nixpkgs> (nix-shell -p, import <nixpkgs>) and the
  # `nixpkgs` registry entry then resolve to this flake's locked nixpkgs,
  # which nixosSystem already wires up via nixpkgs.flake.source.
  nix.channel.enable = false;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d"; # Auto-delete generations older than 7 days
  };

  nix.optimise.automatic = true;   # weekly dedup of /nix/store

  nixpkgs.config.allowUnfree = true;

  # Copy config to /run/current-system/configuration.nix (useful as a backup)
  # system.copySystemConfiguration = true;

  # ══ Locale (was locale.nix) ═════════════════════════════════════════════════

  time.timeZone = "Asia/Manila";

  # System locale — ensures proper UTF-8 encoding across all programs
  i18n.defaultLocale = "en_US.UTF-8";

  # Configure keymap in X11 (uncomment to override)
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # TTY / virtual console settings
  # Note: TTY fonts must be PSF (bitmap) format — TTF fonts like Nerd Fonts
  # cannot be used here. Terminus is the best-looking monospaced PSF option.
  #console = {
    #earlySetup = true;    # Apply font from the very first boot message
    #font = "ter-v24n";    # Terminus 32px — clean and sharp on modern displays
    #keyMap = "us";
    #packages = [ pkgs.terminus_font ];
  #};

  # ══ Filesystems (was filesystems.nix) ═══════════════════════════════════════

  fileSystems."/mnt/LinuxPart" = {
    device = "/dev/disk/by-uuid/015337c8-827b-452d-aa39-74d2745d95c5";
    fsType = "ext4";
    options = [ "nofail" "noauto" "x-systemd.automount" ];
  };

  fileSystems."/mnt/WindowsPart" = {
    device = "/dev/disk/by-uuid/921072191072048F";
    fsType = "ntfs-3g";
    options = [ "rw" "uid=1000" "gid=100" "dmask=0022" "fmask=0022" "nofail" "noauto" "x-systemd.automount" ];
  };

  # ══ Memory (was memory.nix) ═════════════════════════════════════════════════

  # ── Swap & Memory Management (Gaming Optimized) ────────────────────────────

  # 1. High-Priority In-Memory Compressed Swap
  zramSwap = {
    enable = true;
    priority = 100;
    memoryPercent = 50;  # How much of physical memory to be allowed
    algorithm = "lz4"; 
  };

  # 2. Low-Priority Physical Swapfile on NVMe Root (/)
  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;      # 8 GB allocated on the NVMe
      priority = 10;    # Only used if zRAM is completely exhausted
    }
  ];

  # 3. Kernel Tuning for zRAM and Gaming Responsiveness
  boot.kernel.sysctl = {
    "vm.swappiness" = 100;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 10;
    "vm.page-cluster" = 0;
  };

  # Stop the MGLRU from thrashing the game's working set under pressure
  systemd.tmpfiles.rules = [ "w /sys/kernel/mm/lru_gen/min_ttl_ms - - - - 1000" ];

  # ══ Security (was security.nix) ═════════════════════════════════════════════

  # Only members of wheel can even execute sudo
  security.sudo.execWheelOnly = true;

  # Hide kernel pointers and kernel logs from non-root users
  boot.kernel.sysctl = {
    "kernel.kptr_restrict"  = 2;
    "kernel.dmesg_restrict" = 1;
  };

  # Firmware updates (run `fwupdmgr refresh && fwupdmgr get-updates`)
  services.fwupd.enable = true;

  # ══ Hardware (was hardware.nix) ═════════════════════════════════════════════

  hardware.enableAllFirmware = true;
  services.thermald.enable = true;   # Intel thermal management

  # Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false;
  };

  # For HE Keyboard to be recognized in Chromium Browsers
  services.udev.extraRules = ''
    KERNEL=="hidraw*", SUBSYSTEM=="hidraw", ATTRS{idVendor}=="1ca6", TAG+="uaccess"
  '';

  # Enable touchpad support (enabled by default in most desktopManagers)
  # services.libinput.enable = true;

  # ══ Audio (was audio.nix) ═══════════════════════════════════════════════════

  security.rtkit.enable = true; # Allows PipeWire to acquire real-time priority

  services.pipewire = {
    enable = true;
    alsa.enable        = true;
    alsa.support32Bit  = true; # Required for 32-bit Steam games
    pulse.enable       = true; # PulseAudio compatibility layer

    # Drop-ins rendered to /etc/pipewire/<file>.conf.d/<name>.conf
    extraConfig = {
      pipewire."10-clock" = {
        "context.properties" = {
          # The ALC256 DAC (codec node 0x02) runs at 44100 and 48000 only.
          # Allowing both lets the graph follow 44.1 kHz music bit-exact
          # instead of resampling it to 48 kHz; mixed rates still resample.
          "default.clock.allowed-rates" = [ 44100 48000 ];
          # 256 frames = 5.3 ms at 48 kHz (default 1024 = 21.3 ms). Measured
          # BUSY was ~18 us per cycle with 0 xruns, so there is headroom.
          "default.clock.quantum" = 256;
        };
      };
      pipewire-pulse."10-latency" = {
        # Pulse apps (games, browsers) request 960/48000 (20 ms) by default;
        # match the graph quantum. 256 is also PipeWire's pulse.min.quantum.
        "pulse.properties"."pulse.default.req" = "256/48000";
        "stream.properties"."resample.quality" = 10;
      };
      # Native PipeWire clients resample in their own stream, so the quality
      # setting is needed here too (default 4). Flatpak apps read their
      # runtime's client.conf instead and are not affected by this file.
      client."10-resample"."stream.properties"."resample.quality" = 10;
    };
  };

  # ══ Networking (was networking.nix) ═════════════════════════════════════════

  networking.hostName = "MirkoInNIXOS";

  networking.networkmanager = {
    enable = true;
    wifi.powersave = false;
    wifi.macAddress = "random";
    dns = "systemd-resolved";  # hand DHCP/VPN DNS to resolved instead of writing resolv.conf
    # Global DNS overrides every connection's DHCP/VPN DNS (NetworkManager.conf
    # [global-dns-domain-*]; "*" = default domain, list separator ","), so the
    # router's plain DNS is never handed to resolved
    settings."global-dns-domain-*".servers = lib.concatStringsSep ","
      (if useDnsOverTls then quad9ForNetworkManager else quad9Addresses);
  };

  # System-wide DNS via Quad9 "Recommended" (malware blocking + DNSSEC validated
  # server-side); DNS-over-TLS only when useDnsOverTls is set. "#dns.quad9.net" = name checked against the TLS cert.
  # Opportunistic: falls back to plain DNS where port 853 is blocked (captive portals).
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = quad9ForResolved;
      DNSOverTLS = if useDnsOverTls then "opportunistic" else false;
      # Global servers take part in "~." routing; NetworkManager also gives the
      # default-route link "~.", so the router's DNS is kept out via the global
      # DNS setting above. More specific domains (Tailscale MagicDNS) still win.
      Domains = [ "~." ];
      # Avahi owns .local (mDNS); keep resolved off port 5353 to avoid a clash
      MulticastDNS = false;
      # LLMNR: legacy Windows name protocol, spoofable on untrusted LANs
      LLMNR = false;
    };
  };

  # Tailscale — installed but not started on boot (start it manually)
  services.tailscale = { 
    enable = true;
    extraSetFlags = [ "--operator=mirkolouis" ];  # lets you run `tailscale up` without sudo
  };

  systemd.services.tailscaled.wantedBy = lib.mkForce [];

  # Enable the OpenSSH daemon
  # services.openssh.enable = true;

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # ══ Firewall (was firewall.nix) ═════════════════════════════════════════════

  # Ports for Samba, Avahi, Steam and LocalSend are opened by their own
  # modules (openFirewall = true). Only list extra ports here.
  networking.firewall = {
    enable = true;
    rejectPackets = false;
    allowedTCPPorts = [ 8000 3000 3050 3051 25565 ];
    allowedUDPPorts = [];
    trustedInterfaces = [ "tailscale0" ];
  };

  # ══ Users (was users.nix) ═══════════════════════════════════════════════════

  users.users.mirkolouis = {
    isNormalUser = true;
    description  = "mirkolouis";
    extraGroups  = [ "networkmanager" "wheel" "libvirtd" "kvm" "wireshark" ];
    shell = pkgs.fish;
  };

  # ══ Services (was services.nix) ═════════════════════════════════════════════

  services.clamav.updater.enable = true;

  services.gvfs.enable = true;     # Trash, MTP, network mounts in Nautilus
  services.udisks2.enable = true;  # Removable drive mounting

  services.flatpak.enable = true;

  # ── iOS USB Tethering ──────────────────────────────────────────────────────
  services.usbmuxd = {
    enable = true;
    package = pkgs.usbmuxd2;
  };

  systemd.services.usbmuxd.serviceConfig = {
    TimeoutStopSec = "5s";
  };

  # Enable CUPS to print documents
  # services.printing.enable = true;
}
