{ ... }:

# ══ Shell: fish setup, nixos-* commands, aliases, PATH ═══════════════════════
# The nixos-update / nixos-upgrade / nixos-upgrade-safe commands live here.
# Database start/stop wrappers are in home/databases.nix.

{
  # ── PATH (also seen by non-fish programs) ────────────────────────────────
  home.sessionPath = [
    "/home/mirkolouis/.local/bin"
    "/home/mirkolouis/.bun/bin"
  ];

  # ── fish init: host-only nixos-* commands, aliases, greeting, `!!` ───────
  xdg.configFile."fish/conf.d/custom_init.fish".text = ''
    # Inside the distrobox (Ubuntu's fish 4.2.1): shadow __fish_initialized
    # with a global. 4.2.1 ends __fish_config_interactive with a scope-less
    # `set __fish_initialized 3800`, which would otherwise rewrite the
    # universal value in the shared ~/.config/fish/fish_variables. The host's
    # fish >= 4.3 then saw 3800 < 4300 and re-ran its key-bindings migration
    # ("fish: upgraded to version >= 4.3.0 …") in the next terminal.
    # conf.d loads before __fish_config_interactive (first prompt), so the
    # global exists first. Drop this once the distrobox's fish is >= 4.3.
    if set -q CONTAINER_ID
        set -g __fish_initialized 4300
    end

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
}
