{ keyboardLayout, ... }: {
  flake.nixosModules.china = { self, pkgs, ... }: {
    imports = [
      self.nixosModules.flclash
    ];
    nix.settings.substituters = [
      "https://mirror.sjtu.edu.cn/nix-channels/store"
      "https://cache.nixos.org" # Official cache for fallback
    ];

    i18n.inputMethod = {
      # Available since NixOS 24.11
      enable = true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        ignoreUserConfig = true; # Use settings below, ignore user config
        addons = with pkgs; [
          qt6Packages.fcitx5-chinese-addons
        ];
        settings = {
          inputMethod = {
            "Groups/0" = {
              Name = "Default";
              "Default Layout" = keyboardLayout;
              DefaultIM = "keyboard-${keyboardLayout}";
            };
            "Groups/0/Items/0".Name = "keyboard-${keyboardLayout}";
            "Groups/0/Items/1".Name = "pinyin";
          };
          addons.pinyin.globalSection = {
            CloudPinyinEnabled = false;
            FirstRun = false;
          };
        };
      };
    };
  };
}
