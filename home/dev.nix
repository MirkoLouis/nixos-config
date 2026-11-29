{ pkgs, ... }:

# ══ Development tools: git, GitHub CLI, Nix client config, bun ═══════════════

{
  programs.git.enable = true;

  # python3 for the global git commit-msg hook (~/.config/git/hooks/dispatch.py,
  # 72-column check); without it the hook skips the check on this host
  home.packages = [ pkgs.python3 ];

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };

  # Enable flakes for every Nix client that runs as me, including the
  # distrobox's apt-installed nix (it can't see the host's /etc/nix/nix.conf,
  # but it reads ~/.config/nix/nix.conf from the shared home directory)
  xdg.configFile."nix/nix.conf".text = ''
    experimental-features = nix-command flakes
  '';

  # bun's install location (its bin dir is on PATH via home/shell.nix)
  home.sessionVariables.BUN_INSTALL = "/home/mirkolouis/.bun";
}
