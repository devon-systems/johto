_: {
  flake.nixosModules.shellTools = {
    config,
    lib,
    pkgs,
    ...
  }: {
    users.users.aly.packages = with pkgs; [
      age
      codex
      duf
      dust
      eza
      gh
      (lib.mkIf config.programs.htop.enable config.programs.htop.package)
      jq
      just
      lazygit
      ripgrep
      starship
      tmux
      zoxide
    ];
  };
}
