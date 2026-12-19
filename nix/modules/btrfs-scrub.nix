_: {
  flake.nixosModules.btrfsScrub = {
    services.btrfs.autoScrub = {
      enable = true;
      interval = "monthly";
    };
  };
}
