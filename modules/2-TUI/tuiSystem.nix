{ self, inputs, ... }: {
  # WSL stack: coreConfig only (no boot, no GUI, no Wayland IME)
  flake.nixosModules.tuiSystem = { config, lib, ... }: {
    imports = [
      self.nixosModules.bootSplash
      self.nixosModules.nix
      self.nixosModules.podman
      self.nixosModules.coreConfig
      self.nixosModules.devTools
      self.nixosModules.voiceTranscription
      self.nixosModules.userLicryle
      inputs.home-manager.nixosModules.home-manager
    ];
  };
}
