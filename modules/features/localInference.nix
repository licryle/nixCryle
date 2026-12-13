{ inputs, ... }: {
  flake.nixosModules.localInference = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      lmstudio
      inputs.nixos-modules.packages.${pkgs.stdenv.hostPlatform.system}.strata
    ];
  };
}
