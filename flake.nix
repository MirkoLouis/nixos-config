# ══ MirkoInNIXOS flake (start here) ═════════════════════════════════════════
#   flake.nix          inputs (nixpkgs, chaotic, home-manager, lanzaboote)
#   configuration.nix  system index  → system/*.nix
#   home.nix           user index    → home/*.nix
#   README.md          "Where is where?" (what each file contains)
{
  description = "Declarative NixOS Flake Configuration for MirkoInNIXOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, chaotic, home-manager, ... }@inputs: {
    nixosConfigurations = {
      MirkoInNIXOS = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs; };
        modules = [
          inputs.lanzaboote.nixosModules.lanzaboote
          ./configuration.nix            # system settings (index → system/)

          # Record the git commit this generation was built from
          # (`nixos-version --configuration-revision`); dirty trees get the
          # "-dirty" revision instead
          { system.configurationRevision = self.rev or self.dirtyRev or null; }
          chaotic.nixosModules.default

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs; };
            home-manager.backupFileExtension = "bak";

            home-manager.users.mirkolouis = {
              imports = [
                ./home.nix               # user settings (index → home/)
              ];
            };
          }
        ];
      };
    };
  };
}
