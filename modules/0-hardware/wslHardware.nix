{ inputs, ... }: {
  # Full desktop/GUI config. Extends systemConfig (which extends coreConfig).
  # NOT for WSL or headless systems.
  flake.nixosModules.wslHardware =
    {
      pkgs,
      user,
      ...
    }:
    {
      imports = [ inputs.nixos-wsl.nixosModules.default ];

      wsl = {
        enable = true;
        defaultUser = user;
        interop.register = true;
      };

      boot.kernelModules = [ "vhci_hcd" ]; # Unable WSL to attach to USB devices from host with usbipd attach --wsl --busid 2-1
      environment.systemPackages = [ pkgs.kmod ];

      # Run aarch64-linux binaries and build for them inside WSL.
      boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
      nix.settings.extra-platforms = [ "aarch64-linux" ];
      programs.nix-ld.enable = true;
    };
}
