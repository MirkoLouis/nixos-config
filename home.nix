{ config, pkgs, lib, inputs, palette, ... }:

{
  imports = [
    ./fish-db-functions.nix

    # ── Hyprland session (compositor, idle, bar, launcher, colors, scripts) ─
    ./home/scripts.nix
    ./home/hyprland.nix
    ./home/ashell.nix
    ./home/rofi.nix
    ./home/wallust.nix
  ];

  # Shared Dracula palette + fonts, available to every home module as `palette`
  _module.args.palette = import ./home/theme.nix;

  home.username = "mirkolouis";
  home.homeDirectory = "/home/mirkolouis";
  home.stateVersion = "24.05";
  programs.home-manager.enable = true;

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
    };
  };

  gtk = {
    enable = true;
    theme = {
      name = "Dracula";
      package = pkgs.dracula-theme;
    };
    iconTheme = {
      name = "dracula-icons-main";
    };
    gtk2.force = true;
    gtk4.theme = config.gtk.theme;
  };

  # Force Home Manager to overwrite GTK files modified by KDE Plasma
  xdg.configFile."gtk-3.0/settings.ini".force = true;
  xdg.configFile."gtk-4.0/settings.ini".force = true;
  # Enable flakes for every Nix client that runs as me, including the
  # distrobox's apt-installed nix (it can't see the host's /etc/nix/nix.conf,
  # but it reads ~/.config/nix/nix.conf from the shared home directory)
  xdg.configFile."nix/nix.conf".text = ''
    experimental-features = nix-command flakes
  '';

  programs.git.enable = true;

  # python3 for the global git commit-msg hook (~/.config/git/hooks/dispatch.py,
  # 72-column check); without it the hook skips the check on this host
  home.packages = [ pkgs.python3 ];

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        source = "/home/mirkolouis/Projects/frover.txt";
        type = "file";
        padding = {
          top = 2;
          left = 2;
        };
      };
      modules = [
        "title"
        "separator"
        "os"
        "host"
        "kernel"
        "uptime"
        "packages"
        "shell"
        "display"
        "de"
        "wm"
        "wmtheme"
        "theme"
        "icons"
        "font"
        "cursor"
        "terminal"
        "terminalfont"
        "cpu"
        "gpu"
        "memory"
        "swap"
        "disk"
        "localip"
        "locale"
        "break"
        "colors"
      ];
    };
  };

  programs.kitty = {
    enable = true;
    font = {
      name = palette.font.mono;
      size = 12;
    };
    settings = {
      shell = "fish";
      # Cursor Customization
      cursor_trail = 3;
      cursor_trail_decay = "0.1 0.2";
      cursor_trail_start_threshold = 2;

      # Window Layout & QOL
      confirm_os_window_close = 0;
      window_padding_width = 8;
      remember_window_size = "no";
      initial_window_width = 1280;
      initial_window_height = 720;
      enable_audio_bell = "no";

      # Performance & Scrolling
      touch_scroll_multiplier = "1.0";
      wheel_scroll_multiplier = "5.0";
      sync_to_monitor = "yes";

      # Dracula Theme Configuration (colors from home/theme.nix)
      foreground = "#${palette.fg}";
      background = "#${palette.bg}";
      selection_foreground = "#${palette.white}";
      selection_background = "#${palette.currentLine}";
      url_color = "#${palette.cyan}";

      color0  = "#${palette.black}";
      color8  = "#${palette.comment}";
      color1  = "#${palette.red}";
      color9  = "#${palette.brightRed}";
      color2  = "#${palette.green}";
      color10 = "#${palette.brightGreen}";
      color3  = "#${palette.yellow}";
      color11 = "#${palette.brightYellow}";
      color4  = "#${palette.purple}";
      color12 = "#${palette.brightPurple}";
      color5  = "#${palette.pink}";
      color13 = "#${palette.brightPink}";
      color6  = "#${palette.cyan}";
      color14 = "#${palette.brightCyan}";
      color7  = "#${palette.fg}";
      color15 = "#${palette.white}";

      cursor = "#${palette.fg}";
      cursor_text_color = "background";

      active_tab_foreground = "#${palette.bg}";
      active_tab_background = "#${palette.fg}";
      inactive_tab_foreground = "#${palette.bg}";
      inactive_tab_background = "#${palette.comment}";

      mark1_foreground = "#${palette.bg}";
      mark1_background = "#${palette.red}";

      active_border_color = "#${palette.fg}";
      inactive_border_color = "#${palette.comment}";

      allow_remote_control = "socket-only";
      listen_on = "unix:/tmp/kitty-{kitty_pid}.sock";
    };
  };

  services.dunst = {
    enable = true;
    settings = {
      global = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.purple}";
        separator_color = "frame";
        separator_height = 11;
        font = "${palette.font.mono} 12";
        fullscreen = "pushback"; 
        follow = "keyboard"; 
      };

      urgency_low = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.green}";
        highlight = "#${palette.green}";
        timeout = 4;
      };

      urgency_normal = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.yellow}";
        highlight = "#${palette.yellow}";
        timeout = 6;
      };

      urgency_critical = {
        background = "#${palette.bg}";
        foreground = "#${palette.fg}";
        frame_color = "#${palette.red}";
        highlight = "#${palette.red}";
        timeout = 0;
      };
    };
  };

  services.udiskie = {
    enable = true;
    notify = true;      # Enables notify-send popups through Dunst
    automount = true;   # Automatically mounts the drive so it appears in Nautilus instantly
    tray = "never";
  };

  services.cliphist = {
    enable = true;
    allowImages = true;
    extraOptions = [ "-max-items" "20" ];
    systemdTargets = [ "wayland-session@hyprland.desktop.target" ];
  };

  xdg.configFile."autostart/nm-applet.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Hidden=true
  '';

  xdg.configFile."fish/conf.d/custom_init.fish".text = ''
    if not set -q CONTAINER_ID
        fish_add_path /home/mirkolouis/.local/bin

        # ── NixOS: commit, rebuild from the clean tree, push ────────────────
        # Committing first means the flake is never "dirty" (no warning) and
        # each generation records its commit (nixos-version
        # --configuration-revision). A failed build undoes the commit and
        # leaves the changes staged.

        # Stage everything and commit it.
        # usage: __nixos_commit <default message> [message from user]
        # returns 0 = committed, 1 = nothing to commit, 2 = commit failed
        function __nixos_commit
            set -l repo /etc/nixos
            git -C $repo add .; or return 2

            # Nothing changed: caller rebuilds without committing
            if git -C $repo diff --cached --quiet
                echo "No config changes to commit."
                return 1
            end

            # Show what goes in, then ask for a message (Enter = default)
            echo
            git -C $repo status --short
            set -l msg $argv[2]
            if test -z "$msg"
                read -P "Commit message (Enter = \"$argv[1]\"): " msg
            end
            test -z "$msg"; and set msg $argv[1]
            git -C $repo commit -m "$msg"; or return 2
        end

        # Commit, switch, then push; undo the commit only if the build failed.
        # usage: __nixos_apply <default message> [message from user]
        function __nixos_apply
            set -l repo /etc/nixos

            # 1. Commit (or note that there is nothing to commit)
            __nixos_commit $argv[1] $argv[2]
            set -l commit_state $status
            if test $commit_state -eq 2
                echo "Commit failed; nothing was rebuilt."
                return 1
            end

            # 2. Switch; remember the running generation to tell a failed
            #    build (unchanged) from a failed activation (changed)
            set -l before (readlink /run/current-system)
            sudo nixos-rebuild switch --flake $repo/#MirkoInNIXOS
            set -l switch_state $status
            set -l after (readlink /run/current-system)

            # 3a. Build failed: drop the commit, keep the changes staged
            if test $switch_state -ne 0; and test "$before" = "$after"
                if test $commit_state -eq 0
                    git -C $repo reset --soft HEAD~1
                    echo "Build failed: commit undone, changes left staged."
                end
                return 1
            end

            # 3b. New generation is live (even if activation reported errors)
            if test $switch_state -ne 0
                echo "Warning: switched, but activation reported errors (see above)."
            end

            # 4. Push everything the upstream lacks: this commit, or one a
            #    previous failed push left behind (no upstream → nothing to do)
            set -l ahead (git -C $repo rev-list --count '@{upstream}..HEAD' 2>/dev/null)
            if test -n "$ahead"; and test "$ahead" -gt 0
                if not git -C $repo push
                    echo "Push failed: $ahead commit(s) not pushed; the next nixos-update retries."
                    return 1
                end
            end
            return $switch_state
        end

        function nixos-update --description "Commit, rebuild & push /etc/nixos"
            __nixos_apply "update "(date '+%Y-%m-%d %H:%M') (string join " " $argv)
        end

        function nixos-upgrade --description "Update all flake inputs, commit, rebuild & push"
            nix flake update --flake /etc/nixos; or return 1
            __nixos_apply "flake update "(date +%Y-%m-%d) (string join " " $argv)
        end

        function nixos-upgrade-safe --description "Update nixpkgs + home-manager only, commit, rebuild & push"
            nix flake update nixpkgs home-manager --flake /etc/nixos; or return 1
            __nixos_apply "flake update (safe) "(date +%Y-%m-%d) (string join " " $argv)
        end

        alias nixos-bios="systemctl reboot --firmware-setup"
        alias nixos-cleanup="sudo nix-collect-garbage --delete-older-than 7d"
        alias nixos-optimize="sudo nix store optimise"
    end

    alias codium="codium --password-store=basic"

    if status is-interactive
        set -g fish_greeting
    end

    # History expansion (sudo !!)
    function last_history_item
        echo $history[1]
    end
    abbr -a !! --position anywhere --function last_history_item
  '';

  xdg.configFile."wlogout/layout".text = ''
    {
        "label" : "suspend",
        "action" : "systemctl suspend",
        "text" : "Suspend",
        "keybind" : "u"
    }
    {
        "label" : "logout",
        "action" : "uwsm stop",
        "text" : "Logout",
        "keybind" : "e"
    }
    {
        "label" : "shutdown",
        "action" : "systemctl poweroff",
        "text" : "Shutdown",
        "keybind" : "s"
    }
    {
        "label" : "reboot",
        "action" : "systemctl reboot",
        "text" : "Reboot",
        "keybind" : "r"
    }
  '';

  xdg.configFile."electron-flags.conf".text = ''
    --enable-features=UseOzonePlatform
    --ozone-platform=wayland
  '';

  home.sessionVariables = {
    BUN_INSTALL = "/home/mirkolouis/.bun";
    NIXOS_OZONE_WL = "1";
    GTK_USE_PORTAL = "1";
  };

  home.activation.kittyTerminfo = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p $HOME/.terminfo/x
    run install -m644 ${pkgs.kitty.terminfo}/share/terminfo/x/xterm-kitty \
    $HOME/.terminfo/x/xterm-kitty
  '';
  
  home.sessionPath = [
    "/home/mirkolouis/.local/bin"
    "/home/mirkolouis/.bun/bin"
  ];
}
