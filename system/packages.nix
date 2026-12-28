{ lib, pkgs, ... }:

let
  # Archive types PeaZip opens by default. These are the canonical
  # shared-mime-info names; PeaZip's own .desktop file lists only aliases for
  # some (x-rar, x-cd-image), so rar and iso would otherwise go to another app.
  archiveMimeTypes = map (type: "application/${type}") [
    "zip" "vnd.rar" "x-7z-compressed" "x-arj" "x-lha" "x-stuffit" "x-xar"
    "x-tar" "x-compressed-tar" "x-bzip2-compressed-tar" "x-xz-compressed-tar"
    "x-zstd-compressed-tar" "x-lzma-compressed-tar" "x-lzip-compressed-tar"
    "x-lz4-compressed-tar" "x-lrzip-compressed-tar" "x-tzo" "x-tarz"
    "gzip" "x-bzip2" "x-xz" "zstd" "x-lzma" "x-lzip" "x-lz4" "x-lzop"
    "x-lrzip" "x-compress" "x-cpio" "x-archive"
    "vnd.debian.binary-package" "x-rpm" "x-source-rpm"
    "vnd.ms-cab-compressed" "vnd.efi.iso"
  ];

  # Video and audio, plus the media types filed under application/.
  # The globs are expanded from shared-mime-info when the system is built.
  mediaMimeTypes = [ "video/*" "audio/*" ] ++ map (type: "application/${type}") [
    "ogg" "mxf" "ram" "sdp" "xspf+xml" "x-matroska" "x-shorten"
    "vnd.apple.mpegurl" "vnd.ms-asf" "vnd.ms-wpl" "vnd.rn-realmedia"
    "x-quicktime-media-link"
  ];

  # Images nomacs can decode. Not image/*: that also covers project and
  # document files (xcf, psd, djvu, dwg, eps) that belong to other apps.
  imageMimeTypes = map (type: "image/${type}") [
    # Common formats
    "jpeg" "png" "apng" "gif" "webp" "avif" "heif" "jxl" "bmp" "tiff"
    "svg+xml" "svg+xml-compressed" "qoi" "jp2" "vnd.microsoft.icon"
    "vnd.ms-dds" "vnd.wap.wbmp" "x-tga" "x-icns" "x-portable-bitmap"
    "x-portable-graymap" "x-portable-pixmap" "x-xbitmap" "x-xpixmap"
    # Camera RAW
    "x-adobe-dng" "x-canon-cr2" "x-canon-cr3" "x-canon-crw" "x-fuji-raf"
    "x-hasselblad-3fr" "x-leaf-mos" "x-minolta-mrw" "x-nikon-nef"
    "x-nikon-nrw" "x-olympus-orf" "x-panasonic-rw" "x-panasonic-rw2"
    "x-pentax-pef" "x-phaseone-iiq" "x-samsung-srw" "x-sigma-x3f"
    "x-sony-arw"
  ];

  # One default app (.desktop id) for a list of MIME types
  openWith = desktopFile: mimeTypes: lib.genAttrs mimeTypes (_: desktopFile);
in
{
  # ── System Packages ────────────────────────────────────────────────────────
  environment.systemPackages = with pkgs; [
    # Core utilities
    wget	# for downloading from internet
    git		# for github
    killall	# kill but everyone
    nomacs	# Photo Viewer
    fastfetch	# ofcourse
    kitty	# Terminal
    clamav	# Open Source Antivirus
    nautilus	# File Manager
    ffmpeg	# Dependency for Nautilus
    ffmpegthumbnailer # Dependency for Nautilus
    totem 	# Dependency for Nautilus
    gst_all_1.gstreamer # Dependency for Nautilus
    gnome-text-editor  # Text Editor
    gnome-disk-utility # Disks GUI
    evince	# PDF Viewer
    bazaar	# Flatpak Store
    wineWow64Packages.waylandFull	#wine
    cliamp	# Terminal Music Player
    krita	# Photo Editor
    scribus	# Indesign Native Alternative
    unrar	# for .rar support
    p7zip	# archive library
    arj		# archive library?
    zstd	# archive library?
    lzop	# archive library
    lrzip	# archive library
    libnotify	# send notification via notify-send
    handbrake	# all-around media transcoder
    librewolf	# firefox fork
    brave	# the one and only brave browser
    libimobiledevice	# for usb tethering
    proton-vpn 	# free VPN
    mission-center	# system monitor
    gpu-screen-recorder-gtk	# needed for gpu-screen-recorder
    # archive app with gui (default, see xdg.mime below); the stock package's
    # 7zz has the unfree RAR code removed and can't extract most .rar files
    (peazip.override { _7zz = _7zz-rar; })

    # Heker
    nmap	# network mapping

    # Hyprland
    dunst	# notification daemon
    ashell	# status bar
    jq		# ashell dependency
    pavucontrol	# pulseaudio volume control gui
    pwvucontrol	# piprewire volume control gui
    overskride	# bluetooth manager
    networkmanagerapplet # gui for nmcli
    walker	# application launcher
    elephant	# walker's backend
    rofi	# frontend wallpaper switcher
    awww	# backend wallpaper switcher
    imagemagick # required for caching wallpapers
    hypridle	# hyprland idle?
    brightnessctl # cli for brightness
    hyprshot	# hyprland screenshotter
    grim	# for all screens screenshot support
    hyprpolkitagent	# for apps to request sudo acess
    wallust	# another color picker
    cliphist		# for clipboard menu
    wl-clipboard	# for clipboard menu
    wlogout	# logout/shutdown/reboot menu

    # Gaming
    heroic      # Open-source Epic / GOG launcher
    lutris      # Universal game manager
    protonup-qt # Proton Downloader and Installer
    protonplus	# Proton Downloader and Installer 2
    mangohud    # In-game performance overlay
    protontricks	# a gui for winetricks
    winetricks	# provides a cli to tweak wine prefixes

    # KDE applications
    kdePackages.dolphin
    kdePackages.kate
    kdePackages.okular
    kdePackages.kfind
    kdePackages.filelight
    kdePackages.kamoso
    kdePackages.kolourpaint
  ];

  # ── Programs (packages that need a NixOS module) ───────────────────────────
  programs.firefox.enable   = true;
  programs.fish.enable      = true;
  programs.gamemode.enable  = true; # Boosts CPU/GPU performance on demand for games
  programs.gpu-screen-recorder = {
    enable = true;
  };

  programs.steam = {
    enable                       = true;
    remotePlay.openFirewall      = true;
    dedicatedServer.openFirewall = false;
    gamescopeSession.enable      = true; # Wayland-native compositor for gaming
  };

  programs.appimage = {
    enable = true;
    binfmt = true; # Run AppImages directly without manual mounting
  };

  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  programs.wireshark = {
    enable  = true;
    package = pkgs.wireshark;   # GUI version (default is CLI-only)
  };

  # ── Default apps: PeaZip (archives), VLC (video/audio), nomacs (images) ────
  # Written to /etc/xdg/mimeapps.list. A choice made in a file manager's
  # "Open With" (~/.config/mimeapps.list) still wins over this.
  # VLC is the Flatpak (installed through Bazaar), not a package above.
  xdg.mime.defaultApplications =
    openWith "peazip.desktop" archiveMimeTypes
    // openWith "org.videolan.VLC.desktop" mediaMimeTypes
    // openWith "org.nomacs.ImageLounge.desktop" imageMimeTypes;

  # Mission Center: per-process network stats and sensors
  # (replaces its "additional setup" script, which can't run on NixOS)
  security.wrappers.nethogs = {
    owner = "root";
    group = "root";
    capabilities = "cap_net_admin,cap_net_raw,cap_dac_read_search,cap_sys_ptrace+pe";
    source = "${pkgs.nethogs}/bin/nethogs";
  };

  # Programs that need SUID wrappers or run in user sessions
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };
}
