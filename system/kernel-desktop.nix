{ lib, pkgs, ... }:

let
  # Paths are relative to this file, so the assets live one folder up (/etc/nixos)
  custom-astronaut = pkgs.sddm-astronaut.override {
    embeddedTheme = "japanese_aesthetic";
    themeConfig = {
      Font         = "MatrixType";
      FormPosition = "right";
      Background   = "${../login-video.mp4}";
      HourFormat   = "h:mm";
      DateFormat   = "dddd";

      HeaderTextColor                  = "#ffffff";
      DateTextColor                    = "#ffffff";
      TimeTextColor                    = "#ffffff";
      LoginFieldTextColor              = "#ffffff";
      PasswordFieldTextColor           = "#ffffff";
      UserIconColor                    = "#ffffff";
      PasswordIconColor                = "#ffffff";
      PlaceholderTextColor             = "#cccccc";
      WarningColor                     = "#ffffff";
      SystemButtonsIconsColor          = "#ffffff";
      SessionButtonTextColor           = "#ffffff";
      VirtualKeyboardButtonTextColor   = "#ffffff";
    };
  };
in

{
  # ══ Boot & kernel (was boot.nix) ════════════════════════════════════════════

  # systemd-boot must stay OFF — lanzaboote (Secure Boot) replaces it below.
  #boot.loader.systemd-boot.enable = false;
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    configurationLimit = 10;
  };

  # CachyOS kernel (from Chaotic-Nyx)
  boot.kernelPackages = pkgs.linuxPackages_cachyos;
  
  #boot.kernelPackages = pkgs.linuxPackages_cachyos.cachyOverride {
  #  cachyVars = pkgs.linuxPackages_cachyos-lts.kernel.cachyConfig.cachyVars // {
  #    "_processor_opt" = "GENERIC_V4";
  #  };
  #};

  boot.kernelParams = [ "split_lock_detect=off" "zswap.enabled=0" ];

  boot.supportedFilesystems = [ "ntfs" ];

  # ══ CPU scheduler (was in services.nix) ═════════════════════════════════════

  # sched-ext CPU schedulers (CachyOS) — currently off
  services.scx.enable = false;

  # ══ Graphics (was graphics.nix) ═════════════════════════════════════════════

  # NVIDIA Prime (Intel iGPU + NVIDIA dGPU hybrid graphics)
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    # VA-API driver for the Intel iGPU (Tiger Lake = iHD). Without it,
    # VA-API encoders on the iGPU (gpu-screen-recorder, browsers, OBS)
    # find no hardware encoder and fall back to software encoding.
    # Use Intel Quick Sync (QSV) as the recorder encoder: the i5-11260H's
    # Xe iGPU has a Quick Sync media engine (H.264/HEVC/VP9 encode), used
    # by gpu-screen-recorder through this VA-API driver. For gaming
    # sessions, launch with `nvidia-offload gpu-screen-recorder-gtk` (NVENC).
    extraPackages = with pkgs; [ intel-media-driver ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = true; # Open source kernel module
    nvidiaSettings = true;
    package = pkgs.nvidia_cachyos;
    prime = {
      sync.enable = false;
      offload.enable = true;
      offload.enableOffloadCmd = true;
      intelBusId  = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
    powerManagement = {
      enable = true;
      finegrained = false;	# was true - allows for gpu to fully power down when idle
    };
    dynamicBoost.enable = false; # Did not work during testing
  };

  # ══ Desktop (was desktop.nix) ═══════════════════════════════════════════════

  # SDDM login manager with astronaut theme
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "${custom-astronaut}/share/sddm/themes/sddm-astronaut-theme";
    settings.Users = {
      RememberLastUser    = true;
      RememberLastSession = true;
    };
    # Decode the login video in software. With hardware decoding, Qt
    # Multimedia (FFmpeg) opens the first VA-API render node that works:
    # renderD128 = NVIDIA (nvidia-vaapi-driver), while the greeter draws on
    # the Intel GPU. Every frame then fails the cross-GPU export
    # ("vaExportSurfaceHandle failed"), and sometimes both players hang after
    # their first frame, freezing the greeter (boots 2026-11-27, 2026-11-30).
    # An empty QT_FFMPEG_DECODING_HW_DEVICE_TYPES = no hardware decoders.
    # This value REPLACES NixOS's kwin default, so layer-shell is repeated.
    # SDDM splits this list on commas.
    settings.General.GreeterEnvironment = lib.concatStringsSep "," [
      "QT_WAYLAND_SHELL_INTEGRATION=layer-shell"
      "QT_FFMPEG_DECODING_HW_DEVICE_TYPES="
    ];
    extraPackages = with pkgs; [
      custom-astronaut
      kdePackages.qtsvg
      kdePackages.qtvirtualkeyboard
      kdePackages.qtmultimedia
    ];
  };

  # KDE Plasma 6 desktop (Wayland session)
  services.desktopManager.plasma6.enable = true;

  # Hyprland
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };
  xdg.portal = {
    config = {
      hyprland = {
        default = [ "gtk" "hyprland" ];
        "org.freedesktop.impl.portal.FileChooser" = "gtk";
      };
    };
  };

  programs.dconf.enable = true;

  # ══ Fonts (was fonts.nix) ═══════════════════════════════════════════════════

  fonts.packages = with pkgs; [
    # Nerd Fonts (terminal / coding)
    nerd-fonts.meslo-lg
    nerd-fonts.inconsolata
    nerd-fonts.fira-code
    nerd-fonts.jetbrains-mono
    nerd-fonts.caskaydia-cove
    nerd-fonts.ubuntu

    # General UI fonts
    inter
    gelasio
    open-sans
    rubik
    iosevka

    corefonts   # Microsoft Core Fonts
    vista-fonts # Fonts from Windows Vista

    # SDDM login font (file lives in /etc/nixos, one folder up)
    (runCommand "custom-sddm-font" {} ''
      mkdir -p $out/share/fonts/truetype
      cp ${../MatrixType-Regular.ttf} $out/share/fonts/truetype/
    '')
  ];
}
