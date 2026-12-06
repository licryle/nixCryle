{ inputs, ... }: {
  flake.nixosModules.devTools = { pkgs, ... }: {
    programs.git = {
      enable = true;
      lfs.enable = true;
      config = {
        user.name = "Licryle";
        user.email = "cyrille@berliat.fr";
        pull.rebase = true;
        init.defaultBranch = "main";
      };
    };

    programs.vscode = {
      enable = true;
      extensions = with pkgs.vscode-extensions; [
        bbenoist.nix
      ];
    };

    environment.systemPackages = with pkgs; [
      inputs.wechat-devtools.packages.${pkgs.stdenv.hostPlatform.system}.default
      vim
      git-filter-repo
      gh
      lazygit
      pv
      filezilla

      android-studio
      android-tools

      opencode
      opencode-desktop
      dos2unix

      inputs.nixos-modules.packages.${pkgs.stdenv.hostPlatform.system}.git-investigate
    ];

    environment.variables.EDITOR = "code";

    programs.direnv.enable = true;
  };
}
