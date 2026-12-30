{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      # No nixpkgs input to follow: flake-parts doesn't declare one.
    };

    import-tree = {
      url = "github:vic/import-tree";
      # No nixpkgs input to follow: import-tree doesn't declare one.
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wrapper-modules = {
      url = "github:BirdeeHub/nix-wrapper-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia = {
      url = "github:noctalia-dev/noctalia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    noctalia-greeter = {
      url = "github:noctalia-dev/noctalia-greeter";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-modules = {
      url = "github:licryle/nixos-modules";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    wechat-devtools = {
      url = "github:MaikoTan/wechat-devtools";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    artcraft = {
      url = "github:devitek/artcraft-nixos";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } (
      { ... }:
      let
        user = "licryle";
        keyboardLayout = "es";
        nixOsVersion = "26.05";
        linuxSystems = [
          "x86_64-linux"
          "aarch64-linux"
        ];
      in
      {
        systems = linuxSystems;

        _module.args = { inherit user nixOsVersion keyboardLayout; };

        perSystem = { pkgs, ... }: {
          formatter = pkgs.nixfmt;
        };

        imports = [
          (inputs.import-tree ./modules)
        ];
      }
    );
}
