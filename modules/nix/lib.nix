# Constants aspect: the one place that knows how to build a NixOS system for
# this flake. Hosts call `self.lib.mkNixos system hostName [ modules... ]`
# instead of repeating the specialArgs block in every host file.
{
  inputs,
  self,
  user,
  nixOsVersion,
  keyboardLayout,
  ...
}:
{
  flake.lib.mkNixos =
    system: hostName: modules:
    inputs.nixpkgs.lib.nixosSystem {
      inherit system;

      specialArgs = {
        inherit
          inputs
          self
          user
          nixOsVersion
          keyboardLayout
          ;
      };

      modules = modules ++ [
        { networking.hostName = hostName; }
      ];
    };
}
