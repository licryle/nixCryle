{ self, ... }: {
  # WSL Config
  # sudo nixos-rebuild switch --flake .#winCryle
  # or better
  # nix flake update && sudo nixos-rebuild switch --flake .#winCryle
  flake.nixosConfigurations.winCryle = self.lib.mkNixos "x86_64-linux" [
    self.nixosModules.wslHardware
    self.nixosModules.tuiSystem
    {
      networking.hostName = "winCryle";
      boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
      nix.settings.extra-platforms = [ "aarch64-linux" ];
      programs.nix-ld.enable = true;
    }
  ];
}
