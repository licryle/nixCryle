{ ... }: {
  # VMware guest tools. Opt-in: import only on hosts that run inside VMware.
  flake.nixosModules.vmwareGuest = { pkgs, ... }: {
    virtualisation.vmware.guest.enable = true;
    environment.systemPackages = [ pkgs.open-vm-tools ];
  };
}
