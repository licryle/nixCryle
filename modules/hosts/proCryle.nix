{ self, ... }: {
  # sudo nixos-rebuild switch --flake .#proCryle --impure
  # or better
  # nix flake update && sudo nixos-rebuild switch --flake .#proCryle --impure
  flake.nixosConfigurations.proCryle = self.lib.mkNixos "x86_64-linux" [
    self.nixosModules.impureHardware
    self.nixosModules.metalHardware
    self.nixosModules.appleIntelHardware
    {
      hardware.graphics.enable = true;
    }

    self.nixosModules.tuiSystem

    self.nixosModules.niriNoctaliaDesktop
    {
      networking.hostName = "proCryle";
    }
  ];
}
