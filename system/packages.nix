{ pkgs, ... }:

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
    peazip	# archive app with gui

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
    rofi-calc	# on-demand calculator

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
