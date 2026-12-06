{ ... }: {
  flake.nixosModules.impureHardware = { ... }: {
    imports = [
      /etc/nixos/hardware-configuration.nix
    ];
  };
}
