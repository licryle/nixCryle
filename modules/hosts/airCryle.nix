{ self, ... }: {
  # sudo nixos-rebuild switch --flake .#airCryle --impure
  # or better
  # nix flake update && sudo nixos-rebuild switch --flake .#airCryle --impure
  flake.nixosConfigurations.airCryle = self.lib.mkNixos "x86_64-linux" [
    self.nixosModules.impureHardware
    self.nixosModules.metalHardware
    self.nixosModules.appleIntelHardware
    self.nixosModules.tuiSystem
    self.nixosModules.niriNoctaliaDesktop
    {
      networking.hostName = "airCryle";
    }
  ];
}
