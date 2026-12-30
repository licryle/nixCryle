{
  self,
  inputs,
  user,
  keyboardLayout,
  ...
}:
{
  # Full desktop stack: desktopConfig → systemConfig → coreConfig
  flake.nixosModules.niriNoctaliaDesktop =
    {
      pkgs,
      ...
    }:
    {
      imports = [
        self.nixosModules.desktopConfig
        self.nixosModules.devTools
        self.nixosModules.china
        self.nixosModules.niri
        inputs.noctalia-greeter.nixosModules.default
        inputs.noctalia.nixosModules.default
        inputs.artcraft.nixosModules.default
      ];

      programs.noctalia = {
        enable = true;
        package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
      };

      programs.kdeconnect = {
        enable = true;
        openFirewall = true;
      };

      programs.artcraft = {
        enable = true;
        # Default all : apps = [ "photocraft" "vectorcraft" "pdfcraft" "craft-anything" "soundcraft" "videocraft" "deckcraft" "gridcraft" "];
      };

      services.displayManager.noctalia-greeter = {
        enable = true;
        passwordless-sync-users = [ user ];

        settings = {
          keyboard = {
            layout = keyboardLayout;
            numlock = true;
          };
        };
      };
    };
}
