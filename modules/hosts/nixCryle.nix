{ self, ... }: {

  # sudo nixos-rebuild switch --flake .#nixCryle --impure
  # or better
  # nix flake update && sudo nixos-rebuild switch --flake .#nixCryle --impure
  flake.nixosConfigurations.nixCryle = self.lib.mkNixos "x86_64-linux" [
    self.nixosModules.impureHardware
    self.nixosModules.metalHardware
    self.nixosModules.tuiSystem
    self.nixosModules.niriNoctaliaDesktop
    {
      networking.hostName = "nixCryle";
    }
  ];
}
